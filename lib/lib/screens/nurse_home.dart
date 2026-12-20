// nurse_home.dart — "My Patients": a nurse sees only her own patients (max 9).
// After the doctor's round she taps "Plan discharge"; when the patient leaves she taps "Discharge".
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/feature_controllers.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'bed_map_screen.dart' show BoardCard, BoardRow;
import 'patient_sheet.dart';

class NurseHome extends StatelessWidget {
  const NurseHome({super.key});

  String _greeting() {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good morning' : (h < 17 ? 'Good afternoon' : 'Good evening');
  }

  @override
  Widget build(BuildContext context) {
    return GetX<NurseHomeController>(
      init: NurseHomeController(),
      builder: (c) => c.view((data, reload) {
        final list = asList(data['list']);
        final boards = asList(data['boards']);
        final cap = intOf(data['cap'], 9);
        final today = ymd(DateTime.now());
        final going = list.where((p) {
          final pl = asMap(p['planned']);
          return pl.isNotEmpty && str(pl['date']).compareTo(today) <= 0;
        }).length;
        final first = Api.name.split(' ').first;

        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: kPagePad, children: [
            Container(
              padding: const EdgeInsets.all(20),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(gradient: const LinearGradient(colors: [Brand.teal, Brand.tealDark]), borderRadius: BorderRadius.circular(18)),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${_greeting()}, $first', style: const TextStyle(color: Color(0xE6FFFFFF))),
                    const SizedBox(height: 4),
                    Text('${list.length} of $cap patients', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: SizedBox(
                        height: 8,
                        width: 220,
                        child: Stack(children: [
                          Container(color: const Color(0x44FFFFFF)),
                          FractionallySizedBox(widthFactor: (list.length / cap).clamp(0.0, 1.0).toDouble(), child: Container(color: Colors.white)),
                        ]),
                      ),
                    ),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('$going', style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800)),
                  const Text('going home today', style: TextStyle(color: Color(0xE6FFFFFF))),
                ]),
              ]),
            ),
            if (boards.isEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Brand.amberSoft, borderRadius: BorderRadius.circular(12)),
                child: const Text('No block is assigned to you yet. Ask the Health Director to assign you to a block (for example F Ward or Rooms 1).', style: TextStyle(color: Brand.ink, fontWeight: FontWeight.w600)),
              ),
            for (final b in boards)
              BoardCard(
                floorName: str(b['floor']),
                ward: asMap(b['ward']),
                rows: [
                  for (final r in asList(asMap(b['ward'])['rooms']))
                    for (final bed in asList(r['beds'])) BoardRow(r, bed),
                ],
                free: [for (final r in asList(asMap(b['ward'])['rooms'])) for (final bed in asList(r['beds'])) if (str(bed['status']) == 'AVAILABLE') bed].length,
                total: [for (final r in asList(asMap(b['ward'])['rooms'])) for (final bed in asList(r['beds'])) bed].length,
                onTap: (room, bed) {
                  final pt = asMap(bed['patient']);
                  if (pt.isNotEmpty) showPatientSheet(context, str(pt['admissionId']), onChanged: reload);
                },
              ),
            Panel(
              color: Brand.tealSoft,
              borderColor: Brand.tealSoft,
              child: const Text("After the doctor's round: open a patient and tap Plan discharge so Accounts and the Supervisor know which rooms will be free.", style: TextStyle(color: Brand.ink, fontWeight: FontWeight.w600)),
            ),
            if (list.isEmpty) const Panel(child: EmptyBox('No patients assigned to you right now')),
            Grid(minWidth: 320, children: [
              for (final p in list)
                Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(spacing: 6, runSpacing: 4, children: [
                      Pill(str(asMap(p['location'])['floor'])),
                      Pill('Room ${str(asMap(p['location'])['room'])}-${str(asMap(p['location'])['bed'])}'),
                      Pill(typeName(asMap(p['location'])['type'])),
                    ]),
                    gap(8),
                    Row(children: [
                      Flexible(child: Text(str(p['name']), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Brand.ink))),
                    ]),
                    const SizedBox(height: 4),
                    Text('${str(p['age'])}y ${str(p['gender'])} · ${str(p['doctor'])}', style: const TextStyle(color: Brand.muted)),
                    if (str(p['diagnosis']).isNotEmpty) Text(str(p['diagnosis']), style: const TextStyle(color: Brand.muted)),
                    Text('Attendant: ${str(asMap(p['attendant'])['name'])} ${str(asMap(p['attendant'])['phone'])}', style: const TextStyle(color: Brand.muted, fontSize: 13)),
                    if (asMap(p['planned']).isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Pill('Going home: ${slotNames[str(asMap(p['planned'])['slot'])] ?? ''}', bg: Brand.greenSoft, fg: Brand.green),
                      ),
                    gap(12),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      btn('Open file', () => showPatientSheet(context, str(p['admissionId']), onChanged: reload), ghost: true, small: true),
                      btn(asMap(p['planned']).isEmpty ? 'Plan discharge' : 'Change plan', () async {
                        if (await planDischargeDialog(context, str(p['admissionId']), str(p['name']))) {
                          if (context.mounted) toast(context, 'Saved. Accounts and Supervisor can see it now.');
                          await reload();
                        }
                      }, small: true, color: Brand.amber),
                      btn('Discharge', () async {
                        if (await dischargeNow(context, str(p['admissionId']), str(p['name']))) await reload();
                      }, small: true, color: Brand.crimson),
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
