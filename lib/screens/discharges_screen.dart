// discharges_screen.dart — "Who is going home today?"  Accounts and Supervisor use this to promise free rooms
// for the evening or night. The nurse sees her own patients here.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/feature_controllers.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'patient_sheet.dart';

class DischargesScreen extends StatelessWidget {
  const DischargesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GetX<DischargesController>(
      init: DischargesController(),
      builder: (c) => c.view((d, reload) {
        final planned = asList(d['planned']);
        final done = asList(d['done']);
        final freeNow = asMap(d['freeNow']);
        final willFree = asMap(d['willFree']);
        final isNurse = Api.role == 'NURSE';

        Widget slotPanel(String slot) {
          final list = planned.where((p) => str(asMap(p['planned'])['slot']) == slot).toList();
          return Panel(
            title: slotNames[slot],
            trailing: Text('${slotHints[slot]} · ${list.length}', style: const TextStyle(color: Brand.muted, fontSize: 12)),
            child: list.isEmpty
                ? const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Text('No one', style: TextStyle(color: Brand.muted)))
                : Column(children: [
                    for (final p in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => showPatientSheet(context, str(p['admissionId']), onChanged: reload),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: Brand.bg, borderRadius: BorderRadius.circular(10)),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Expanded(child: Text(str(p['name']), style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.ink))),
                                if (p['overdue'] == true) const Pill('Overdue', bg: Brand.crimsonSoft, fg: Brand.crimson),
                              ]),
                              const SizedBox(height: 2),
                              Text('${locText(asMap(p['location']))} · ${str(asMap(p['location'])['floor'])} · ${typeName(asMap(p['location'])['type'])}', style: const TextStyle(fontSize: 12, color: Brand.muted)),
                              Text('${str(p['doctor'])} · Nurse ${str(asMap(p['nurse'])['name'], '—')}${str(asMap(p['planned'])['time']).isEmpty ? '' : ' · ${str(asMap(p['planned'])['time'])}'}', style: const TextStyle(fontSize: 12, color: Brand.muted)),
                            ]),
                          ),
                        ),
                      ),
                  ]),
          );
        }

        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: kPagePad, children: [
            if (!isNurse) ...[
              Grid(minWidth: 150, children: [
                for (final k in typeOrder) StatTile('${intOf(freeNow[k])} free', typeName(k), sub: intOf(willFree[k]) > 0 ? '+${intOf(willFree[k])} today' : null, color: Brand.green),
              ]),
              gap(14),
            ],
            Panel(
              color: Brand.tealSoft,
              borderColor: Brand.tealSoft,
              child: Text(
                planned.isEmpty
                    ? 'No discharge is planned yet. Nurses add them after the doctor\'s morning round.'
                    : '${planned.length} patient${planned.length == 1 ? '' : 's'} going home today. ${isNurse ? 'Tap a patient to discharge.' : 'These rooms will be free — you can promise them to new patients for the evening or night.'}',
                style: const TextStyle(color: Brand.ink, fontWeight: FontWeight.w600),
              ),
            ),
            Grid(minWidth: 240, children: [for (final s in slotNames.keys) slotPanel(s)]),
            Panel(
              title: 'Already discharged today',
              trailing: Text('${done.length}', style: const TextStyle(color: Brand.muted)),
              child: done.isEmpty
                  ? const EmptyBox('No one yet')
                  : Column(children: [
                      for (final x in done)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(str(x['name']), style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${str(x['uhid'])} · ${typeName(x['roomType'])}'),
                          trailing: Text(fmtTime(parseDt(x['dischargedAt']) ?? DateTime.now()), style: const TextStyle(color: Brand.muted)),
                        ),
                    ]),
            ),
          ]),
        );
      }),
    );
  }
}
