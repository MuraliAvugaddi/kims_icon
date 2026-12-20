// bed_map_screen.dart — every floor, block and bed right now, drawn like the whiteboards the nurses already use
// (S.NO · BED NO · IP NO · NAME OF THE DOCTOR · DOA). Tap a row: patient file, or change the cleaning status.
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
            final rows = <BoardRow>[];
            var wardFree = 0, wardTotal = 0;
            for (final r in asList(w['rooms'])) {
              final beds = asList(r['beds']);
              wardTotal += beds.length;
              wardFree += beds.where((b) => str(b['status']) == 'AVAILABLE').length;
              for (final b in beds) {
                if (_match(r, b)) rows.add(BoardRow(r, b));
              }
            }
            if (rows.isEmpty && (_status != null || _q.isNotEmpty)) continue;
            blocks.add(BoardCard(
              floorName: str(f['name']),
              ward: w,
              rows: rows,
              free: wardFree,
              total: wardTotal,
              onTap: (r, b) => _openBed(context, r, b, reload),
            ));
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

// ---------- the whiteboard ----------
const _ink = Color(0xFF1F3A8A); // blue marker
const _red = Color(0xFFC0392B); // red marker
const _grid = Color(0xFF8CA0B3); // ruled lines

class BoardRow {
  final Map<String, dynamic> room, bed;
  BoardRow(this.room, this.bed);
}

String _bedLabel(Map<String, dynamic> room, Map<String, dynamic> bed) {
  final no = str(room['roomNo']), b = str(bed['bedNo']);
  if (asList(room['beds']).length <= 1 && intOf(room['capacity'], 1) <= 1) return no; // single room: 215
  if (room['general'] == true) return '$no-$b'; // ward bed: F-3
  return '$no$b'; // sharing room: 201A
}

String _ddmmyy(dynamic v) {
  final d = parseDt(v);
  if (d == null) return '';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}-${two(d.month)}-${two(d.year % 100)}';
}

const _weekdays = ['MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY', 'SUNDAY'];

class BoardCard extends StatelessWidget {
  final String floorName;
  final Map<String, dynamic> ward;
  final List<BoardRow> rows;
  final int free, total;
  final void Function(Map<String, dynamic> room, Map<String, dynamic> bed) onTap;
  const BoardCard({required this.floorName, required this.ward, required this.rows, required this.free, required this.total, required this.onTap});

  Widget _h(String t, {TextAlign a = TextAlign.left}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        child: Text(t, textAlign: a, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, letterSpacing: .4, color: Colors.black87)),
      );

  Widget _c(Widget child, VoidCallback onTap, {Color? bg}) => InkWell(
        onTap: onTap,
        child: Container(color: bg, constraints: const BoxConstraints(minHeight: 40), alignment: Alignment.centerLeft, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6), child: child),
      );

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final nurses = asList(ward['nurses']);
    final trows = <TableRow>[
      TableRow(decoration: const BoxDecoration(color: Color(0xFFF3F6F9)), children: [_h('S.NO', a: TextAlign.center), _h('BED NO'), _h('IP NO'), _h('NAME OF THE DOCTOR / PATIENT'), _h('DOA'), _h('REMARKS')]),
    ];
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i].room, b = rows[i].bed;
      final p = asMap(b['patient']);
      final st = str(b['status']);
      final planned = asMap(p['planned']);
      void tap() => onTap(r, b);
      final remark = <String>[
        if (planned.isNotEmpty) 'Going home: ${slotNames[str(planned['slot'])] ?? ''}',
        if (p.isEmpty && st != 'AVAILABLE') statusLabel(st),
        if (str(b['note']).isNotEmpty) str(b['note']),
        if (intOf(r['openTickets']) > 0) '${intOf(r['openTickets'])} issue',
      ].join(' · ');
      trows.add(TableRow(children: [
        _c(Text('${i + 1}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)), tap),
        _c(Text(_bedLabel(r, b), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Colors.black87)), tap),
        _c(Text(str(p['uhid']), style: const TextStyle(color: _ink, fontWeight: FontWeight.w700, fontSize: 13)), tap),
        _c(
          p.isEmpty
              ? Text(st == 'AVAILABLE' ? 'free' : '', style: const TextStyle(color: Color(0xFFB0BEC8), fontStyle: FontStyle.italic))
              : Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text('DR. ${str(p['doctor']).replaceFirst(RegExp(r'^dr\.?\s*', caseSensitive: false), '').toUpperCase()}', style: const TextStyle(color: _ink, fontWeight: FontWeight.w800, fontSize: 13.5)),
                  Text('${str(p['name'])} · ${str(p['age'])}${str(p['gender']).isEmpty ? '' : str(p['gender'])[0]}', style: const TextStyle(color: Brand.muted, fontSize: 12)),
                ]),
          tap,
        ),
        _c(Text(_ddmmyy(p['admittedAt']), style: const TextStyle(color: _red, fontWeight: FontWeight.w800, fontSize: 13)), tap),
        _c(Text(remark, style: TextStyle(color: planned.isNotEmpty ? Brand.green : (p.isEmpty ? statusColor(st) : Brand.ink), fontSize: 12.5, fontWeight: FontWeight.w600)), tap, bg: p.isEmpty && st != 'AVAILABLE' ? statusSoft(st).withAlpha(120) : null),
      ]));
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6), border: Border.all(color: const Color(0xFFB9C3CC), width: 5), boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 14, offset: Offset(0, 6))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // top of the board: date / day, title, hospital name
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 6, spacing: 16, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('DATE : ${_ddmmyy(now)}', style: const TextStyle(color: _red, fontWeight: FontWeight.w800, fontSize: 14)),
              Text('DAY  : ${_weekdays[now.weekday - 1]}', style: const TextStyle(color: _red, fontWeight: FontWeight.w800, fontSize: 14)),
            ]),
            Column(children: [
              Text('${floorName.toUpperCase()} · ${str(ward['name']).toUpperCase()}', textAlign: TextAlign.center, style: const TextStyle(color: _ink, fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: .5)),
              const Text('KIMS ICON HOSPITAL', style: TextStyle(color: _ink, fontWeight: FontWeight.w700, fontSize: 12, letterSpacing: 1.5)),
            ]),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(border: Border.all(color: _grid), borderRadius: BorderRadius.circular(4)),
              child: Text('$free free / $total beds', style: TextStyle(fontWeight: FontWeight.w800, color: free == 0 ? _red : Brand.green)),
            ),
          ]),
        ),
        // the ruled table
        LayoutBuilder(builder: (context, box) {
          final table = Table(
            border: TableBorder.all(color: _grid, width: 1),
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            columnWidths: const {0: FixedColumnWidth(52), 1: FixedColumnWidth(84), 2: FixedColumnWidth(110), 3: FlexColumnWidth(3), 4: FixedColumnWidth(90), 5: FlexColumnWidth(2)},
            children: trows,
          );
          if (box.maxWidth >= 700) return table;
          return SingleChildScrollView(scrollDirection: Axis.horizontal, child: SizedBox(width: 700, child: table));
        }),
        // bottom of the board: nurse name box
        Container(
          margin: const EdgeInsets.all(12),
          decoration: BoxDecoration(border: Border.all(color: _grid)),
          child: Column(children: [
            _footLine('NURSE NAME', nurses.isEmpty ? 'not assigned' : nurses.map((n) => str(n['name'])).join(', '), warn: nurses.isEmpty),
            const Divider(height: 1, color: _grid),
            _footLine('ALLOCATED BEDS', '${total - free} in use · $free free'),
          ]),
        ),
      ]),
    );
  }

  Widget _footLine(String k, String v, {bool warn = false}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(children: [
          Text('$k : ', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, letterSpacing: .3)),
          Expanded(child: Text(v, style: TextStyle(color: warn ? _red : _ink, fontWeight: FontWeight.w800, fontSize: 14))),
        ]),
      );
}
