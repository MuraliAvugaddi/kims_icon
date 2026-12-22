// meals_screen.dart — how many plates for the kitchen (everyone gets the same food), Excel only,
// and what happened in the last 7 days (plates made, how many were really served).
// The Excel opens in the phone/browser through a short-lived download link made by the server.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/feature_controllers.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';

class MealsScreen extends StatelessWidget {
  const MealsScreen({super.key});

  Future<void> _download(BuildContext context, Map<String, String> query) async {
    await guard(context, () async {
      final url = await Get.find<MealsController>().downloadUrl(query);
      final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication, webOnlyWindowName: '_self');
      if (!ok) throw ApiException('Could not open the download. Please try again.');
    });
  }

  // Excel of everybody in hospital: floor, block, room/bed, patient, UHID, doctor, nurse.
  Future<void> _downloadPatients(BuildContext context) async {
    await guard(context, () async {
      final r = await Api.getMap(Endpoints.patientsTodayLink);
      final ok = await launchUrl(Uri.parse('${Api.origin}${str(r['path'])}'), mode: LaunchMode.externalApplication, webOnlyWindowName: '_self');
      if (!ok) throw ApiException('Could not open the download. Please try again.');
    });
  }

  @override
  Widget build(BuildContext context) {
    return GetX<MealsController>(
      init: MealsController(),
      builder: (c) => c.view((data, reload) {
        final m = asMap(data['m']);
        final files = asList(data['f']);
        final hist = asList(data['h']);
        final byFloor = asMap(m['byFloor']);

        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: kPagePad, children: [
            Grid(minWidth: 200, children: [
              StatTile('${intOf(m['total'])}', 'Plates per meal today', sub: 'same food for everyone', color: Brand.green),
              StatTile('${byFloor.length}', 'Floors', color: Brand.teal),
            ]),
            gap(16),
            Panel(
              title: 'Download Excel for the chef',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Each Excel file has: Summary (how much to cook), Floor-wise list, Room-wise list, and the plate list with patient name + room number + a tick column for serving.', style: TextStyle(color: Brand.muted)),
                gap(12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  btn('Breakfast', () => _download(context, {'meal': 'breakfast'}), icon: Icons.download_outlined),
                  btn('Lunch', () => _download(context, {'meal': 'lunch'}), icon: Icons.download_outlined),
                  btn('Dinner', () => _download(context, {'meal': 'dinner'}), icon: Icons.download_outlined),
                  btn('All 3 meals', () => _download(context, {'meal': 'all'}), icon: Icons.download_outlined, ghost: true),
                ]),
              ]),
            ),
            // who gets food: room + bed (A / B) + patient name — the list the serving staff tick off
            Panel(
              title: 'Who gets food (${asList(m['list']).length} patients)',
              trailing: btn('Excel', () => _downloadPatients(context), icon: Icons.download_outlined, small: true),
              child: asList(m['list']).isEmpty
                  ? const EmptyBox('No patients in hospital')
                  : Table(
                      border: TableBorder(horizontalInside: BorderSide(color: Brand.line)),
                      columnWidths: const {0: FixedColumnWidth(90), 1: FlexColumnWidth(3), 2: FlexColumnWidth(2)},
                      children: [
                        const TableRow(children: [
                          Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('ROOM / BED', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Brand.muted))),
                          Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('PATIENT NAME', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Brand.muted))),
                          Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('FLOOR · BLOCK', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Brand.muted))),
                        ]),
                        for (final r in asList(m['list']))
                          TableRow(children: [
                            Padding(padding: const EdgeInsets.symmetric(vertical: 9), child: Text(str(r['bed']), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Brand.ink))),
                            Padding(padding: const EdgeInsets.symmetric(vertical: 9), child: Text(str(r['patient']), style: const TextStyle(fontWeight: FontWeight.w700))),
                            Padding(padding: const EdgeInsets.symmetric(vertical: 9), child: Text('${str(r['floor'])} · ${str(r['block'])}', style: const TextStyle(color: Brand.muted, fontSize: 13))),
                          ]),
                      ],
                    ),
            ),
            Panel(
              title: 'Last 7 days — plates made and meals served',
              trailing: const Text('"Served" comes from the Patient Care rounds', style: TextStyle(color: Brand.muted, fontSize: 12)),
              child: hist.isEmpty ? const EmptyBox('No history yet') : _HistoryTable(hist),
            ),
            Grid(minWidth: 380, children: [
              Panel(
                title: 'Plates by floor',
                child: byFloor.isEmpty
                    ? const EmptyBox('No patients')
                    : Wrap(spacing: 8, runSpacing: 8, children: [for (final e in byFloor.entries) Pill('${e.key} × ${e.value}', bg: Brand.crimsonSoft, fg: Brand.crimson)]),
              ),
            ]),
            Panel(
              title: 'Automatic sheets',
              trailing: const Text('breakfast 5:30 · lunch 10:30 · dinner 4:30', style: TextStyle(color: Brand.muted, fontSize: 12)),
              child: files.isEmpty
                  ? const EmptyBox('No automatic sheet yet. The first one appears after the next meal time.')
                  : Column(children: [
                      for (final f in files.take(12))
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Row(children: [
                            Text(str(f['meal']).isEmpty ? '' : str(f['meal'])[0].toUpperCase() + str(f['meal']).substring(1), style: const TextStyle(fontWeight: FontWeight.w800)),
                            const SizedBox(width: 8),
                            Pill(f['auto'] == true ? 'auto' : 'manual', bg: f['auto'] == true ? Brand.tealSoft : Brand.amberSoft, fg: f['auto'] == true ? Brand.teal : Brand.amber),
                          ]),
                          subtitle: Text('${fmtDT(f['at'])} · ${intOf(f['plates'])} plates'),
                          trailing: IconButton(icon: const Icon(Icons.download_outlined, color: Brand.teal), onPressed: () => _download(context, {'fileId': str(f['_id'])})),
                        ),
                    ]),
            ),
          ]),
        );
      }),
    );
  }
}

/// One row per day, three columns (breakfast / lunch / dinner). Yesterday is highlighted.
class _HistoryTable extends StatelessWidget {
  final List<Map<String, dynamic>> days;
  const _HistoryTable(this.days);

  static const _meals = ['breakfast', 'lunch', 'dinner'];

  Widget _cell(Map<String, dynamic> m) {
    final plates = m['plates'];
    final served = intOf(m['served']), not = intOf(m['notServed']);
    if (plates == null && served == 0 && not == 0) return const Text('—', style: TextStyle(color: Brand.muted));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (plates != null) Text('${intOf(plates)} plates', style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.ink)),
      Text('ate $served', style: const TextStyle(color: Brand.green, fontWeight: FontWeight.w700, fontSize: 12)),
      if (not > 0) Text('not served $not', style: const TextStyle(color: Brand.crimson, fontWeight: FontWeight.w700, fontSize: 12)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    const head = TextStyle(fontWeight: FontWeight.w800, color: Brand.muted, fontSize: 12);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width > 700 ? 640 : 520),
        child: Column(children: [
          const Row(children: [
            SizedBox(width: 110, child: Text('DAY', style: head)),
            SizedBox(width: 130, child: Text('BREAKFAST', style: head)),
            SizedBox(width: 130, child: Text('LUNCH', style: head)),
            SizedBox(width: 130, child: Text('DINNER', style: head)),
          ]),
          const Divider(),
          for (var i = 0; i < days.length; i++)
            Container(
              color: i == 1 ? Brand.amberSoft : null,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  width: 110,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(i == 0 ? 'Today' : (i == 1 ? 'Yesterday' : str(days[i]['date'])), style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.ink)),
                    if (i < 2) Text(str(days[i]['date']), style: const TextStyle(color: Brand.muted, fontSize: 11)),
                  ]),
                ),
                for (final m in _meals) SizedBox(width: 130, child: _cell(asMap(asMap(days[i]['meals'])[m]))),
              ]),
            ),
        ]),
      ),
    );
  }
}