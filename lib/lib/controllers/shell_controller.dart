// shell_controller.dart — the main screen: which menu item is open + the notification bell.
import 'dart:async';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/util.dart';

class ShellController extends GetxController {
  final RxInt index = 0.obs; // which menu item is open
  final RxInt unread = 0.obs; // number on the bell
  Timer? _timer;

  @override
  void onInit() {
    super.onInit();
    refreshBell();
    _timer = Timer.periodic(const Duration(seconds: 45), (_) => refreshBell());
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }

  void open(int i) => index.value = i;

  /// counts notifications newer than the last time the bell was opened
  Future<void> refreshBell() async {
    try {
      final list = await Api.getList(Endpoints.notifications);
      final p = await SharedPreferences.getInstance();
      final seen = p.getString('notifSeen') ?? '';
      unread.value = list.where((e) => str(e['at']).compareTo(seen) > 0).length;
    } catch (_) {}
  }

  Future<void> markSeen() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('notifSeen', DateTime.now().toUtc().toIso8601String());
    unread.value = 0;
  }

  Future<List<Map<String, dynamic>>> loadNotifications() => Api.getList(Endpoints.notifications);
}
