// auth_controller.dart — login state of the whole app (who is logged in, login, logout).
// Lives for the whole life of the app:  Get.put(AuthController(), permanent: true)  in main.dart
import 'package:get/get.dart';
import '../core/api.dart';
import '../core/util.dart';

class AuthController extends GetxController {
  final RxBool loggedIn = (Api.token != null).obs;
  final RxBool busy = false.obs;
  final RxnString error = RxnString();

  // reactive copies, so the screen updates when they change
  final RxString name = ''.obs;
  final RxString role = ''.obs;

  @override
  void onInit() {
    super.onInit();
    _readUser();
    // any "401 – please login again" from the server comes here
    Api.onUnauthorized = () => logout();
  }

  void _readUser() {
    name.value = str(Api.user['name']);
    role.value = str(Api.user['role']);
  }

  /// [server] is the text of the "Server address" box (empty = use ApiConfig).
  Future<bool> login(String username, String password, {String server = ''}) async {
    if (username.trim().isEmpty || password.isEmpty) {
      error.value = 'Enter username and password';
      return false;
    }
    busy.value = true;
    error.value = null;
    try {
      await Api.setBase(server); // empty text = go back to ApiConfig
      await Api.login(username.trim(), password);
      _readUser();
      loggedIn.value = true;
      return true;
    } catch (e) {
      error.value = e is ApiException ? e.message : 'Could not login. Please try again.';
      return false;
    } finally {
      busy.value = false;
    }
  }

  Future<void> logout() async {
    await Api.logout();
    _readUser();
    loggedIn.value = false;
  }
}
