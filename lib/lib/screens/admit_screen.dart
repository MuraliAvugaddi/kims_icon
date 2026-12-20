// admit_screen.dart — ONE screen to create the patient account and give a bed.
// Steps: patient -> attendant -> doctor -> room type & bed -> nurse -> Admit.
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'bed_picker.dart';
import 'patient_sheet.dart';

class AdmitScreen extends StatefulWidget {
  const AdmitScreen({super.key});
  @override
  State<AdmitScreen> createState() => _AdmitScreenState();
}

class _AdmitScreenState extends State<AdmitScreen> {
  final _q = TextEditingController(),
      _name = TextEditingController(),
      _age = TextEditingController();
  final _phone = TextEditingController(), _addr = TextEditingController();
  final _attName = TextEditingController(),
      _attPhone = TextEditingController(),
      _attRel = TextEditingController();
  final _doctor = TextEditingController(), _diag = TextEditingController();

  String? _gender, _patientId, _returningUhid;
  BedPick? _pick;
  int _pickerKey = 0;
  bool _busy = false;
  List<Map<String, dynamic>> _found = [], _doctors = [];
  Map<String, dynamic>? _slip;

  @override
  void initState() {
    super.initState();
    _loadLists();
  }

  Future<void> _loadLists() async {
    try {
      final d = await Api.getList(Endpoints.doctors);
      if (mounted) {
        setState(() {
          _doctors = d;
        });
      }
    } catch (_) {}
  }

  Future<void> _search() async {
    if (_q.text.trim().length < 2) {
      toast(context, 'Type at least 2 letters');
      return;
    }
    await guard(context, () async {
      final r =
          await Api.getList(Endpoints.patients, query: {'q': _q.text.trim()});
      if (mounted) setState(() => _found = r);
      if (r.isEmpty && mounted)
        toast(context,
            'No patient found. Fill the form below for a new patient.');
    });
  }

  void _useReturning(Map<String, dynamic> p) {
    setState(() {
      _patientId = str(p['_id']);
      _returningUhid = str(p['uhid']);
      _name.text = str(p['name']);
      _age.text = str(p['age']);
      _gender = str(p['gender']);
      _phone.text = str(p['phone']);
      _addr.text = str(p['address']);
      _found = [];
      _q.clear();
    });
  }

  void _clearReturning() => setState(() {
        _patientId = null;
        _returningUhid = null;
      });

  void _reset() {
    for (final c in [
      _q,
      _name,
      _age,
      _phone,
      _addr,
      _attName,
      _attPhone,
      _attRel,
      _doctor,
      _diag
    ]) {
      c.clear();
    }
    setState(() {
      _gender = null;
      _patientId = null;
      _returningUhid = null;
      _pick = null;
      _found = [];
      _slip = null;
      _pickerKey++;
    });
    _loadLists();
  }

  Future<void> _admit() async {
    String? bad;
    if (_patientId == null) {
      if (_name.text.trim().isEmpty) {
        bad = 'Enter the patient name';
      } else if (int.tryParse(_age.text.trim()) == null) {
        bad = 'Enter the patient age';
      } else if (_gender == null) {
        bad = 'Select Male or Female';
      }
    }
    if (bad == null && _doctor.text.trim().isEmpty)
      bad = 'Enter the doctor name';
    if (bad == null && _pick == null) bad = 'Choose a room type and a bed';
    if (bad != null) {
      toast(context, bad);
      return;
    }
    setState(() => _busy = true);
    final body = <String, dynamic>{
      if (_patientId != null) 'patientId': _patientId,
      if (_patientId == null)
        'patient': {
          'name': _name.text.trim(),
          'age': int.parse(_age.text.trim()),
          'gender': _gender,
          'phone': _phone.text.trim(),
          'address': _addr.text.trim()
        },
      'doctorName': _doctor.text.trim(),
      'diagnosis': _diag.text.trim(),
      'bedId': _pick!.bedId,
      'attendant': {
        'name': _attName.text.trim(),
        'phone': _attPhone.text.trim(),
        'relation': _attRel.text.trim()
      },
    };
    Map<String, dynamic>? slip;
    final ok = await guard(context, () async {
      slip = asMap(await Api.post(Endpoints.admissions, body));
    });
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) _slip = slip;
      _pickerKey++;
      _pick = null;
    });
    if (ok) _loadLists();
  }

  // ---------- the slip shown after admitting ----------
  Widget _slipView() {
    final s = _slip!;
    final loc = asMap(s['location']);
    final nurse = asMap(s['nurse']);
    return ListView(padding: kPagePad, children: [
      Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(children: [
            Panel(
              padding: const EdgeInsets.all(22),
              child: Column(children: [
                Image.asset('assets/final.png',
                    height: 54,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                gap(6),
                const Text('Patient admission slip',
                    style: TextStyle(color: Brand.muted)),
                gap(6),
                Text(str(s['uhid']),
                    style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        color: Brand.teal,
                        letterSpacing: 1)),
                Text(str(s['patient']),
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Brand.ink)),
                gap(14),
                kv('Room',
                    '${typeName(loc['type'])} · Room ${str(loc['room'])} · Bed ${str(loc['bed'])}\n${str(loc['floor'])} · ${str(loc['ward'])}'),
                kv('Doctor', str(s['doctor'])),
                kv('Nurse',
                    nurse.isEmpty ? 'Not assigned yet' : str(nurse['name'])),
                kv('Admitted', fmtDT(s['admittedAt'])),
                kv('Room rate', '${inr(intOf(s['rate']))} per day'),
              ]),
            ),
            if (s['nurseWarning'] != null)
              Panel(
                  color: Brand.amberSoft,
                  borderColor: Brand.amber,
                  child: Text(str(s['nurseWarning']),
                      style: const TextStyle(fontWeight: FontWeight.w600))),
            Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  btn('Admit another patient', _reset,
                      icon: Icons.person_add_alt_1_outlined),
                  btn('Open patient file',
                      () => showPatientSheet(context, str(s['admissionId'])),
                      ghost: true),
                ]),
          ]),
        ),
      ),
    ]);
  }

  Widget _num(int n, String t) => Row(children: [
        CircleAvatar(
            radius: 12,
            backgroundColor: Brand.teal,
            child: Text('$n',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800))),
        const SizedBox(width: 10),
        Text(t,
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w800, color: Brand.ink)),
      ]);

  @override
  Widget build(BuildContext context) {
    if (_slip != null) return _slipView();
    final locked = _patientId != null;
    return ListView(padding: kPagePad, children: [
      Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // 1 — patient
            Panel(
              title: null,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _num(1, 'Patient'),
                    gap(12),
                    tf(_q, 'Returning patient? Search name, phone or UHID',
                        onSubmitted: (_) => _search(),
                        suffix: IconButton(
                            icon: const Icon(Icons.search),
                            onPressed: _search)),
                    for (final p in _found)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(str(p['name']),
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                            '${str(p['uhid'])} · ${str(p['age'])}y ${str(p['gender'])} · ${str(p['phone'])}'),
                        trailing: p['admitted'] == true
                            ? const Pill('Already admitted',
                                bg: Brand.amberSoft, fg: Brand.amber)
                            : btn('Select', () => _useReturning(p),
                                small: true),
                      ),
                    if (locked)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Row(children: [
                          Pill('Returning patient · $_returningUhid',
                              bg: Brand.greenSoft, fg: Brand.green),
                          TextButton(
                              onPressed: _clearReturning,
                              child: const Text('New patient instead')),
                        ]),
                      ),
                    gap(14),
                    Grid(minWidth: 240, children: [
                      tf(_name, 'Patient name *',
                          enabled: !locked, caps: TextCapitalization.words),
                      tf(_age, 'Age *',
                          type: TextInputType.number, enabled: !locked),
                      tf(_phone, 'Patient phone (optional)',
                          type: TextInputType.phone, enabled: !locked),
                      tf(_addr, 'Location / address', enabled: !locked),
                    ]),
                    gap(12),
                    const Text('Gender *',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Brand.muted,
                            fontSize: 13)),
                    gap(6),
                    IgnorePointer(
                        ignoring: locked,
                        child: ChoiceRow<String>(
                            options: const {'Male': 'Male', 'Female': 'Female'},
                            value: _gender,
                            onChanged: (v) => setState(() {
                                  _gender = v;
                                  _pick = null;
                                  _pickerKey++; // the free rooms depend on man / woman
                                }))),
                  ]),
            ),
            // 2 — attendant
            Panel(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _num(2, 'Who came with the patient'),
                    gap(12),
                    Grid(minWidth: 240, children: [
                      tf(_attName, 'Attendant name',
                          caps: TextCapitalization.words),
                      tf(_attPhone, 'Attendant phone',
                          type: TextInputType.phone),
                      tf(_attRel, 'Relation (wife, son, friend…)'),
                    ]),
                  ]),
            ),
            // 3 — doctor
            Panel(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _num(3, 'Doctor'),
                    gap(12),
                    Grid(minWidth: 240, children: [
                      tf(_doctor, 'Doctor name *',
                          caps: TextCapitalization.words),
                      tf(_diag, 'Problem / diagnosis'),
                    ]),
                    if (_doctors.isNotEmpty) ...[
                      gap(8),
                      Wrap(spacing: 8, runSpacing: 4, children: [
                        for (final d in _doctors)
                          ActionChip(
                              label: Text(str(d['name'])),
                              onPressed: () => setState(
                                  () => _doctor.text = str(d['name']))),
                      ]),
                    ],
                  ]),
            ),
            // 4 — room and bed
            Panel(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _num(4, 'Which room does the patient need?'),
                    gap(12),
                    BedPicker(
                        key: ValueKey('picker-$_pickerKey'),
                        gender: _gender,
                        onChanged: (p) => setState(() => _pick = p)),
                  ]),
            ),
            // nurse: automatic, from the block of the room
            const Panel(
              color: Brand.greenSoft,
              borderColor: Brand.greenSoft,
              child: Row(children: [
                Icon(Icons.favorite_border, color: Brand.green),
                SizedBox(width: 10),
                Expanded(
                    child: Text(
                        'The nurse is chosen automatically: the nurse of the block (board) where the room is.',
                        style: TextStyle(
                            color: Brand.ink, fontWeight: FontWeight.w600))),
              ]),
            ),
            // summary + button
            Panel(
              color: Brand.tealSoft,
              borderColor: Brand.tealSoft,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        _pick == null
                            ? 'Choose a bed to continue'
                            : '${typeName(_pick!.type)} · ${_pick!.label}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: Brand.ink)),
                    if (_pick != null)
                      Text('${inr(_pick!.rate)} per day',
                          style: const TextStyle(color: Brand.muted)),
                    gap(12),
                    SizedBox(
                        width: double.infinity,
                        child: btn(
                            _busy
                                ? 'Please wait…'
                                : 'Admit patient and create account',
                            _busy ? null : _admit,
                            icon: Icons.check)),
                  ]),
            ),
          ]),
        ),
      ),
    ]);
  }
}
