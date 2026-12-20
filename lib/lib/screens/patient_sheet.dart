// patient_sheet.dart — the patient file (details + timeline) and the actions on it:
// plan discharge, discharge, add note, move bed, change nurse.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/feature_controllers.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'bed_picker.dart';

Future<void> showPatientSheet(BuildContext context, String admissionId, {VoidCallback? onChanged}) {
  return showBigSheet<void>(context, (ctx) => SheetFrame(title: 'Patient file', child: _PatientBody(admissionId: admissionId, onChanged: onChanged)));
}

// ---------- shared actions (also used on the nurse screen and the discharge board) ----------
Future<bool> planDischargeDialog(BuildContext context, String admissionId, String name) async {
  final r = await showDialog<bool>(context: context, builder: (_) => _PlanDialog(admissionId: admissionId, name: name));
  return r == true;
}

Future<bool> dischargeNow(BuildContext context, String admissionId, String name) async {
  final yes = await confirmBox(context, 'Discharge $name?', 'The discharge time is saved now and the bed goes to "Needs cleaning".', ok: 'Discharge', danger: true);
  if (!yes || !context.mounted) return false;
  return guard(context, () async {
    final r = asMap(await Api.post(Endpoints.discharge(admissionId)));
    if (context.mounted) {
      final bill = r['estimatedBill'] != null ? ' · estimated bill ${inr(intOf(r['estimatedBill']))}' : '';
      toast(context, '$name discharged at ${fmtTime(DateTime.now())}$bill');
    }
  });
}

// ---------- the sheet ----------
class _PatientBody extends StatelessWidget {
  final String admissionId;
  final VoidCallback? onChanged;
  const _PatientBody({required this.admissionId, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GetX<PatientController>(
      tag: admissionId,
      init: PatientController(admissionId),
      builder: (c) => c.view((a, reload) {
        final ctx = context;
        final role = Api.role;
        final active = str(a['status']) == 'ADMITTED';
        final planned = asMap(a['planned']);
        final att = asMap(a['attendant']);
        final nurse = asMap(a['nurse']);
        final loc = asMap(a['location']);
        final canPlan = ['NURSE', 'SUPERVISOR', 'DIRECTOR'].contains(role);
        final canMove = ['NURSE', 'SUPERVISOR', 'DIRECTOR', 'ACCOUNTS'].contains(role);
        final canAssign = ['SUPERVISOR', 'DIRECTOR'].contains(role);
        final name = str(a['name']);

        Future<void> after() async {
          onChanged?.call();
          await reload();
        }

        return ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 40), children: [
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Brand.ink))),
                Pill(active ? 'ADMITTED' : 'DISCHARGED', bg: active ? Brand.greenSoft : Brand.greySoft, fg: active ? Brand.green : Brand.grey),
              ]),
              const SizedBox(height: 4),
              Text(str(a['uhid']), style: const TextStyle(color: Brand.teal, fontWeight: FontWeight.w800, letterSpacing: .5)),
              if (loc.isNotEmpty) Text('${typeName(a['roomType'])} · ${locText(loc)}', style: const TextStyle(color: Brand.muted)),
            ]),
          ),
          if (planned.isNotEmpty && active)
            Panel(
              color: Brand.amberSoft,
              borderColor: Brand.amber,
              child: Row(children: [
                const Icon(Icons.event_available_outlined, color: Brand.amber),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Going home ${str(planned['date']) == ymd(DateTime.now()) ? 'today' : str(planned['date'])} · ${slotNames[str(planned['slot'])] ?? ''} ${str(planned['time'])}', style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.ink)),
                    if (str(planned['note']).isNotEmpty) Text(str(planned['note']), style: const TextStyle(color: Brand.muted)),
                  ]),
                ),
              ]),
            ),
          if (active)
            Panel(
              title: 'Actions',
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                if (canPlan)
                  btn(planned.isEmpty ? 'Plan discharge' : 'Change plan', () async {
                    if (await planDischargeDialog(ctx, admissionId, name)) await after();
                  }, icon: Icons.event_available_outlined, color: Brand.amber),
                if (canPlan && planned.isNotEmpty)
                  btn('Cancel plan', () async {
                    if (await guard(ctx, () => Api.delete(Endpoints.planDischarge(admissionId)), ok: 'Plan cancelled')) await after();
                  }, ghost: true, color: Brand.amber),
                if (canPlan)
                  btn('Discharge now', () async {
                    if (await dischargeNow(ctx, admissionId, name)) {
                      onChanged?.call();
                      if (ctx.mounted) Navigator.pop(ctx);
                    }
                  }, icon: Icons.logout, color: Brand.crimson),
                if (canPlan)
                  btn('Add note', () async {
                    final r = await showDialog<bool>(context: ctx, builder: (_) => _NoteDialog(admissionId: admissionId));
                    if (r == true) await after();
                  }, ghost: true),
                if (canMove)
                  btn('Move bed', () async {
                    final r = await showDialog<bool>(context: ctx, builder: (_) => _MoveDialog(admissionId: admissionId, gender: str(a['gender'])));
                    if (r == true) await after();
                  }, ghost: true),
                if (canAssign)
                  btn('Change nurse', () async {
                    final r = await showDialog<bool>(context: ctx, builder: (_) => _NurseDialog(admissionId: admissionId, currentId: str(nurse['id'])));
                    if (r == true) await after();
                  }, ghost: true),
              ]),
            ),
          Panel(
            title: 'Details',
            child: Column(children: [
              kv('Age / Gender', '${str(a['age'])} · ${str(a['gender'])}'),
              kv('Doctor', str(a['doctor'])),
              kv('Diagnosis', str(a['diagnosis'])),
              kv('Patient phone', str(a['phone'])),
              kv('Address', str(a['address'])),
              kv('Attendant', [str(att['name']), str(att['relation']).isEmpty ? '' : '(${str(att['relation'])})', str(att['phone'])].where((e) => e.isNotEmpty).join(' ')),
              kv('Admitted', fmtDT(a['admittedAt'])),
              if (!active) kv('Discharged', fmtDT(a['dischargedAt'])),
              kv('Nurse', str(nurse['name'])),
              kv('Room rate', '${inr(intOf(a['rate']))} / day'),
            ]),
          ),
          Panel(
            title: 'Timeline',
            child: Column(children: [
              for (final h in asList(a['history']))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(margin: const EdgeInsets.only(top: 5, right: 10), width: 9, height: 9, decoration: const BoxDecoration(color: Brand.teal, shape: BoxShape.circle)),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(str(h['text']), style: const TextStyle(color: Brand.ink)),
                        Text('${fmtDT(h['at'])} · ${str(h['by'])}', style: const TextStyle(fontSize: 12, color: Brand.muted)),
                      ]),
                    ),
                  ]),
                ),
            ]),
          ),
        ]);
      }),
    );
  }
}

// ---------- dialogs ----------
class _PlanDialog extends StatefulWidget {
  final String admissionId;
  final String name;
  const _PlanDialog({required this.admissionId, required this.name});
  @override
  State<_PlanDialog> createState() => _PlanDialogState();
}

class _PlanDialogState extends State<_PlanDialog> {
  String _day = 'today', _slot = 'MORNING', _err = '';
  final _time = TextEditingController(), _note = TextEditingController();
  bool _busy = false;

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _err = '';
    });
    final date = _day == 'today' ? ymd(DateTime.now()) : ymd(DateTime.now().add(const Duration(days: 1)));
    final e = await tryRun(() => Api.post(Endpoints.planDischarge(widget.admissionId), {'slot': _slot, 'time': _time.text.trim(), 'note': _note.text.trim(), 'date': date}));
    if (!mounted) return;
    if (e == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _err = e;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Plan discharge · ${widget.name}'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Doctor said "discharge" in the round. Accounts and Supervisor will see this at once.', style: TextStyle(color: Brand.muted, fontSize: 13)),
            gap(14),
            ChoiceRow<String>(options: const {'today': 'Today', 'tomorrow': 'Tomorrow'}, value: _day, onChanged: (v) => setState(() => _day = v)),
            gap(12),
            const Text('When will the patient leave?', style: TextStyle(fontWeight: FontWeight.w700)),
            gap(8),
            ChoiceRow<String>(options: {for (final k in slotNames.keys) k: '${slotNames[k]} · ${slotHints[k]}'}, value: _slot, onChanged: (v) => setState(() => _slot = v)),
            gap(12),
            tf(_time, 'Exact time (optional), e.g. 11 AM'),
            gap(10),
            tf(_note, 'Note (optional)'),
            ErrLine(_err),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: _busy ? null : _save, style: FilledButton.styleFrom(backgroundColor: Brand.amber), child: const Text('Save plan')),
      ],
    );
  }
}

class _NoteDialog extends StatefulWidget {
  final String admissionId;
  const _NoteDialog({required this.admissionId});
  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _text = TextEditingController();
  String _err = '';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add a note'),
      content: SizedBox(width: 420, child: Column(mainAxisSize: MainAxisSize.min, children: [tf(_text, 'Write the note', lines: 3), ErrLine(_err)])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            final e = await tryRun(() => Api.post(Endpoints.admissionNote(widget.admissionId), {'text': _text.text.trim()}));
            if (!mounted) return;
            if (e == null) {
              Navigator.pop(context, true);
            } else {
              setState(() => _err = e);
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _MoveDialog extends StatefulWidget {
  final String admissionId;
  final String gender;
  const _MoveDialog({required this.admissionId, required this.gender});
  @override
  State<_MoveDialog> createState() => _MoveDialogState();
}

class _MoveDialogState extends State<_MoveDialog> {
  BedPick? _pick;
  String _err = '';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Move to another bed'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [BedPicker(gender: widget.gender, onChanged: (p) => setState(() => _pick = p)), ErrLine(_err)])),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          onPressed: _pick == null
              ? null
              : () async {
                  final e = await tryRun(() => Api.post(Endpoints.transfer(widget.admissionId), {'bedId': _pick!.bedId}));
                  if (!mounted) return;
                  if (e == null) {
                    Navigator.pop(context, true);
                  } else {
                    setState(() => _err = e);
                  }
                },
          child: Text(_pick == null ? 'Choose a bed' : 'Move to ${_pick!.label}'),
        ),
      ],
    );
  }
}

class _NurseDialog extends StatefulWidget {
  final String admissionId, currentId;
  const _NurseDialog({required this.admissionId, required this.currentId});
  @override
  State<_NurseDialog> createState() => _NurseDialogState();
}

class _NurseDialogState extends State<_NurseDialog> {
  String? _sel;
  String _err = '';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Change nurse'),
      content: SizedBox(
        width: 420,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: Api.getList(Endpoints.nurses),
          builder: (c, s) {
            if (s.hasError) return const Text('Could not load nurses');
            if (!s.hasData) return const SizedBox(height: 60, child: Loading());
            final opts = <String, String>{};
            for (final n in s.data!) {
              final full = intOf(n['load']) >= intOf(n['cap']) && str(n['id']) != widget.currentId;
              if (!full) opts[str(n['id'])] = '${str(n['name'])} (${intOf(n['load'])}/${intOf(n['cap'])})';
            }
            return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Nurses who already have the maximum patients are not shown.', style: TextStyle(color: Brand.muted, fontSize: 13)),
              gap(10),
              ChoiceRow<String>(options: opts, value: _sel ?? widget.currentId, onChanged: (v) => setState(() => _sel = v)),
              ErrLine(_err),
            ]);
          },
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          onPressed: _sel == null || _sel == widget.currentId
              ? null
              : () async {
                  final e = await tryRun(() => Api.post(Endpoints.assignNurse(widget.admissionId), {'nurseId': _sel}));
                  if (!mounted) return;
                  if (e == null) {
                    Navigator.pop(context, true);
                  } else {
                    setState(() => _err = e);
                  }
                },
          child: const Text('Assign'),
        ),
      ],
    );
  }
}
