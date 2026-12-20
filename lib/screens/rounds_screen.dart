// rounds_screen.dart — Patient Care walks the rooms and asks every patient:
// room clean? washroom clean? fan, light, AC, water? meal given? how is the care?
// Every "Problem" becomes an issue for the Supervisor automatically.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/feature_controllers.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';

const _checks = {
  'roomClean': 'Room clean?',
  'washroomClean': 'Washroom clean?',
  'fanWorking': 'Fan working?',
  'lightWorking': 'Light working?',
  'acWorking': 'AC working?',
  'waterAvailable': 'Water available?',
  'pestFree': 'Free of pests (cockroach, ant, mosquito)?',
};

String _nowMeal() => DateTime.now().hour < 11 ? 'Breakfast' : (DateTime.now().hour < 16 ? 'Lunch' : 'Dinner');

/// "All OK": everything fine in this room, every patient got the meal. One tap, one save.
Future<int> _saveAllOk(Map<String, dynamic> room) async {
  final body = {
    'roomId': str(room['roomId']),
    'meal': _nowMeal(),
    'roomChecks': {for (final k in _checks.keys) k: true},
    'patients': [
      for (final p in asList(room['patients'])) {'admissionId': str(p['admissionId']), 'name': str(p['name']), 'mealServed': true, 'satisfaction': 0, 'comment': ''},
    ],
    'comment': '',
  };
  final r = asMap(await Api.post(Endpoints.careRounds, body));
  return intOf(r['ticketsCreated']);
}

class RoundsScreen extends StatefulWidget {
  const RoundsScreen({super.key});
  @override
  State<RoundsScreen> createState() => _RoundsScreenState();
}

class _RoundsScreenState extends State<RoundsScreen> {
  String? _floor;

  @override
  Widget build(BuildContext context) {
    return GetX<RoundsController>(
      init: RoundsController(),
      builder: (c) => c.view((rooms, reload) {
        final floors = <String>[];
        for (final r in rooms) {
          if (!floors.contains(str(r['floor']))) floors.add(str(r['floor']));
        }
        final shown = rooms.where((r) => _floor == null || str(r['floor']) == _floor).toList();

        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: kPagePad, children: [
            const Panel(
              color: Brand.tealSoft,
              borderColor: Brand.tealSoft,
              child: Text('Visit each room. If everything is fine tap "All OK". If something is wrong (fan, light, washroom, cleaning, pest control…) tap "Report a problem". Problems go to the Supervisor at once.', style: TextStyle(color: Brand.ink, fontWeight: FontWeight.w600)),
            ),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ChoiceChip(label: const Text('All floors'), selected: _floor == null, onSelected: (_) => setState(() => _floor = null)),
              for (final f in floors) ChoiceChip(label: Text(f), selected: _floor == f, onSelected: (_) => setState(() => _floor = f)),
            ]),
            gap(12),
            if (shown.isEmpty) const Panel(child: EmptyBox('No rooms with patients right now')),
            Grid(minWidth: 320, children: [
              for (final r in shown)
                Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Text(str(r['label']), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Brand.ink)),
                      const SizedBox(width: 8),
                      Pill(str(r['floor'])),
                      const Spacer(),
                      if (intOf(r['openTickets']) > 0) Pill('${intOf(r['openTickets'])} open', bg: Brand.crimsonSoft, fg: Brand.crimson),
                    ]),
                    gap(6),
                    Text(asList(r['patients']).map((p) => str(p['name'])).join(', '), style: const TextStyle(color: Brand.muted)),
                    const SizedBox(height: 4),
                    Text(r['lastRoundAt'] == null ? 'Not checked yet' : 'Last checked ${ago(r['lastRoundAt'])}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: r['lastRoundAt'] == null ? Brand.amber : Brand.green)),
                    gap(10),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      btn('All OK', () async {
                        if (await guard(context, () => _saveAllOk(r), ok: '${str(r['label'])}: all OK saved')) await reload();
                      }, icon: Icons.done_all, color: Brand.green, small: true),
                      btn('Report a problem', () async {
                        final n = await showBigSheet<int>(context, (_) => _RoundSheet(room: r));
                        if (n != null) {
                          if (context.mounted) toast(context, n > 0 ? 'Saved. $n issue${n > 1 ? 's' : ''} sent to the Supervisor.' : 'Saved. Room is fine.');
                          await reload();
                        }
                      }, icon: Icons.report_problem_outlined, ghost: true, color: Brand.crimson, small: true),
                    ]),
                  ]),
                ),
            ]),
          ]),
        );
      }),
    );
  }
}

class _RoundSheet extends StatefulWidget {
  final Map<String, dynamic> room;
  const _RoundSheet({required this.room});
  @override
  State<_RoundSheet> createState() => _RoundSheetState();
}

class _RoundSheetState extends State<_RoundSheet> {
  final Map<String, bool> _room = {for (final k in _checks.keys) k: true};
  late final List<Map<String, dynamic>> _patients = asList(widget.room['patients']);
  late final Map<String, bool> _served = {for (final p in _patients) str(p['admissionId']): true};
  late final Map<String, int> _stars = {for (final p in _patients) str(p['admissionId']): 0};
  late final Map<String, TextEditingController> _cmt = {for (final p in _patients) str(p['admissionId']): TextEditingController()};
  final _roomComment = TextEditingController();
  String _meal = _nowMeal();
  bool _busy = false;
  String _err = '';

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _err = '';
    });
    final body = {
      'roomId': str(widget.room['roomId']),
      'meal': _meal,
      'roomChecks': _room,
      'patients': [
        for (final p in _patients)
          {
            'admissionId': str(p['admissionId']),
            'name': str(p['name']),
            'mealServed': _served[str(p['admissionId'])],
            'satisfaction': _stars[str(p['admissionId'])],
            'comment': _cmt[str(p['admissionId'])]!.text.trim(),
          },
      ],
      'comment': _roomComment.text.trim(),
    };
    int created = 0;
    final e = await tryRun(() async {
      final r = asMap(await Api.post(Endpoints.careRounds, body));
      created = intOf(r['ticketsCreated']);
    });
    if (!mounted) return;
    if (e == null) {
      Navigator.pop(context, created);
    } else {
      setState(() {
        _err = e;
        _busy = false;
      });
    }
  }

  Widget _stars5(String id) {
    final v = _stars[id] ?? 0;
    return Row(children: [
      for (var i = 1; i <= 5; i++)
        InkWell(
          onTap: () => setState(() => _stars[id] = v == i ? 0 : i),
          child: Padding(padding: const EdgeInsets.all(3), child: Icon(i <= v ? Icons.star : Icons.star_border, color: Brand.amber, size: 28)),
        ),
      const SizedBox(width: 6),
      const Expanded(child: Text('How is the patient feeling about the care?', style: TextStyle(fontSize: 12, color: Brand.muted))),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return SheetFrame(
      title: str(widget.room['label']),
      subtitle: '${str(widget.room['floor'])} · tick what you see. Any problem becomes an issue for the Supervisor.',
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
        Panel(
          title: 'Room',
          child: Column(children: [
            for (final e in _checks.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  Expanded(child: Text(e.value, style: const TextStyle(fontWeight: FontWeight.w600, color: Brand.ink))),
                  YesNo(value: _room[e.key], onChanged: (v) => setState(() => _room[e.key] = v)),
                ]),
              ),
          ]),
        ),
        Panel(
          title: 'Meal being checked',
          child: ChoiceRow<String>(options: const {'Breakfast': 'Breakfast', 'Lunch': 'Lunch', 'Dinner': 'Dinner'}, value: _meal, onChanged: (v) => setState(() => _meal = v)),
        ),
        for (final p in _patients)
          Panel(
            title: '${str(p['name'])}  ·  Bed ${str(p['bedNo'])}',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('Got ${_meal.toLowerCase()}?', style: const TextStyle(fontWeight: FontWeight.w600))),
                YesNo(value: _served[str(p['admissionId'])], onChanged: (v) => setState(() => _served[str(p['admissionId'])] = v), no: 'No'),
              ]),
              gap(8),
              _stars5(str(p['admissionId'])),
              gap(8),
              tf(_cmt[str(p['admissionId'])]!, 'Any problem the patient told you?'),
            ]),
          ),
        Panel(title: 'Anything else about this room?', child: tf(_roomComment, 'Optional comment')),
        ErrLine(_err),
        gap(8),
        SizedBox(width: double.infinity, child: btn(_busy ? 'Saving…' : 'Save round', _busy ? null : _save, icon: Icons.check)),
      ]),
    );
  }
}
