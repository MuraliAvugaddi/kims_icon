// nurses_screen.dart — each nurse, her blocks (boards) and her patients. The nurse of a block is set in Hospital Structure.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/feature_controllers.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'patient_sheet.dart';

class NursesScreen extends StatelessWidget {
  const NursesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GetX<NursesController>(
      init: NursesController(),
      builder: (c) => c.view((data, reload) {
        final nurses = asList(data['nurses']);
        final adms = asList(data['adms']);
        final nobody = adms.where((a) => asMap(a['nurse']).isEmpty).toList();

        Widget patientTile(Map<String, dynamic> p) => ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              onTap: () => showPatientSheet(context, str(p['admissionId']), onChanged: reload),
              title: Text(str(p['name']), style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${locText(asMap(p['location']))} · ${str(p['doctor'])}'),
              trailing: asMap(p['planned']).isNotEmpty ? Pill('Going home: ${slotNames[str(asMap(p['planned'])['slot'])] ?? ''}', bg: Brand.greenSoft, fg: Brand.green) : null,
            );

        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: kPagePad, children: [
            if (nobody.isNotEmpty)
              Panel(
                color: Brand.crimsonSoft,
                borderColor: Brand.crimson,
                title: 'Patients with no nurse (${nobody.length})',
                child: Column(children: [for (final p in nobody) patientTile(p)]),
              ),
            Grid(minWidth: 340, children: [
              for (final n in nurses)
                Panel(
                  title: str(n['name']),
                  trailing: Pill('${intOf(n['load'])} / ${intOf(n['cap'])}', bg: intOf(n['load']) >= intOf(n['cap']) ? Brand.crimsonSoft : Brand.tealSoft, fg: intOf(n['load']) >= intOf(n['cap']) ? Brand.crimson : Brand.teal),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    // which blocks (boards) this nurse looks after
                    if (asList(n['blocks']).isEmpty)
                      const Padding(padding: EdgeInsets.only(bottom: 8), child: Text('No block assigned yet (Director: Hospital Structure → block menu → Assign nurses)', style: TextStyle(color: Brand.crimson, fontSize: 12.5)))
                    else
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Wrap(spacing: 6, runSpacing: 6, children: [for (final b in asList(n['blocks'])) Pill(str(b['name']), bg: Brand.blueSoft, fg: Brand.blue)]),
                      ),
                    if (intOf(n['load']) > intOf(n['cap'], 9))
                      Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('More than ${intOf(n['cap'], 9)} patients. Add another nurse to this block.', style: const TextStyle(color: Brand.crimson, fontSize: 12.5, fontWeight: FontWeight.w700))),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Stack(children: [
                        Container(height: 8, color: Brand.greySoft),
                        FractionallySizedBox(widthFactor: (intOf(n['load']) / (intOf(n['cap'], 9) == 0 ? 9 : intOf(n['cap'], 9))).clamp(0.0, 1.0).toDouble(), child: Container(height: 8, color: intOf(n['load']) >= intOf(n['cap']) ? Brand.crimson : Brand.teal)),
                      ]),
                    ),
                    gap(8),
                    ...() {
                      final mine = adms.where((a) => str(asMap(a['nurse'])['id']) == str(n['id'])).toList();
                      if (mine.isEmpty) return <Widget>[const EmptyBox('No patients')];
                      return <Widget>[for (final p in mine) patientTile(p)];
                    }(),
                  ]),
                ),
            ]),
          ]),
        );
      }),
    );
  }
}
