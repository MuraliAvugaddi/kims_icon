// shell.dart — the main frame after login: sidebar (wide screens) or drawer (phones) + notification bell.
// Which menu items a person sees depends on their role.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../controllers/shell_controller.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'admit_screen.dart';
import 'audit_screen.dart';
import 'bed_map_screen.dart';
import 'board_screen.dart';
import 'discharges_screen.dart';
import 'issues_screen.dart';
import 'meals_screen.dart';
import 'nurse_home.dart';
import 'nurses_screen.dart';
import 'overview_screen.dart';
import 'patients_screen.dart';
import 'rounds_screen.dart';
import 'setup_screen.dart';
import 'staff_screen.dart';
import 'structure_screen.dart';

class NavItem {
  final String label;
  final IconData icon;
  final Widget Function() build;
  const NavItem(this.label, this.icon, this.build);
}

List<NavItem> navFor(String role) {
  final overview = NavItem('Overview', Icons.dashboard_outlined, () => const OverviewScreen());
  final beds = NavItem('Bed Map', Icons.bed_outlined, () => const BedMapScreen());
  final admit = NavItem('Admit Patient', Icons.person_add_alt_1_outlined, () => const AdmitScreen());
  final discharges = NavItem('Discharges Today', Icons.event_available_outlined, () => const DischargesScreen());
  final patients = NavItem('Patients', Icons.people_outline, () => const PatientsScreen());
  final nurses = NavItem('Nurses', Icons.favorite_border, () => const NursesScreen());
  final issues = NavItem('Issues', Icons.report_problem_outlined, () => const IssuesScreen());
  final rounds = NavItem('Room Rounds', Icons.fact_check_outlined, () => const RoundsScreen());
  final board = NavItem('Today Board', Icons.space_dashboard_outlined, () => const BoardScreen());
  final meals = NavItem('Meals', Icons.restaurant_outlined, () => const MealsScreen());
  switch (role) {
    case 'DIRECTOR':
      return [
        overview, board, beds, admit, discharges, patients, nurses, issues, meals,
        NavItem('Staff Accounts', Icons.manage_accounts_outlined, () => const StaffScreen()),
        NavItem('Hospital Structure', Icons.apartment_outlined, () => const StructureScreen()),
        NavItem('Prices and Doctors', Icons.tune, () => const SetupScreen()),
        NavItem('Activity Log', Icons.history, () => const AuditScreen()),
      ];
    case 'SUPERVISOR':
      return [board, overview, beds, discharges, nurses, issues, meals, patients];
    case 'ACCOUNTS':
      return [admit, discharges, NavItem('Bed Availability', Icons.bed_outlined, () => const BedMapScreen()), patients, overview];
    case 'NURSE':
      return [
        NavItem('My Patients', Icons.favorite_border, () => const NurseHome()),
        NavItem("Today's Discharges", Icons.event_available_outlined, () => const DischargesScreen()),
      ];
    default: // CARE
      return [rounds, NavItem('Issues I Reported', Icons.report_problem_outlined, () => const IssuesScreen())];
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  late final List<NavItem> items = navFor(Api.role);
  final ShellController c = Get.put(ShellController()); // menu index + bell

  @override
  void dispose() {
    Get.delete<ShellController>();
    super.dispose();
  }

  Future<void> _openNotifications() async {
    await c.markSeen();
    if (!mounted) return;
    await showBigSheet(
      context,
      (ctx) => SheetFrame(
        title: 'Notifications',
        heightFactor: .75,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: c.loadNotifications(),
          builder: (c, s) {
            if (s.hasError) return const EmptyBox('Could not load notifications');
            if (!s.hasData) return const Loading();
            final list = s.data!;
            if (list.isEmpty) return const EmptyBox('Nothing new');
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: list.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(str(list[i]['title']), style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${str(list[i]['body'])}\n${fmtDT(list[i]['at'])}'),
                isThreeLine: true,
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _changePassword() async {
    final cur = TextEditingController(), a = TextEditingController(), b = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change my password'),
        content: SizedBox(
          width: 360,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            tf(cur, 'Current password', obscure: true),
            gap(10),
            tf(a, 'New password (min 6)', obscure: true),
            gap(10),
            tf(b, 'New password again', obscure: true),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              if (a.text != b.text) {
                toast(ctx, 'The two new passwords are not the same');
                return;
              }
              final ok = await guard(ctx, () => Api.post(Endpoints.myPassword, {'current': cur.text, 'password': a.text}), ok: 'Password changed');
              if (ok && ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Widget _sidebar(bool inDrawer) {
    return Container(
      color: Colors.white,
      child: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: Image.asset('assets/logo.png', height: 46, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Text('KIMS ICON', style: TextStyle(fontWeight: FontWeight.w800, color: Brand.teal, fontSize: 20))),
          ),
          const Divider(height: 1),
          Expanded(
            child: Obx(() {
              final idx = c.index.value;
              return ListView(padding: const EdgeInsets.all(12), children: [
              for (var i = 0; i < items.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Material(
                    color: i == idx ? Brand.tealSoft : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        c.open(i);
                        if (inDrawer) Navigator.pop(context);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(children: [
                          Icon(items[i].icon, size: 21, color: i == idx ? Brand.crimson : Brand.muted),
                          const SizedBox(width: 12),
                          Expanded(child: Text(items[i].label, style: TextStyle(fontWeight: i == idx ? FontWeight.w800 : FontWeight.w600, color: i == idx ? Brand.teal : Brand.muted))),
                        ]),
                      ),
                    ),
                  ),
                ),
            ]);
            }),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 12),
            child: Row(children: [
              CircleAvatar(radius: 17, backgroundColor: Brand.tealSoft, child: Text(Api.name.isEmpty ? '?' : Api.name[0].toUpperCase(), style: const TextStyle(color: Brand.teal, fontWeight: FontWeight.w800))),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(Api.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Brand.ink)),
                  Text(roleName(Api.role).toUpperCase(), style: const TextStyle(fontSize: 10, color: Brand.muted, letterSpacing: .4)),
                ]),
              ),
              IconButton(tooltip: 'Change my password', onPressed: _changePassword, icon: const Icon(Icons.lock_outline, size: 20)),
              IconButton(tooltip: 'Logout', onPressed: () => Get.find<AuthController>().logout(), icon: const Icon(Icons.logout, size: 20)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _bell() => IconButton(
        tooltip: 'Notifications',
        onPressed: _openNotifications,
        icon: Obx(() => Badge(isLabelVisible: c.unread.value > 0, label: Text('${c.unread.value}'), child: const Icon(Icons.notifications_none))),
      );

  @override
  Widget build(BuildContext context) => Obx(() => _scaffold(context, c.index.value));

  Widget _scaffold(BuildContext context, int idx) {
    final wide = isWide(context);
    final page = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1240),
        child: KeyedSubtree(key: ValueKey('page-$idx'), child: items[idx].build()),
      ),
    );
    if (wide) {
      return Scaffold(
        body: Row(children: [
          SizedBox(width: 250, child: _sidebar(false)),
          const VerticalDivider(width: 1),
          Expanded(
            child: Column(children: [
              Container(
                height: 64,
                color: Brand.bg,
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Row(children: [
                  Expanded(child: Text(items[idx].label, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Brand.ink))),
                  _bell(),
                ]),
              ),
              Expanded(child: page),
            ]),
          ),
        ]),
      );
    }
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Text(items[idx].label, style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.ink, fontSize: 19)),
        actions: [_bell()],
      ),
      drawer: Drawer(child: _sidebar(true)),
      body: page,
    );
  }
}
