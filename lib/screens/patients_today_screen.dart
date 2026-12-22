// patients_today_screen.dart — opens when you tap the "Patients in hospital" number.
// Shows EVERY patient now in hospital, grouped by floor, with room/bed, block, doctor and nurse.
// Search box on top, Excel download button, tap a patient to open the full file. Refreshes itself every 45 seconds.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../controllers/feature_controllers.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'patient_sheet.dart';

/// Open the list as a full page (used by the Overview tile and the Meals screen).
void openPatientsToday(BuildContext context) {
  Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const PatientsTodayPage()));
}

class PatientsTodayPage extends StatelessWidget {
  const PatientsTodayPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Brand.bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('Patients in hospital',
            style: TextStyle(fontWeight: FontWeight.w800, color: Brand.ink)),
      ),
      body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: const PatientsTodayBody())),
    );
  }
}

class PatientsTodayBody extends StatefulWidget {
  const PatientsTodayBody({super.key});
  @override
  State<PatientsTodayBody> createState() => _PatientsTodayBodyState();
}

class _PatientsTodayBodyState extends State<PatientsTodayBody> {
  String q = '';

  Future<void> _excel(PatientsTodayController c) async {
    await guard(context, () async {
      final url = await c.downloadUrl();
      final ok = await launchUrl(Uri.parse(url),
          mode: LaunchMode.externalApplication, webOnlyWindowName: '_self');
      if (!ok)
        throw ApiException('Could not open the download. Please try again.');
    });
  }

  bool _match(Map p) {
    if (q.isEmpty) return true;
    final s = q.toLowerCase();
    return [
      p['patient'],
      p['uhid'],
      p['bed'],
      p['doctor'],
      p['nurse'],
      p['block'],
      p['floor']
    ].any((v) => str(v).toLowerCase().contains(s));
  }

  @override
  Widget build(BuildContext context) {
    return GetX<PatientsTodayController>(
      init: PatientsTodayController(),
      builder: (c) => c.view((data, reload) {
        final floors = asList(data['floors']);
        final total = intOf(data['total']);
        final canExcel = Api.role != 'NURSE';
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: kPagePad, children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Brand.tealDark, Brand.teal]),
                  borderRadius: BorderRadius.circular(20)),
              child: Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Text('$total',
                          style: const TextStyle(
                              fontSize: 44,
                              height: 1,
                              fontWeight: FontWeight.w800,
                              color: Colors.white)),
                      const SizedBox(width: 12),
                      const Text('patients\nin hospital now',
                          style: TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w600,
                              height: 1.25)),
                    ]),
                    Wrap(spacing: 8, runSpacing: 6, children: [
                      for (final f in floors)
                        Pill('${str(f['floor'])}: ${intOf(f['count'])}',
                            bg: Colors.white24, fg: Colors.white),
                    ]),
                    if (canExcel)
                      btn('Download Excel', () => _excel(c),
                          icon: Icons.download_outlined, color: Brand.crimson),
                  ]),
            ),
            gap(14),
            TextField(
              onChanged: (v) => setState(() => q = v.trim()),
              decoration: dec('Search name, UHID, room, doctor, nurse',
                  icon: Icons.search),
            ),
            gap(14),
            if (total == 0) const EmptyBox('No patients in hospital right now'),
            for (final f in floors) ...[
              Builder(builder: (_) {
                final rows = asList(f['patients'])
                    .where((p) => _match(asMap(p)))
                    .toList();
                if (rows.isEmpty) return const SizedBox.shrink();
                return Panel(
                  title: str(f['floor']),
                  trailing: Text('${rows.length} patients',
                      style: const TextStyle(color: Brand.muted, fontSize: 13)),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                  child: Column(children: [
                    for (final p in rows) _row(context, asMap(p), reload),
                  ]),
                );
              }),
            ],
            const Text(
                'Room / Bed: 202A = bed A of room 202, 215 = single room, F-3 = bed 3 of the ward.',
                style: TextStyle(color: Brand.muted, fontSize: 12)),
          ]),
        );
      }),
    );
  }

  Widget _row(BuildContext context, Map p, Future<void> Function() reload) {
    final home = str(p['goingHome']);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () =>
          showPatientSheet(context, str(p['admissionId']), onChanged: reload),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(children: [
          Container(
            width: 62,
            padding: const EdgeInsets.symmetric(vertical: 9),
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: Brand.tealSoft, borderRadius: BorderRadius.circular(12)),
            child: Text(str(p['bed']),
                style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Brand.teal,
                    fontSize: 15)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(str(p['patient']),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: Brand.ink)),
              const SizedBox(height: 2),
              Text(
                  '${str(p['block'])} · ${str(p['roomType'])} · Dr ${str(p['doctor']).replaceFirst(RegExp(r'^Dr\.? ?'), '')}',
                  style: const TextStyle(fontSize: 12.5, color: Brand.muted)),
              Text(
                  'UHID ${str(p['uhid'])} · Nurse: ${str(p['nurse']).isEmpty ? 'not assigned' : str(p['nurse'])}',
                  style: const TextStyle(fontSize: 12.5, color: Brand.muted)),
            ]),
          ),
          if (home.isNotEmpty)
            Pill('Going home', bg: Brand.greenSoft, fg: Brand.green),
          const Icon(Icons.chevron_right, color: Brand.muted),
        ]),
      ),
    );
  }
}
