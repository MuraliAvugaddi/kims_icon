// patients_screen.dart — everyone in the hospital now, and who went home in the last 7 days. Tap to open the file.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/feature_controllers.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'patient_sheet.dart';

class PatientsScreen extends StatefulWidget {
  const PatientsScreen({super.key});
  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    return GetX<PatientsController>(
      init: PatientsController(),
      builder: (c) => c.view((all, reload) {
        final tab = c.tab.value;
        final q = _q.toLowerCase();
        final list = all.where((p) {
          if (q.isEmpty) return true;
          final loc = asMap(p['location']);
          return '${p['name']} ${p['uhid']} ${p['phone']} ${p['doctor']} ${loc['room'] ?? ''}'.toLowerCase().contains(q);
        }).toList();

        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: kPagePad, children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'in', label: Text('In hospital')),
                ButtonSegment(value: 'out', label: Text('Discharged (7 days)')),
                ButtonSegment(value: 'day', label: Text('By date'), icon: Icon(Icons.calendar_month_outlined)),
              ],
              selected: {tab},
              onSelectionChanged: (s) {
                setState(() => _q = '');
                c.setTab(s.first);
              },
            ),
            if (tab == 'day') ...[
              gap(12),
              Panel(
                color: Brand.tealSoft,
                borderColor: Brand.tealSoft,
                child: Row(children: [
                  IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => c.setDay(c.day.value.subtract(const Duration(days: 1)))),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () async {
                        final d = await showDatePicker(context: context, initialDate: c.day.value, firstDate: DateTime(2024), lastDate: DateTime.now().add(const Duration(days: 1)), helpText: 'Which day were patients admitted?');
                        if (d != null) c.setDay(d);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Icon(Icons.calendar_month, color: Brand.teal),
                          const SizedBox(width: 8),
                          Text(fmtDay(ymd(c.day.value)), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Brand.ink)),
                          const SizedBox(width: 6),
                          const Text('· tap to choose a date', style: TextStyle(color: Brand.muted, fontSize: 12)),
                        ]),
                      ),
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => c.setDay(c.day.value.add(const Duration(days: 1)))),
                ]),
              ),
            ],
            gap(12),
            TextField(decoration: dec('Search name, UHID, phone, doctor or room', suffix: const Icon(Icons.search)), onChanged: (v) => setState(() => _q = v.trim())),
            gap(12),
            Panel(
              title: tab == 'in' ? 'Admitted now' : (tab == 'out' ? 'Discharged' : 'Admitted on this day'),
              trailing: Text('${list.length}', style: const TextStyle(color: Brand.muted)),
              child: list.isEmpty
                  ? const EmptyBox('No patients found')
                  : Column(children: [
                      for (final p in list)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          onTap: () => showPatientSheet(context, str(p['admissionId']), onChanged: reload),
                          title: Text(str(p['name']), style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(tab == 'in'
                              ? '${str(p['uhid'])} · ${locText(asMap(p['location']))} · ${str(p['doctor'])} · ${str(asMap(p['nurse'])['name'], 'no nurse')}'
                              : (tab == 'day'
                                  ? '${str(p['uhid'])} · ${p['location'] == null ? '' : 'Room ${str(asMap(p['location'])['room'])}-${str(asMap(p['location'])['bed'])} · '}${str(p['doctor'])} · admitted ${fmtTime(DateTime.tryParse(str(p['admittedAt']))?.toLocal() ?? DateTime.now())}'
                                  : '${str(p['uhid'])} · ${typeName(p['roomType'])} · ${str(p['doctor'])}')),
                          trailing: tab == 'day'
                              ? (str(p['status']) == 'ADMITTED' ? const Pill('In hospital', bg: Brand.greenSoft, fg: Brand.green) : const Pill('Discharged', bg: Brand.greySoft, fg: Brand.grey))
                              : tab == 'in'
                              ? (asMap(p['planned']).isNotEmpty ? Pill('Going home: ${slotNames[str(asMap(p['planned'])['slot'])] ?? ''}', bg: Brand.greenSoft, fg: Brand.green) : null)
                              : Text(fmtDT(p['dischargedAt']), style: const TextStyle(color: Brand.muted, fontSize: 12)),
                        ),
                    ]),
            ),
          ]),
        );
      }),
    );
  }
}
