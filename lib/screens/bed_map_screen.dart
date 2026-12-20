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

  // ---- top: floor tabs (underline style) ----
  Widget _floorTabs(List floors) {
    Widget tab(String label, bool on, VoidCallback tap) => InkWell(
          onTap: tap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
            margin: const EdgeInsets.only(right: 22),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: on ? Brand.crimson : Colors.transparent, width: 3))),
            child: Text(label, style: TextStyle(fontSize: 15, fontWeight: on ? FontWeight.w800 : FontWeight.w600, color: on ? Brand.ink : Brand.muted)),
          ),
        );
    return Container(
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Brand.line))),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          tab('All floors', _floor == null, () => setState(() => _floor = null)),
          for (final f in floors) tab(str(f['name']), _floor == str(f['name']), () => setState(() => _floor = str(f['name']))),
        ]),
      ),
    );
  }

  // ---- the 5 status numbers, they also work as filters ----
  Widget _statusStrip(Map<String, int> counts, int total) {
    Widget cell(String? st, String label, int n, Color c) {
      final on = _status == st;
      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _status = on ? null : st),
        child: Container(
          width: 118,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: on ? c.withOpacity(.10) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: on ? c : Brand.line, width: on ? 1.6 : 1),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$n', style: TextStyle(fontSize: 24, height: 1.1, fontWeight: FontWeight.w800, color: c)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Brand.muted)),
          ]),
        ),
      );
    }

    return Wrap(spacing: 10, runSpacing: 10, children: [
      cell(null, 'All beds', total, Brand.ink),
      for (final st in _statuses) cell(st, statusLabel(st), counts[st] ?? 0, statusColor(st)),
    ]);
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
            final cards = <Widget>[];
            var wardFree = 0, wardTotal = 0;
            for (final r in asList(w['rooms'])) {
              final beds = asList(r['beds']);
              wardTotal += beds.length;
              wardFree += beds.where((b) => str(b['status']) == 'AVAILABLE').length;
              final shown = beds.where((b) => _match(r, b)).toList();
              if (shown.isEmpty) continue;
              cards.add(_RoomCard(room: r, beds: shown, onBed: (b) => _openBed(context, r, b, reload)));
            }
            if (cards.isEmpty && (_status != null || _q.isNotEmpty)) continue;
            final used = wardTotal == 0 ? 0.0 : (wardTotal - wardFree) / wardTotal;
            blocks.add(Padding(
              padding: const EdgeInsets.fromLTRB(0, 22, 0, 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                Container(width: 4, height: 22, decoration: BoxDecoration(color: Brand.teal, borderRadius: BorderRadius.circular(2))),
                const SizedBox(width: 10),
                Flexible(child: Text(_floor == null ? '${str(f['name'])}  ·  ${str(w['name'])}' : str(w['name']), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Brand.ink))),
                const SizedBox(width: 14),
                SizedBox(width: 70, child: ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: used, minHeight: 6, backgroundColor: Brand.greySoft, color: Brand.crimson))),
                const SizedBox(width: 10),
                Text('$wardFree free of $wardTotal', style: const TextStyle(color: Brand.muted, fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
            ));
            blocks.add(Wrap(spacing: 12, runSpacing: 12, children: cards));
          }
        }

        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: kPagePad, children: [
            _floorTabs(floors),
            gap(14),
            _statusStrip(counts, total),
            gap(14),
            TextField(decoration: dec('Search patient, UHID, room or comment', icon: Icons.search), onChanged: (v) => setState(() => _q = v.trim())),
            if (!canEdit) const Padding(padding: EdgeInsets.only(top: 10), child: Text('Tap a bed with a patient name to open the file.', style: TextStyle(color: Brand.muted, fontSize: 13))),
            if (blocks.isEmpty) const Padding(padding: EdgeInsets.only(top: 20), child: EmptyBox('Nothing matches')),
            ...blocks,
          ]),
        );
      }),
    );
  }
}

// One room = one small card. Beds are listed inside it, one slim line each: coloured dot, bed name, patient or "Free".
// Big wards (4+ beds) get a wider card with two columns so they do not become a very long list.
class _RoomCard extends StatelessWidget {
  final Map<String, dynamic> room;
  final List beds;
  final void Function(Map<String, dynamic>) onBed;
  const _RoomCard({required this.room, required this.beds, required this.onBed});

  @override
  Widget build(BuildContext context) {
    final wide = beds.length >= 4;
    final maxW = MediaQuery.of(context).size.width - 32;
    final w = (wide ? 420.0 : 206.0).clamp(0.0, maxW < 206 ? 206.0 : maxW).toDouble();
    final issues = intOf(room['openTickets']);
    final allFree = beds.every((b) => str(b['status']) == 'AVAILABLE');
    final anyBusy = beds.any((b) => str(b['status']) == 'OCCUPIED');
    final edge = anyBusy ? Brand.crimson : (allFree ? Brand.green : Brand.amber);
    return Container(
      width: w,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Brand.line)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(height: 4, color: edge),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: Row(children: [
              Text(str(room['roomNo']), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Brand.ink, letterSpacing: -.3)),
              const SizedBox(width: 8),
              Expanded(child: Text(typeName(room['type']), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Brand.muted, fontWeight: FontWeight.w600))),
              if (issues > 0) Tooltip(message: '$issues open issue', child: const Icon(Icons.warning_amber_rounded, size: 18, color: Brand.crimson)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
            child: Wrap(children: [
              for (final b in beds) SizedBox(width: wide ? (w - 12) / 2 : w - 12, child: _bedLine(asMap(b))),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _bedLine(Map<String, dynamic> b) {
    final s = str(b['status']);
    final p = asMap(b['patient']);
    final home = asMap(p['planned']).isNotEmpty;
    final note = str(b['note']);
    final c = statusColor(s);
    final single = beds.length == 1 && str(room['type']) == 'SINGLE';
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => onBed(b),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Row(children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.withOpacity(.14), borderRadius: BorderRadius.circular(8)),
            child: Text(single ? '●' : str(b['bedNo']), style: TextStyle(fontSize: single ? 10 : 12, fontWeight: FontWeight.w800, color: c)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: p.isNotEmpty
                ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(str(p['name']), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Brand.ink)),
                    Text('${str(p['age'])}y · ${str(asMap(p['nurse'])['name'], 'no nurse')}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Brand.muted)),
                  ])
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s == 'AVAILABLE' ? 'Free' : statusLabel(s), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: s == 'AVAILABLE' ? Brand.green : c)),
                    if (note.isNotEmpty) Text(note, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Brand.muted)),
                  ]),
          ),
          if (home) const Tooltip(message: 'Going home today', child: Icon(Icons.logout, size: 16, color: Brand.green)),
        ]),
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
