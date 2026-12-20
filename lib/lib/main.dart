// main.dart — starts the app (GetX). Shows the login screen, or the main screen when logged in.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'controllers/auth_controller.dart';
import 'core/api.dart';
import 'core/theme.dart';
import 'screens/login_screen.dart';
import 'screens/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.init(); // loads the saved token + the server address (lib/core/api_config.dart)
  Get.put(AuthController(), permanent: true); // who is logged in
  runApp(const KimsApp());
}

class KimsApp extends StatelessWidget {
  const KimsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'KIMS Icon Care Manager',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const Gate(),
    );
  }
}

/// Logged in -> Shell (the app).  Logged out -> LoginScreen.  GetX switches by itself.
class Gate extends StatelessWidget {
  const Gate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    return Obx(() => auth.loggedIn.value ? const Shell() : const LoginScreen());
  }
}
