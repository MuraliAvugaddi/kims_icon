// overview_screen.dart — the Director / Supervisor / Accounts dashboard: live numbers for the whole hospital.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/feature_controllers.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'patient_sheet.dart';
import 'patients_today_screen.dart';

class OverviewScreen extends StatelessWidget {
  const OverviewScreen({super.key});

  Widget _legend(String t, Color c) => Padding(
        padding: const EdgeInsets.only(right: 12, bottom: 4),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 9, height: 9, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(t, style: const TextStyle(fontSize: 12, color: Brand.muted)),
        ]),
      );

  Widget _bar(double frac, Color c) => ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Stack(children: [
          Container(height: 10, color: Brand.greySoft),
          FractionallySizedBox(widthFactor: frac.clamp(0.0, 1.0).toDouble(), child: Container(height: 10, color: c)),
        ]),
      );


  // Big welcome banner in the logo colours: greeting, date, and the 3 numbers people look at first.
  Widget _hero(BuildContext context, Map o, Map t, int soon) {
    final h = DateTime.now().hour;
    final hello = h < 12 ? 'Good morning' : (h < 17 ? 'Good afternoon' : 'Good evening');
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final n = DateTime.now();
    Widget big(String v, String l, {VoidCallback? onTap}) => InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: Colors.white.withOpacity(.14), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white24)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(v, style: const TextStyle(fontSize: 30, height: 1.1, fontWeight: FontWeight.w800, color: Colors.white)),
              Text(onTap != null ? '$l  →' : l, style: const TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w600)),
            ]),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Brand.tealDark, Brand.teal]),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: Brand.teal.withOpacity(.25), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: Wrap(spacing: 20, runSpacing: 16, alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text('$hello, ${Api.name.split(' ').first}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white)),
          const SizedBox(height: 4),
          Text('${days[n.weekday - 1]}, ${n.day} ${months[n.month - 1]} ${n.year}  ·  KIMS Icon Hospital', style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Container(width: 54, height: 4, decoration: BoxDecoration(color: Brand.crimson, borderRadius: BorderRadius.circular(4))),
        ]),
        Wrap(spacing: 10, runSpacing: 10, children: [
          big('${intOf(t['OCCUPIED'])}', 'Patients', onTap: () => openPatientsToday(context)),
          big('${intOf(t['AVAILABLE'])}', 'Free beds'),
          big('${intOf(o['plannedToday'])}', 'Going home'),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GetX<OverviewController>(
      init: OverviewController(),
      builder: (c) => c.view((data, reload) {
        final o = data[0], d = data[1];
        final t = asMap(o['total']);
        final planned = asList(d['planned']);
        final willFree = asMap(d['willFree']);
        final soon = willFree.values.fold<int>(0, (s, v) => s + intOf(v));
        final notReady = intOf(t['NEEDS_CLEANING']) + intOf(t['CLEANING']) + intOf(t['MAINTENANCE']);
        final week = asList(o['week']);
        var maxDay = 1;
        for (final w in week) {
          maxDay = [maxDay, intOf(w['admitted']), intOf(w['discharged'])].reduce((a, b) => a > b ? a : b);
        }

        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: kPagePad, children: [
            _hero(context, o, t, soon),
            gap(16),
            Grid(minWidth: 220, children: [
              StatTile('${intOf(t['OCCUPIED'])}', 'Patients in hospital', sub: '${intOf(o['occupancyPct'])}% beds used', color: Brand.crimson, icon: Icons.groups_2_outlined, onTap: () => openPatientsToday(context)),
              StatTile('${intOf(t['AVAILABLE'])}', 'Free beds now', sub: soon > 0 ? "+$soon after today's discharges" : null, color: Brand.green, icon: Icons.bed_outlined),
              StatTile('${intOf(o['admittedToday'])} / ${intOf(o['dischargedToday'])}', 'Admitted / discharged today', color: Brand.teal, icon: Icons.swap_horiz),
              StatTile('${intOf(o['plannedToday'])}', 'Going home today', sub: 'planned in doctor rounds', color: Brand.blue, icon: Icons.home_outlined),
              StatTile('$notReady', 'Beds not ready', sub: 'cleaning or repair', color: Brand.amber, icon: Icons.cleaning_services_outlined),
              StatTile('${intOf(o['openTickets'])}', 'Open issues', sub: 'from room rounds', color: Brand.crimson, icon: Icons.report_problem_outlined),
              StatTile(o['satisfaction'] == null ? '–' : '${o['satisfaction']} ★', 'Patient rating', sub: '${intOf(o['ratingCount'])} ratings this week', color: Brand.amber, icon: Icons.star_outline),
              if (o['revenueToday'] != null) StatTile(inr(intOf(o['revenueToday'])), 'Bed revenue today', sub: 'estimate from room rates', color: Brand.green, icon: Icons.currency_rupee),
              if (o['avgStayDays'] != null) StatTile('${o['avgStayDays']} d', 'Average stay', sub: 'last 30 days', color: Brand.teal, icon: Icons.timelapse),
            ]),
            gap(16),
            Grid(minWidth: 440, children: [
              Panel(
                title: 'Beds by floor',
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Wrap(children: [
                    _legend('Free', Brand.green),
                    _legend('Occupied', Brand.crimson),
                    _legend('Needs cleaning', Brand.amber),
                    _legend('Cleaning', Brand.blue),
                    _legend('Maintenance', Brand.grey),
                  ]),
                  gap(6),
                  for (final f in asList(o['byFloor']))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(children: [
                        SizedBox(width: 70, child: Text(str(f['name']), style: const TextStyle(fontWeight: FontWeight.w700))),
                        Expanded(
                          child: StackedBar([
                            MapEntry(intOf(f['OCCUPIED']), Brand.crimson),
                            MapEntry(intOf(f['MAINTENANCE']), Brand.grey),
                            MapEntry(intOf(f['NEEDS_CLEANING']), Brand.amber),
                            MapEntry(intOf(f['CLEANING']), Brand.blue),
                            MapEntry(intOf(f['AVAILABLE']), Brand.green),
                          ]),
                        ),
                        SizedBox(width: 74, child: Text('${intOf(f['OCCUPIED'])}/${intOf(f['total'])} used', textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, color: Brand.muted))),
                      ]),
                    ),
                ]),
              ),
              Panel(
                title: 'Free beds by room type',
                child: Column(children: [
                  for (final k in typeOrder)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(children: [
                        SizedBox(width: 100, child: Text(typeName(k), style: const TextStyle(fontWeight: FontWeight.w700))),
                        Expanded(child: _bar(intOf(asMap(asMap(o['byType'])[k])['total']) == 0 ? 0 : intOf(asMap(asMap(o['byType'])[k])['free']) / intOf(asMap(asMap(o['byType'])[k])['total']), Brand.green)),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 104,
                          child: Text(
                            '${intOf(asMap(asMap(o['byType'])[k])['free'])} free of ${intOf(asMap(asMap(o['byType'])[k])['total'])}${intOf(willFree[k]) > 0 ? '  +${intOf(willFree[k])}' : ''}',
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontSize: 12, color: Brand.muted),
                          ),
                        ),
                      ]),
                    ),
                  const Text('+n = beds that will be free after today\'s planned discharges', style: TextStyle(fontSize: 12, color: Brand.muted)),
                ]),
              ),
              Panel(
                title: 'Going home today',
                trailing: Text('${planned.length} patients', style: const TextStyle(color: Brand.muted, fontSize: 13)),
                child: planned.isEmpty
                    ? const EmptyBox('No planned discharges yet')
                    : Column(children: [
                        for (final p in planned)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            onTap: () => showPatientSheet(context, str(p['admissionId']), onChanged: reload),
                            title: Text(str(p['name']), style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text('${locText(asMap(p['location']))} · ${str(p['doctor'])}'),
                            trailing: Pill(slotNames[str(asMap(p['planned'])['slot'])] ?? '', bg: Brand.greenSoft, fg: Brand.green),
                          ),
                      ]),
              ),
              Panel(
                title: 'Nurse workload',
                trailing: const Text('max 9 each', style: TextStyle(color: Brand.muted, fontSize: 13)),
                child: Column(children: [
                  for (final n in asList(o['nurses']))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(children: [
                        SizedBox(width: 90, child: Text(str(n['name']), overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
                        Expanded(child: _bar(intOf(n['load']) / (intOf(n['cap'], 9) == 0 ? 9 : intOf(n['cap'], 9)), intOf(n['load']) >= intOf(n['cap'], 9) ? Brand.crimson : Brand.teal)),
                        SizedBox(width: 50, child: Text('${intOf(n['load'])} / ${intOf(n['cap'])}', textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, color: Brand.muted))),
                      ]),
                    ),
                ]),
              ),
              Panel(
                title: 'Last 7 days',
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [_legend('Admitted', Brand.teal), _legend('Discharged', Brand.crimson)]),
                child: SizedBox(
                  height: 130,
                  child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    for (final w in week)
                      Expanded(
                        child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                          Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Container(width: 10, height: intOf(w['admitted']) == 0 ? 2 : 80.0 * intOf(w['admitted']) / maxDay, decoration: BoxDecoration(color: Brand.teal, borderRadius: BorderRadius.circular(3))),
                            const SizedBox(width: 3),
                            Container(width: 10, height: intOf(w['discharged']) == 0 ? 2 : 80.0 * intOf(w['discharged']) / maxDay, decoration: BoxDecoration(color: Brand.crimson, borderRadius: BorderRadius.circular(3))),
                          ]),
                          const SizedBox(height: 4),
                          Text(weekdayShort(str(w['date'])), style: const TextStyle(fontSize: 11, color: Brand.muted)),
                        ]),
                      ),
                  ]),
                ),
              ),
            ]),
          ]),
        );
      }),
    );
  }
}
