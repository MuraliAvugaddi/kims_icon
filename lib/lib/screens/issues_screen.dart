// issues_screen.dart — problems found in room rounds (dirty washroom, fan not working, meal not given…).
// Supervisor moves them Open -> In progress -> Resolved. Patient Care sees the ones she reported.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/feature_controllers.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';

const _filters = {'recent': 'Active', 'OPEN': 'Open', 'IN_PROGRESS': 'In progress', 'RESOLVED': 'Resolved', 'ALL': 'All'};

// What kind of problem is it? The round check key (fanWorking…) tells us best; old/manual tickets fall back to the title text.
class _Kind {
  final IconData icon;
  final Color color, soft;
  final String name;
  const _Kind(this.icon, this.color, this.soft, this.name);
}

_Kind _kindOf(Map<String, dynamic> t) {
  final k = '${str(t['key'])} ${str(t['title'])}'.toLowerCase();
  if (k.contains('fan')) return const _Kind(Icons.mode_fan_off_outlined, Color(0xFF2F9BDB), Brand.blueSoft, 'Fan');
  if (k.contains('light')) return const _Kind(Icons.lightbulb_outline, Color(0xFFB7791F), Brand.amberSoft, 'Light');
  if (k.contains('ac ') || k.contains('acworking') || k.contains('ac not')) return const _Kind(Icons.ac_unit, Color(0xFF0C6C90), Brand.tealSoft, 'AC');
  if (k.contains('water')) return const _Kind(Icons.water_drop_outlined, Color(0xFF2F9BDB), Brand.blueSoft, 'Water');
  if (k.contains('washroom')) return const _Kind(Icons.wc_outlined, Color(0xFF7B5EA7), Color(0xFFEFE8F8), 'Washroom');
  if (k.contains('pest')) return const _Kind(Icons.bug_report_outlined, Brand.crimson, Brand.crimsonSoft, 'Pest control');
  if (k.contains('clean')) return const _Kind(Icons.cleaning_services_outlined, Brand.green, Brand.greenSoft, 'Cleaning');
  if (str(t['category']) == 'MEAL') return const _Kind(Icons.restaurant_outlined, Color(0xFFD9822B), Color(0xFFFCEBD9), 'Meal');
  if (str(t['category']) == 'MAINTENANCE') return const _Kind(Icons.build_outlined, Brand.grey, Brand.greySoft, 'Repair');
  return const _Kind(Icons.info_outline, Brand.grey, Brand.greySoft, 'Other');
}

String _problemText(Map<String, dynamic> t) {
  // "Room 201: Fan not working" -> "Fan not working"
  final title = str(t['title']);
  final i = title.indexOf(': ');
  return i > 0 && str(t['roomLabel']).isNotEmpty && title.startsWith(str(t['roomLabel'])) ? title.substring(i + 2) : title;
}

class IssuesScreen extends StatefulWidget {
  const IssuesScreen({super.key});
  @override
  State<IssuesScreen> createState() => _IssuesScreenState();
}

class _IssuesScreenState extends State<IssuesScreen> {
  @override
  Widget build(BuildContext context) {
    final boss = ['SUPERVISOR', 'DIRECTOR'].contains(Api.role);
    return GetX<IssuesController>(
      init: IssuesController(),
      builder: (c) => c.view((list, reload) {
        final filter = c.filter.value;
        Future<void> setStatus(Map<String, dynamic> t, String status) async {
          String resolution = '';
          if (status == 'RESOLVED') {
            final r = await showDialog<String>(context: context, builder: (_) => const _ResolveDialog());
            if (r == null) return;
            resolution = r;
          }
          if (!context.mounted) return;
          await guard(context, () => c.setStatus(str(t['_id']), status, resolution)); // the controller saves and reloads
        }

        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: kPagePad, children: [
            Row(children: [
              Expanded(child: ChoiceRow<String>(options: _filters, value: filter, onChanged: (v) => c.setFilter(v))),
              btn('Report a problem', () async {
                final done = await showDialog<bool>(context: context, builder: (_) => const _ReportDialog());
                if (done == true) await reload();
              }, icon: Icons.add, small: true),
            ]),
            gap(12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _Count('Needs action', list.where((e) => str(e['status']) == 'OPEN').length, Brand.crimson, Brand.crimsonSoft),
              _Count('Being fixed', list.where((e) => str(e['status']) == 'IN_PROGRESS').length, Brand.amber, Brand.amberSoft),
              _Count('Fixed', list.where((e) => str(e['status']) == 'RESOLVED').length, Brand.green, Brand.greenSoft),
            ]),
            gap(14),
            if (list.isEmpty) const Panel(child: EmptyBox('No issues here. All good!')),
            Grid(minWidth: 340, children: [
              for (final t in list) _IssueCard(t: t, boss: boss, onStatus: (st) => setStatus(t, st)),
            ]),
          ]),
        );
      }),
    );
  }
}

class _IssueCard extends StatelessWidget {
  final Map<String, dynamic> t;
  final bool boss;
  final void Function(String status) onStatus;
  const _IssueCard({required this.t, required this.boss, required this.onStatus});

  @override
  Widget build(BuildContext context) {
    final k = _kindOf(t);
    final status = str(t['status']);
    final room = str(t['roomLabel']);
    final (Color sc, Color sbg, String stext) = switch (status) {
      'RESOLVED' => (Brand.green, Brand.greenSoft, 'Fixed'),
      'IN_PROGRESS' => (Brand.amber, Brand.amberSoft, 'Being fixed'),
      _ => (Brand.crimson, Brand.crimsonSoft, 'Needs action'),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Brand.line), boxShadow: const [BoxShadow(color: Color(0x0F0C4A66), blurRadius: 12, offset: Offset(0, 4))]),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(width: 6, color: sc), // coloured edge = status at a glance
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(color: k.soft, borderRadius: BorderRadius.circular(14)),
                    child: Icon(k.icon, color: k.color, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (room.isNotEmpty) Text(room, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Brand.ink, height: 1.1)),
                      const SizedBox(height: 2),
                      Text(_problemText(t), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: k.color)),
                    ]),
                  ),
                  Pill(stext, bg: sbg, fg: sc),
                ]),
                if (str(t['text']).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(str(t['text']), style: const TextStyle(color: Brand.ink, height: 1.3))),
                const SizedBox(height: 8),
                Row(children: [
                  const Icon(Icons.person_outline, size: 14, color: Brand.muted),
                  const SizedBox(width: 4),
                  Flexible(child: Text('Reported by ${str(t['raisedBy'])} · ${ago(t['createdAt'])}', style: const TextStyle(fontSize: 12, color: Brand.muted))),
                ]),
                if (str(t['resolution']).isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 10),
                    padding: const EdgeInsets.all(10),
                    width: double.infinity,
                    decoration: BoxDecoration(color: Brand.greenSoft, borderRadius: BorderRadius.circular(10)),
                    child: Text('Fixed: ${str(t['resolution'])} (${str(t['resolvedBy'])})', style: const TextStyle(color: Brand.green, fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                if (boss) ...[
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    if (status == 'OPEN') btn('Start work', () => onStatus('IN_PROGRESS'), icon: Icons.play_arrow_rounded, small: true, color: Brand.amber),
                    if (status != 'RESOLVED') btn('Mark fixed', () => onStatus('RESOLVED'), icon: Icons.check_rounded, small: true, color: Brand.green),
                    if (status != 'OPEN') btn('Reopen', () => onStatus('OPEN'), small: true, ghost: true, color: Brand.crimson),
                  ]),
                ],
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _ResolveDialog extends StatefulWidget {
  const _ResolveDialog();
  @override
  State<_ResolveDialog> createState() => _ResolveDialogState();
}

class _ResolveDialogState extends State<_ResolveDialog> {
  final _c = TextEditingController();
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Mark as resolved'),
      content: SizedBox(width: 400, child: tf(_c, 'What was done? (optional)')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, _c.text.trim()), style: FilledButton.styleFrom(backgroundColor: Brand.green), child: const Text('Resolved')),
      ],
    );
  }
}

// anyone can report a problem by hand
class _ReportDialog extends StatefulWidget {
  const _ReportDialog();
  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  final _title = TextEditingController(), _text = TextEditingController();
  String _cat = 'MAINTENANCE', _roomId = '', _err = '';
  List<Map<String, dynamic>> _rooms = [];

  @override
  void initState() {
    super.initState();
    Api.getList(Endpoints.careRooms).then((r) {
      if (mounted) setState(() => _rooms = r);
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Report a problem'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Room (optional)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            gap(6),
            ChoiceRow<String>(options: {'': 'No room', for (final r in _rooms) str(r['roomId']): str(r['label'])}, value: _roomId, onChanged: (v) => setState(() => _roomId = v)),
            gap(12),
            ChoiceRow<String>(options: const {'HOUSEKEEPING': 'Cleaning', 'MAINTENANCE': 'Repair', 'MEAL': 'Meal', 'OTHER': 'Other'}, value: _cat, onChanged: (v) => setState(() => _cat = v)),
            gap(12),
            tf(_title, 'What is the problem? *'),
            gap(10),
            tf(_text, 'More details (optional)', lines: 2),
            ErrLine(_err),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            final e = await tryRun(() => Api.post(Endpoints.tickets, {if (_roomId.isNotEmpty) 'roomId': _roomId, 'category': _cat, 'title': _title.text.trim(), 'text': _text.text.trim()}));
            if (!mounted) return;
            if (e == null) {
              Navigator.pop(context, true);
            } else {
              setState(() => _err = e);
            }
          },
          child: const Text('Send'),
        ),
      ],
    );
  }
}

class _Count extends StatelessWidget {
  final String label;
  final int n;
  final Color fg, bg;
  const _Count(this.label, this.n, this.fg, this.bg);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('$n', style: TextStyle(color: fg, fontWeight: FontWeight.w900, fontSize: 18)),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 13)),
        ]),
      );
}
