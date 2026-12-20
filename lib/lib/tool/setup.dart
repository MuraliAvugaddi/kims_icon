// One-time setup. Run inside the flutter_app folder:   dart tool/setup.dart
// It makes the android / ios / web folders, allows internet on Android, and downloads the packages.
import 'dart:io';

Future<int> run(String exe, List<String> args) async {
  final p = await Process.start(exe, args, mode: ProcessStartMode.inheritStdio, runInShell: true);
  return p.exitCode;
}

Future<void> main() async {
  stdout.writeln('1/3  Creating android / ios / web folders ...');
  var code = await run('flutter', ['create', '--org', 'com.kimsicon', '--project-name', 'kims_care', '--platforms=android,ios,web', '.']);
  if (code != 0) {
    stderr.writeln('flutter create failed. Is Flutter installed and on your PATH? (flutter doctor)');
    exit(code);
  }

  // the sample test made by "flutter create" is for the counter app, not this app
  final t = Directory('test');
  if (t.existsSync()) t.deleteSync(recursive: true);

  stdout.writeln('2/3  Allowing internet in the Android app ...');
  final f = File('android/app/src/main/AndroidManifest.xml');
  if (f.existsSync()) {
    final s = f.readAsStringSync();
    if (!s.contains('android.permission.INTERNET')) {
      f.writeAsStringSync(s.replaceFirst('<application', '<uses-permission android:name="android.permission.INTERNET"/>\n    <application'));
    }
  }

  stdout.writeln('3/3  Getting packages ...');
  code = await run('flutter', ['pub', 'get']);
  if (code == 0) stdout.writeln('\nDone.  Now run:   flutter run        (phone / emulator)\n               or:   flutter run -d chrome  (web)');
  exit(code);
}
