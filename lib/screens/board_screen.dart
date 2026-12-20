// board_screen.dart — the SUPERVISOR's "Today Board". One screen answers:
//   • How many patients today (= plates for every meal)?  • Who goes home today?
//   • Which rooms are clean, which are waiting for cleaning?  • Which rooms did Patient Care not visit yet?
//   • What is broken (fan, light, washroom, pest control…) and which room?
//   • How many ate yesterday (breakfast / lunch / dinner)?
// It refreshes by itself every 30 seconds. Print the meal list from the "Meals" screen.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/feature_controllers.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';

const _filters = {
  'all': 'All rooms',
  'clean': 'Needs cleaning',
  'going': 'Going home today',
  'issue': 'Has a problem',
  'unchecked': 'Not visited today',
};

const _catIcon = {
  'HOUSEKEEPING': Icons.cleaning_services_outlined,
  'MAINTENANCE': Icons.build_outlined,
  'MEAL': Icons.restaurant_outlined,
  'OTHER': Icons.report_problem_outlined,
};

class BoardScreen extends StatefulWidget {
  const BoardScreen({super.key});
  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  String _filter = 'all';

  bool _show(Map<String, dynamic> r) {
    switch (_filter) {
      case 'clean':
        return intOf(r['pendingClean']) > 0 || asList(r['issues']).any((i) => str(i['category']) == 'HOUSEKEEPING');
      case 'going':
        return asList(r['going']).isNotEmpty;
      case 'issue':
        return asList(r['issues']).isNotEmpty;
      case 'unchecked':
        return intOf(r['patients']) > 0 && r['checkedToday'] != true;
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GetX<BoardController>(
      init: BoardController(),
      builder: (c) => c.view((data, reload) {
        final b = asMap(data['b']);
        final hist = asList(data['h']);
        final yesterday = hist.length > 1 ? asMap(asMap(hist[1])['meals']) : <String, dynamic>{};
        final rooms = asList(b['rooms']);
        final shown = rooms.where(_show).toList();

        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: kPagePad, children: [
            Grid(minWidth: 160, children: [
              StatTile('${intOf(b['patientsToday'])}', 'Patients today', sub: 'plates for each meal', color: Brand.green),
              StatTile('${intOf(b['goingHomeToday'])}', 'Going home today', color: Brand.blue),
              StatTile('${intOf(b['roomsToClean'])}', 'Rooms to clean', color: Brand.amber),
              StatTile('${intOf(b['roomsNotChecked'])}', 'Not visited today', sub: 'by Patient Care', color: Brand.grey),
              StatTile('${intOf(b['openIssues'])}', 'Open problems', sub: '${intOf(b['broken'])} repair', color: Brand.crimson),
            ]),
            gap(16),
            Panel(
              title: 'Yesterday — how many ate',
              trailing: const Text('from Patient Care rounds', style: TextStyle(color: Brand.muted, fontSize: 12)),
              child: Row(children: [
                for (final m in const ['breakfast', 'lunch', 'dinner'])
                  Expanded(
                    child: Column(children: [
                      Text(m[0].toUpperCase() + m.substring(1), style: const TextStyle(color: Brand.muted, fontWeight: FontWeight.w700, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text('${intOf(asMap(yesterday[m])['served'])}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Brand.green)),
                      Text(asMap(yesterday[m])['plates'] == null ? 'ate' : 'ate · ${intOf(asMap(yesterday[m])['plates'])} plates made', style: const TextStyle(fontSize: 11, color: Brand.muted)),
                      if (intOf(asMap(yesterday[m])['notServed']) > 0) Text('${intOf(asMap(yesterday[m])['notServed'])} not served', style: const TextStyle(fontSize: 11, color: Brand.crimson, fontWeight: FontWeight.w700)),
                    ]),
                  ),
              ]),
            ),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final e in _filters.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: _filter == e.key,
                  showCheckmark: false,
                  selectedColor: Brand.tealSoft,
                  onSelected: (_) => setState(() => _filter = e.key),
                ),
            ]),
            gap(12),
            if (shown.isEmpty) Panel(child: EmptyBox(_filter == 'all' ? 'No rooms yet' : 'Nothing here — all good')),
            Grid(minWidth: 320, children: [for (final r in shown) _RoomCard(room: r, onChanged: reload)]),
          ]),
        );
      }),
    );
  }
}

class _RoomCard extends StatelessWidget {
  final Map<String, dynamic> room;
  final Future<void> Function() onChanged;
  const _RoomCard({required this.room, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final issues = asList(room['issues']);
    final going = asList(room['going']);
    final people = asList(room['people']);
    final pending = intOf(room['pendingClean']);
    final hasPatients = intOf(room['patients']) > 0;
    final bad = issues.isNotEmpty || pending > 0;
    return Panel(
      borderColor: bad ? Brand.amber : Brand.line,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('Room ${str(room['roomNo'])}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Brand.ink)),
          const SizedBox(width: 8),
          Flexible(child: Text('${str(room['floor'])} · ${str(room['ward'])}', overflow: TextOverflow.ellipsis, style: const TextStyle(color: Brand.muted, fontSize: 12))),
          const Spacer(),
          Text('${intOf(room['patients'])}/${intOf(room['beds'])}', style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.muted)),
        ]),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          pending > 0 ? Pill('Cleaning pending ($pending)', bg: Brand.amberSoft, fg: Brand.amber) : Pill('Clean', bg: Brand.greenSoft, fg: Brand.green),
          if (going.isNotEmpty) Pill('Going home today (${going.length})', bg: Brand.blueSoft, fg: Brand.blue),
          if (hasPatients) room['checkedToday'] == true ? const Pill('Visited today', bg: Brand.greenSoft, fg: Brand.green) : const Pill('Not visited yet', bg: Brand.greySoft, fg: Brand.grey),
          if (intOf(room['repair']) > 0) const Pill('Under repair', bg: Brand.crimsonSoft, fg: Brand.crimson),
        ]),
        if (people.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(people.map((p) => '${str(p['name'])} (${str(p['bedNo'])})').join(', '), style: const TextStyle(color: Brand.muted, fontSize: 13)),
        ],
        if (going.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('Leaving: ${going.map((p) => '${str(p['name'])}${str(p['slot']).isEmpty ? '' : ' · ${slotNames[str(p['slot'])] ?? ''}'}').join(', ')}', style: const TextStyle(color: Brand.blue, fontSize: 12, fontWeight: FontWeight.w700)),
        ],
        for (final i in issues) ...[
          const Divider(height: 18),
          Row(children: [
            Icon(_catIcon[str(i['category'])] ?? Icons.report_problem_outlined, size: 18, color: Brand.crimson),
            const SizedBox(width: 8),
            Expanded(child: Text(str(i['title']), style: const TextStyle(fontWeight: FontWeight.w700, color: Brand.ink))),
            Pill(str(i['status']) == 'IN_PROGRESS' ? 'Being fixed' : 'New', bg: str(i['status']) == 'IN_PROGRESS' ? Brand.blueSoft : Brand.crimsonSoft, fg: str(i['status']) == 'IN_PROGRESS' ? Brand.blue : Brand.crimson),
          ]),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 6, children: [
            if (str(i['status']) != 'IN_PROGRESS')
              btn('Send someone', () async {
                if (await guard(context, () => Api.patch(Endpoints.ticket(str(i['id'])), {'status': 'IN_PROGRESS'}), ok: 'Marked: being fixed')) await onChanged();
              }, icon: Icons.directions_walk, small: true, ghost: true),
            btn('Done', () async {
              if (await guard(context, () => Api.patch(Endpoints.ticket(str(i['id'])), {'status': 'RESOLVED', 'resolution': 'Fixed'}), ok: 'Problem closed')) await onChanged();
            }, icon: Icons.check, small: true, color: Brand.green),
          ]),
        ],
      ]),
    );
  }
}
