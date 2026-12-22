// save_bytes_web.dart — Chrome / website only: saves bytes as a file in the Downloads folder.
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'dart:typed_data';

void saveBytes(String name, List<int> bytes) {
  final blob = html.Blob([Uint8List.fromList(bytes)], 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
  final url = html.Url.createObjectUrlFromBlob(blob);
  final a = html.AnchorElement(href: url)
    ..download = name
    ..style.display = 'none';
  html.document.body!.children.add(a);
  a.click();
  a.remove();
  html.Url.revokeObjectUrl(url);
}
