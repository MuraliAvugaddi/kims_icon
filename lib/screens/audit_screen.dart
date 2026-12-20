// audit_screen.dart — Activity log: who did what and when (Health Director only).
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/feature_controllers.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';

class AuditScreen extends StatelessWidget {
  const AuditScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GetX<AuditController>(
      init: AuditController(),
      builder: (c) => c.view((list, reload) {
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: kPagePad, children: [
            Panel(
              title: 'Latest activity',
              child: list.isEmpty
                  ? const EmptyBox('Nothing yet')
                  : Column(children: [
                      for (final a in list)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Row(children: [
                            Pill(str(a['action']).replaceAll('_', ' ')),
                            const SizedBox(width: 8),
                            Flexible(child: Text(str(a['user']), style: const TextStyle(fontWeight: FontWeight.w700))),
                          ]),
                          subtitle: Text(str(a['detail'])),
                          trailing: Text(fmtDT(a['at']), style: const TextStyle(fontSize: 12, color: Brand.muted)),
                        ),
                    ]),
            ),
          ]),
        );
      }),
    );
  }
}
