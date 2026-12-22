// file_download.dart — one place to download an Excel file.
// Website (Chrome): the app fetches the file itself and saves it  -> no pop-up, works on Vercel.
// Phone / desktop:  the short-lived link opens in the browser.
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'api.dart';
import 'save_bytes_stub.dart' if (dart.library.html) 'save_bytes_web.dart';

Future<void> downloadFile(String url, String fileName) async {
  if (kIsWeb) {
    http.Response r;
    try {
      r = await http.get(Uri.parse(url));
    } catch (_) {
      throw ApiException('Cannot reach the server. Wait a minute (it may be waking up) and try again.');
    }
    if (r.statusCode != 200) throw ApiException('Download failed (${r.statusCode}). Please try again.');
    saveBytes(fileName, r.bodyBytes);
    return;
  }
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  if (!ok) throw ApiException('Could not open the download. Please try again.');
}
