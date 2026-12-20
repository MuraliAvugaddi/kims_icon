// login_screen.dart — username + password.
// Wide screen: hospital banner on the left, login card on the right. Phone: banner on top, card below.
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/login_controller.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final LoginController c = Get.put(LoginController());

  @override
  void dispose() {
    Get.delete<LoginController>();
    super.dispose();
  }

  Widget _logoCard({double height = 62}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 24,
                  offset: Offset(0, 10))
            ]),
        child: Image.asset('assets/final.png',
            height: height,
            filterQuality: FilterQuality.high,
            errorBuilder: (_, __, ___) => const Text('KIMS ICON HOSPITAL',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Brand.teal))),
      );

  Widget _point(IconData i, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: const Color(0x22FFFFFF),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(i, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(t,
                      style: const TextStyle(
                          color: Color(0xF2FFFFFF),
                          fontSize: 15,
                          height: 1.3)))),
        ]),
      );

  Widget _banner({required bool wide}) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0F7FA8), Brand.teal, Brand.tealDark])),
      child: Stack(children: [
        Positioned(
            right: -80,
            top: -80,
            child: Container(
                width: 260,
                height: 260,
                decoration: const BoxDecoration(
                    shape: BoxShape.circle, color: Color(0x14FFFFFF)))),
        Positioned(
            left: -60,
            bottom: -90,
            child: Container(
                width: 300,
                height: 300,
                decoration: const BoxDecoration(
                    shape: BoxShape.circle, color: Color(0x10FFFFFF)))),
        Padding(
          padding: EdgeInsets.all(wide ? 52 : 24),
          child: Column(
              mainAxisAlignment:
                  wide ? MainAxisAlignment.center : MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
              children: [
                _logoCard(height: wide ? 64 : 44),
                SizedBox(height: wide ? 48 : 18),
                Text('Every bed, every patient,\nevery meal — in one place.',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: wide ? 34 : 22,
                        fontWeight: FontWeight.w800,
                        height: 1.2)),
                if (wide) ...[
                  const SizedBox(height: 28),
                  _point(Icons.bed_outlined,
                      'See free and occupied rooms live, floor by floor'),
                  _point(Icons.favorite_border,
                      'Nurses see their own block and patients'),
                  _point(Icons.fact_check_outlined,
                      'Daily room rounds: fan, light, washroom, cleaning'),
                  _point(Icons.restaurant_outlined,
                      'Meal counts and the Excel list for the chef'),
                ],
              ]),
        ),
      ]),
    );
  }

  Widget _card() {
    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Brand.line),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1A0C4A66), blurRadius: 40, offset: Offset(0, 16))
          ]),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Welcome back',
                style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Brand.ink)),
            const SizedBox(height: 4),
            const Text('Login with the account your Health Director gave you.',
                style: TextStyle(color: Brand.muted, height: 1.3)),
            gap(24),
            tf(c.user, 'Username',
                icon: Icons.person_outline, caps: TextCapitalization.none),
            gap(14),
            Obx(() => TextField(
                  controller: c.pass,
                  obscureText: !c.showPass.value,
                  onSubmitted: (_) => c.submit(),
                  style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: Brand.ink),
                  cursorColor: Brand.teal,
                  decoration: dec('Password',
                      icon: Icons.lock_outline,
                      suffix: IconButton(
                          icon: Icon(
                              c.showPass.value
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 20,
                              color: Brand.muted),
                          onPressed: () => c.showPass.toggle())),
                )),
            Obx(() => (c.error.value ?? '').isEmpty
                ? const SizedBox.shrink()
                : Container(
                    margin: const EdgeInsets.only(top: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: Brand.crimsonSoft,
                        borderRadius: BorderRadius.circular(12)),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.error_outline,
                              color: Brand.crimson, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(c.error.value!,
                                  style: const TextStyle(
                                      color: Brand.crimson,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13))),
                        ]),
                  )),
            gap(20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: Obx(() => FilledButton(
                    onPressed: c.busy.value ? null : c.submit,
                    style: FilledButton.styleFrom(
                        backgroundColor: Brand.teal,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14))),
                    child: c.busy.value
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.6, color: Colors.white))
                        : const Text('Login',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w800)),
                  )),
            ),
            if (!kIsWeb) ...[
              gap(8),
              Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  initiallyExpanded: false,
                  title: const Text('Server address',
                      style: TextStyle(
                          fontSize: 14,
                          color: Brand.muted,
                          fontWeight: FontWeight.w600)),
                  children: [
                    tf(c.server, 'Server, e.g. http://192.168.43.3:3000',
                        icon: Icons.dns_outlined, type: TextInputType.url),
                    gap(6),
                  ],
                ),
              ),
            ],
          ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF1F7FA),
      body: wide
          ? Row(children: [
              Expanded(flex: 11, child: _banner(wide: true)),
              Expanded(
                  flex: 10,
                  child: Center(
                      child: SingleChildScrollView(
                          padding: const EdgeInsets.all(32), child: _card()))),
            ])
          : SafeArea(
              bottom: false,
              child: SingleChildScrollView(
                child: Column(children: [
                  _banner(wide: false),
                  Transform.translate(
                      offset: const Offset(0, -20),
                      child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          child: _card())),
                ]),
              ),
            ),
    );
  }
}
