// login_controller.dart — the login form: text boxes, "show password", and the Login button.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/api.dart';
import 'auth_controller.dart';

class LoginController extends GetxController {
  final user = TextEditingController();
  final pass = TextEditingController();
  // shows the address in use (from lib/core/api_config.dart, or one typed before)
  final server = TextEditingController(text: Api.base.replaceAll(RegExp(r'/api$'), ''));
  final RxBool showPass = false.obs;

  AuthController get _auth => Get.find<AuthController>();
  RxBool get busy => _auth.busy;
  RxnString get error => _auth.error;

  @override
  void onInit() {
    super.onInit();
    _auth.error.value = null;
  }

  @override
  void onClose() {
    user.dispose();
    pass.dispose();
    server.dispose();
    super.onClose();
  }

  Future<void> submit() async {
    if (_auth.busy.value) return;
    await _auth.login(user.text, pass.text, server: server.text);
    // when it works, AuthController.loggedIn becomes true and main.dart shows the app
  }
}
