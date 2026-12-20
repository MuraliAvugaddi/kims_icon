// Builds the Flutter WEB version and copies it into the backend, so Vercel serves it at  https://your-domain/app/
// Run inside flutter_app:   dart tool/build_web.dart
import 'dart:io';

void copyDir(Directory from, Directory to) {
  to.createSync(recursive: true);
  for (final e in from.listSync()) {
    final name = e.uri.pathSegments.where((s) => s.isNotEmpty).last;
    if (e is Directory) {
      copyDir(e, Directory('${to.path}/$name'));
    } else if (e is File) {
      e.copySync('${to.path}/$name');
    }
  }
}

Future<void> main() async {
  stdout.writeln('Building Flutter web (this takes a minute) ...');
  final p = await Process.start('flutter', ['build', 'web', '--release', '--base-href', '/app/'], mode: ProcessStartMode.inheritStdio, runInShell: true);
  final code = await p.exitCode;
  if (code != 0) exit(code);

  final target = Directory('../backend/public/app');
  if (target.existsSync()) target.deleteSync(recursive: true);
  copyDir(Directory('build/web'), target);
  stdout.writeln('\nCopied to backend/public/app.  Commit + push the backend (or run "vercel --prod") and open  https://YOUR-DOMAIN/app/');
}
