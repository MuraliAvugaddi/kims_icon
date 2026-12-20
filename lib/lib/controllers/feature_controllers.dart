// feature_controllers.dart — one controller per screen. Each one knows WHICH endpoints its screen needs.
// The screen only draws; it never writes an API path. Change a path in core/api_config.dart.
import 'package:get/get.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/util.dart';
import 'data_controller.dart';

typedef Json = Map<String, dynamic>;
typedef JsonList = List<Map<String, dynamic>>;

/// Director / Supervisor / Accounts home: numbers + today's discharges. [0] = overview, [1] = discharges
class OverviewController extends DataController<JsonList> {
  @override
  Duration? get refreshEvery => const Duration(seconds: 60);
  @override
  Future<JsonList> load() async => [await Api.getMap(Endpoints.overview), await Api.getMap(Endpoints.dischargesToday)];
}

/// Who is going home today / tomorrow, free rooms now and later.
class DischargesController extends DataController<Json> {
  @override
  Duration? get refreshEvery => const Duration(seconds: 45);
  @override
  Future<Json> load() => Api.getMap(Endpoints.dischargesToday);
}

/// Nurse home: own patients + the cap (max 9).
class NurseHomeController extends DataController<Json> {
  @override
  Duration? get refreshEvery => const Duration(seconds: 60);
  @override
  Future<Json> load() async {
    final list = await Api.getList(Endpoints.admissions);
    final s = await Api.getMap(Endpoints.settings);
    // the boards of MY blocks: a patient put in room 202-B shows up on the nurse of "Rooms 1"
    final me = str(Api.user['id']);
    final floors = await Api.getList(Endpoints.floors);
    final boards = <Map<String, dynamic>>[];
    for (final f in floors) {
      for (final w in asList(f['wards'])) {
        if (asList(w['nurses']).any((n) => str(n['id']) == me)) boards.add({'floor': str(f['name']), 'ward': w});
      }
    }
    return <String, dynamic>{'list': list, 'cap': intOf(s['nurseCap'], 9), 'boards': boards};
  }
}

/// Supervisor: each nurse and her patients.
class NursesController extends DataController<Json> {
  @override
  Duration? get refreshEvery => const Duration(seconds: 60);
  @override
  Future<Json> load() async {
    final nurses = await Api.getList(Endpoints.nurses);
    final adms = await Api.getList(Endpoints.admissions);
    return <String, dynamic>{'nurses': nurses, 'adms': adms};
  }
}

/// Floors > wards > rooms > beds.
class BedMapController extends DataController<JsonList> {
  @override
  Duration? get refreshEvery => const Duration(seconds: 45);
  @override
  Future<JsonList> load() => Api.getList(Endpoints.floors);
}

/// Patients list. [tab] = 'in' (in hospital) or 'out' (discharged in the last 7 days).
class PatientsController extends DataController<JsonList> {
  final RxString tab = 'in'.obs; // in | out | day
  final Rx<DateTime> day = DateTime.now().obs; // the calendar day shown in the "day" tab

  void setDay(DateTime d) {
    day.value = d;
    data.value = null;
    reload();
  }

  void setTab(String t) {
    if (tab.value == t) return;
    tab.value = t;
    data.value = null; // show the spinner while the other list loads
    reload();
  }

  @override
  Future<JsonList> load() {
    if (tab.value == 'day') {
      // everybody admitted on that day. tz = minutes east of UTC (India 330) so the day starts at local midnight
      return Api.getList(Endpoints.admissions, query: {'admittedOn': ymd(day.value), 'tz': '${DateTime.now().timeZoneOffset.inMinutes}'});
    }
    return tab.value == 'in' ? Api.getList(Endpoints.admissions) : Api.getList(Endpoints.admissions, query: {'status': 'DISCHARGED', 'days': '7'});
  }
}

/// Issues (tickets). [filter] = recent | OPEN | IN_PROGRESS | RESOLVED | ALL
class IssuesController extends DataController<JsonList> {
  final RxString filter = 'recent'.obs;

  @override
  Duration? get refreshEvery => const Duration(seconds: 45);

  void setFilter(String f) {
    if (filter.value == f) return;
    filter.value = f;
    data.value = null;
    reload();
  }

  Map<String, String>? get _query {
    if (filter.value == 'recent') return {'recent': '1'};
    if (filter.value == 'ALL') return null;
    return {'status': filter.value};
  }

  @override
  Future<JsonList> load() => Api.getList(Endpoints.tickets, query: _query);

  Future<void> setStatus(String id, String status, String resolution) async {
    await Api.patch(Endpoints.ticket(id), {'status': status, 'resolution': resolution});
    await reload();
  }
}

/// Patient Care: rooms to walk through.
class RoundsController extends DataController<JsonList> {
  @override
  Duration? get refreshEvery => const Duration(seconds: 60);
  @override
  Future<JsonList> load() => Api.getList(Endpoints.careRooms);
}

/// Meals: plate counts + saved Excel files.
class MealsController extends DataController<Json> {
  @override
  Duration? get refreshEvery => const Duration(seconds: 60);
  @override
  Future<Json> load() async {
    final m = await Api.getMap(Endpoints.mealsPreview);
    final f = await Api.getList(Endpoints.mealsFiles);
    final h = await Api.getList(Endpoints.mealsHistory, query: {'days': '7'});
    return <String, dynamic>{'m': m, 'f': f, 'h': h};
  }

  /// A 3-minute download link for the Excel. Returns the full web address to open.
  Future<String> downloadUrl(Map<String, String> query) async {
    final r = await Api.getMap(Endpoints.mealsLink, query: query);
    return '${Api.origin}${str(r['path'])}';
  }
}

/// Everybody in hospital now, grouped by floor (the list behind the big "Patients" number).
class PatientsTodayController extends DataController<Json> {
  @override
  Duration? get refreshEvery => const Duration(seconds: 45);
  @override
  Future<Json> load() => Api.getMap(Endpoints.patientsToday);

  /// 3-minute link for the Excel of this list.
  Future<String> downloadUrl() async {
    final r = await Api.getMap(Endpoints.patientsTodayLink);
    return '${Api.origin}${str(r['path'])}';
  }
}

/// Director: login accounts.
class StaffController extends DataController<JsonList> {
  @override
  Future<JsonList> load() => Api.getList(Endpoints.users);
}

/// Director: rates, floors, wards, doctors.
class SetupController extends DataController<Json> {
  @override
  Future<Json> load() async {
    final s = await Api.getMap(Endpoints.settings);
    final doctors = await Api.getList(Endpoints.doctors);
    return <String, dynamic>{'s': s, 'doctors': doctors};
  }
}

/// Director: activity log.
class AuditController extends DataController<JsonList> {
  @override
  Future<JsonList> load() => Api.getList(Endpoints.audit);
}

/// One patient file (the bottom sheet). Create it with tag = admissionId.
class PatientController extends DataController<Json> {
  final String admissionId;
  PatientController(this.admissionId);
  @override
  Future<Json> load() => Api.getMap(Endpoints.admission(admissionId));
}

/// Owner: the whole building as a tree  floors -> blocks (wards) -> rooms -> beds. Refreshes by itself.
class StructureController extends DataController<JsonList> {
  @override
  Duration? get refreshEvery => const Duration(seconds: 30);
  @override
  Future<JsonList> load() => Api.getList(Endpoints.floors);

  /// Find one room (with its beds) in the freshest data. The room sheet uses this so it updates live.
  Json? room(String roomId) {
    for (final f in data.value ?? <Json>[]) {
      for (final w in asList(f['wards'])) {
        for (final r in asList(w['rooms'])) {
          if (str(r['id']) == roomId) return r;
        }
      }
    }
    return null;
  }
}

/// Supervisor: the Today Board — plates, rooms to clean, going home today, broken things. Refreshes by itself.
class BoardController extends DataController<Json> {
  @override
  Duration? get refreshEvery => const Duration(seconds: 30);
  @override
  Future<Json> load() async {
    final b = await Api.getMap(Endpoints.board);
    final h = await Api.getList(Endpoints.mealsHistory, query: {'days': '2'});
    return <String, dynamic>{'b': b, 'h': h};
  }
}
