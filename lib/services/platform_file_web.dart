// Web implementation of `platform_file.dart`: saving triggers a
// browser download (Blob + anchor click); sharing is a no-op
// because the file is already on the user's machine.

import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Triggers a browser download of [bytes] as [filename] and returns
/// [filename] (there is no filesystem path on web).
Future<String> saveBytesToTempFile(
  Uint8List bytes,
  String filename, {
  String mimeType = 'application/octet-stream',
}) async {
  final blob = web.Blob(
    <JSUint8Array>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = filename;
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
  return filename;
}

/// No-op on web: the download above already handed the file over.
Future<void> shareFile(String path, {String? text}) async {}

/// No-op on web: each save above already triggered its own download.
Future<void> shareFiles(List<String> paths, {String? text}) async {}
