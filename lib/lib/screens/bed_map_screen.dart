// bed_map_screen.dart — every floor, room and bed right now. Tap a bed: patient file, or change the cleaning status.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/feature_controllers.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'patient_sheet.dart';

const _statuses = ['AVAILABLE', 'OCCUPIED', 'NEEDS_CLEANING', 'CLEANING', 'MAINTENANCE'];
const _next = {
  'NEEDS_CLEANING': ['CLEANING', 'MAINTENANCE'],
  'CLEANING': ['AVAILABLE', 'NEEDS_CLEANING', 'MAINTENANCE'],
  'AVAILABLE': ['NEEDS_CLEANING', 'MAINTENANCE'],
  'MAINTENANCE': ['NEEDS_CLEANING'],
  'OCCUPIED': <String>[],
};
const _actionLabel = {'AVAILABLE': 'Mark ready (free)', 'CLEANING': 'Start cleaning', 'NEEDS_CLEANING': 'Needs cleaning', 'MAINTENANCE': 'Under maintenance'};

class BedMapScreen extends StatefulWidget {
  const BedMapScreen({super.key});
  @override
  State<BedMapScreen> createState() => _BedMapScreenState();
}

class _BedMapScreenState extends State<BedMapScreen> {
  String? _floor, _status;
  String _q = '';

  bool _match(Map<String, dynamic> room, Map<String, dynamic> bed) {
    if (_status != null && str(bed['status']) != _status) return false;
    if (_q.isEmpty) return true;
    final p = asMap(bed['patient']);
    final hay = '${p['name'] ?? ''} ${p['uhid'] ?? ''} ${room['roomNo']} ${bed['note'] ?? ''}'.toLowerCase();
    return hay.contains(_q.toLowerCase());
  }

  Future<void> _openBed(BuildContext context, Map<String, dynamic> room, Map<String, dynamic> bed, Future<void> Function() reload) async {
    final p = asMap(bed['patient']);
    if (p.isNotEmpty) {
      await showPatientSheet(context, str(p['admissionId']), onChanged: reload);
      return;
    }
    final changed = await showDialog<bool>(context: context, builder: (_) => _BedDialog(room: room, bed: bed));
    if (changed == true) await reload();
  }

  @override
  Widget build(BuildContext context) {
    return GetX<BedMapController>(
      init: BedMapController(),
      builder: (c) => c.view((floors, reload) {
        final counts = {for (final s in _statuses) s: 0};
        var total = 0;
        for (final f in floors) {
          for (final w in asList(f['wards'])) {
            for (final r in asList(w['rooms'])) {
              for (final b in asList(r['beds'])) {
                total++;
                counts[str(b['status'])] = (counts[str(b['status'])] ?? 0) + 1;
              }
            }
          }
        }
        final canEdit = ['SUPERVISOR', 'DIRECTOR'].contains(Api.role);

        final blocks = <Widget>[];
        for (final f in floors) {
          if (_floor != null && str(f['name']) != _floor) continue;
          for (final w in asList(f['wards'])) {
            final roomCards = <Widget>[];
            var wardFree = 0, wardTotal = 0;
            for (final r in asList(w['rooms'])) {
              final beds = asList(r['beds']);
              wardTotal += beds.length;
              wardFree += beds.where((b) => str(b['status']) == 'AVAILABLE').length;
              final shown = beds.where((b) => _match(r, b)).toList();
              if (shown.isEmpty) continue;
              roomCards.add(Panel(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text('Room ${str(r['roomNo'])}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Brand.ink)),
                    if (intOf(r['openTickets']) > 0) ...[const SizedBox(width: 8), Pill('${intOf(r['openTickets'])} issue', bg: Brand.crimsonSoft, fg: Brand.crimson)],
                    const Spacer(),
                    Pill(typeName(r['type'])),
                  ]),
                  gap(8),
                  for (final b in shown) _bedRow(context, r, b, reload),
                ]),
              ));
            }
            if (roomCards.isEmpty && (_status != null || _q.isNotEmpty)) continue;
            blocks.add(Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 8),
              child: Row(children: [
                Text('${str(f['name'])} · ${str(w['name'])}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Brand.ink)),
                const SizedBox(width: 10),
                Text('$wardFree free of $wardTotal beds', style: const TextStyle(color: Brand.muted, fontSize: 13)),
              ]),
            ));
            blocks.add(Grid(minWidth: 290, children: roomCards));
          }
        }

        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: kPagePad, children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              ChoiceChip(label: const Text('All floors'), selected: _floor == null, onSelected: (_) => setState(() => _floor = null)),
              for (final f in floors) ChoiceChip(label: Text(str(f['name'])), selected: _floor == str(f['name']), onSelected: (_) => setState(() => _floor = str(f['name']))),
            ]),
            gap(10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ChoiceChip(label: Text('All ($total)'), selected: _status == null, onSelected: (_) => setState(() => _status = null)),
              for (final s in _statuses)
                ChoiceChip(
                  avatar: CircleAvatar(radius: 5, backgroundColor: statusColor(s)),
                  label: Text('${statusLabel(s)} (${counts[s]})'),
                  selected: _status == s,
                  onSelected: (_) => setState(() => _status = _status == s ? null : s),
                ),
            ]),
            gap(10),
            TextField(decoration: dec('Search patient, UHID, room or comment…', suffix: const Icon(Icons.search)), onChanged: (v) => setState(() => _q = v.trim())),
            gap(12),
            if (!canEdit) const Padding(padding: EdgeInsets.only(bottom: 8), child: Text('Tap an occupied bed to open the patient file.', style: TextStyle(color: Brand.muted, fontSize: 13))),
            if (blocks.isEmpty) const EmptyBox('Nothing matches'),
            ...blocks,
          ]),
        );
      }),
    );
  }

  Widget _bedRow(BuildContext context, Map<String, dynamic> room, Map<String, dynamic> bed, Future<void> Function() reload) {
    final s = str(bed['status']);
    final p = asMap(bed['patient']);
    final planned = asMap(p['planned']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _openBed(context, room, bed, reload),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Container(
            decoration: BoxDecoration(color: statusSoft(s).withAlpha(110), border: Border.all(color: Brand.line), borderRadius: BorderRadius.circular(10)),
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Container(width: 5, color: statusColor(s)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Text('Bed ${str(bed['bedNo'])}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Brand.muted)),
                        const Spacer(),
                        Text(statusLabel(s).toUpperCase(), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11, color: statusColor(s))),
                      ]),
                      if (p.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Row(children: [
                          Flexible(child: Text(str(p['name']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Brand.ink))),
                        ]),
                        Text('${str(p['age'])}y · ${str(p['doctor'])} · ${str(asMap(p['nurse'])['name'], 'no nurse')}', style: const TextStyle(fontSize: 12, color: Brand.muted)),
                        if (planned.isNotEmpty) Text('Going home: ${slotNames[str(planned['slot'])] ?? ''}', style: const TextStyle(fontSize: 12, color: Brand.green, fontWeight: FontWeight.w700)),
                      ],
                      if (str(bed['note']).isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(color: Brand.amberSoft, borderRadius: BorderRadius.circular(6)),
                          child: Text(str(bed['note']), style: const TextStyle(fontSize: 12, color: Brand.ink)),
                        ),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------- change status / write a comment on a bed that has no patient ----------
class _BedDialog extends StatefulWidget {
  final Map<String, dynamic> room;
  final Map<String, dynamic> bed;
  const _BedDialog({required this.room, required this.bed});
  @override
  State<_BedDialog> createState() => _BedDialogState();
}

class _BedDialogState extends State<_BedDialog> {
  late final TextEditingController _note = TextEditingController(text: str(widget.bed['note']));
  String _err = '';

  Future<void> _run(Future<void> Function() fn) async {
    final e = await tryRun(fn);
    if (!mounted) return;
    if (e == null) {
      Navigator.pop(context, true);
    } else {
      setState(() => _err = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = str(widget.bed['status']);
    final canEdit = ['SUPERVISOR', 'DIRECTOR'].contains(Api.role);
    final id = str(widget.bed['id']);
    return AlertDialog(
      title: Text('Room ${str(widget.room['roomNo'])} · Bed ${str(widget.bed['bedNo'])}'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Pill(statusLabel(s), bg: statusSoft(s), fg: statusColor(s)),
            gap(10),
            if (!canEdit) Text(str(widget.bed['note']).isEmpty ? 'No comment on this bed.' : str(widget.bed['note'])),
            if (canEdit) ...[
              tf(_note, 'Comment (dirty washroom, AC not working…)'),
              gap(10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final n in (_next[s] ?? <String>[]))
                  btn(_actionLabel[n] ?? n, () => _run(() => Api.patch(Endpoints.bedStatus(id), {'status': n, 'note': _note.text.trim()})), small: true, color: statusColor(n)),
                btn('Save comment only', () => _run(() => Api.post(Endpoints.bedComment(id), {'note': _note.text.trim()})), small: true, ghost: true),
              ]),
            ],
            ErrLine(_err),
          ]),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Close'))],
    );
  }
}
