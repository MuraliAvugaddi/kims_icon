// staff_screen.dart — Health Director creates the login accounts (accounts, supervisor, nurses, patient care).
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/feature_controllers.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';

class StaffScreen extends StatelessWidget {
  const StaffScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GetX<StaffController>(
      init: StaffController(),
      builder: (c) => c.view((users, reload) {
        final me = str(Api.user['id']);
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: kPagePad, children: [
            Align(
              alignment: Alignment.centerLeft,
              child: btn('Create new account', () async {
                final ok = await showDialog<bool>(context: context, builder: (_) => const _AddUserDialog());
                if (ok == true) {
                  if (context.mounted) toast(context, 'Account created');
                  await reload();
                }
              }, icon: Icons.person_add_alt_1_outlined),
            ),
            gap(14),
            for (final role in roleNames.keys)
              if (users.any((u) => str(u['role']) == role))
                Panel(
                  title: roleName(role),
                  trailing: Text('${users.where((u) => str(u['role']) == role).length}', style: const TextStyle(color: Brand.muted)),
                  child: Column(children: [
                    for (final u in users.where((u) => str(u['role']) == role))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(str(u['name']), style: TextStyle(fontWeight: FontWeight.w700, color: u['active'] == false ? Brand.grey : Brand.ink)),
                        subtitle: Text('${str(u['username'])}${str(u['phone']).isEmpty ? '' : ' · ${str(u['phone'])}'}'),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            tooltip: 'Reset password',
                            icon: const Icon(Icons.lock_outline, size: 20),
                            onPressed: () async {
                              final ok = await showDialog<bool>(context: context, builder: (_) => _ResetDialog(userId: str(u['_id']), name: str(u['name'])));
                              if (ok == true && context.mounted) toast(context, 'Password changed');
                            },
                          ),
                          Switch(
                            value: u['active'] != false,
                            onChanged: str(u['_id']) == me
                                ? null
                                : (v) async {
                                    if (await guard(context, () => Api.patch(Endpoints.user(str(u['_id'])), {'active': v}), ok: v ? 'Account enabled' : 'Account disabled')) await reload();
                                  },
                          ),
                        ]),
                      ),
                  ]),
                ),
          ]),
        );
      }),
    );
  }
}

class _AddUserDialog extends StatefulWidget {
  const _AddUserDialog();
  @override
  State<_AddUserDialog> createState() => _AddUserDialogState();
}

class _AddUserDialogState extends State<_AddUserDialog> {
  final _name = TextEditingController(), _user = TextEditingController(), _pass = TextEditingController(), _phone = TextEditingController();
  String _role = 'NURSE', _err = '';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create account'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Role', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            gap(6),
            ChoiceRow<String>(options: {for (final e in roleNames.entries) e.key: e.value}, value: _role, onChanged: (v) => setState(() => _role = v)),
            gap(12),
            tf(_name, 'Full name *', caps: TextCapitalization.words),
            gap(10),
            tf(_user, 'Username * (for login)'),
            gap(10),
            tf(_pass, 'Password * (min 6 letters)'),
            gap(10),
            tf(_phone, 'Phone', type: TextInputType.phone),
            ErrLine(_err),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            final e = await tryRun(() => Api.post(Endpoints.users, {'name': _name.text.trim(), 'username': _user.text.trim(), 'password': _pass.text, 'role': _role, 'phone': _phone.text.trim()}));
            if (!mounted) return;
            if (e == null) {
              Navigator.pop(context, true);
            } else {
              setState(() => _err = e);
            }
          },
          child: const Text('Create'),
        ),
      ],
    );
  }
}

class _ResetDialog extends StatefulWidget {
  final String userId, name;
  const _ResetDialog({required this.userId, required this.name});
  @override
  State<_ResetDialog> createState() => _ResetDialogState();
}

class _ResetDialogState extends State<_ResetDialog> {
  final _pass = TextEditingController();
  String _err = '';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('New password for ${widget.name}'),
      content: SizedBox(width: 400, child: Column(mainAxisSize: MainAxisSize.min, children: [tf(_pass, 'New password (min 6 letters)'), ErrLine(_err)])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            final e = await tryRun(() => Api.patch(Endpoints.user(widget.userId), {'password': _pass.text}));
            if (!mounted) return;
            if (e == null) {
              Navigator.pop(context, true);
            } else {
              setState(() => _err = e);
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
