// board_card.dart — one block drawn like the whiteboard (S.NO · BED NO · IP NO · doctor · DOA · remarks).
// Used on the nurse's home screen: she sees the board of her own block(s).
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/util.dart';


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
