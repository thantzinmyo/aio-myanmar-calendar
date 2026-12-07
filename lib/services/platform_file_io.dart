// Native implementation of `platform_file.dart`: write the bytes to
// a temp file and share it with the system share sheet.

import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Writes [bytes] to a temp file named [filename] and returns its
/// absolute path.
Future<String> saveBytesToTempFile(
  Uint8List bytes,
  String filename, {
  String mimeType = 'application/octet-stream',
}) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$filename');
  await file.writeAsBytes(bytes);
  return file.path;
}

/// Opens the system share sheet for the file at [path].
Future<void> shareFile(String path, {String? text}) async {
  await Share.shareXFiles([XFile(path)], text: text);
}

/// Opens the system share sheet for several files at once (e.g. one
/// PNG per project month).
Future<void> shareFiles(List<String> paths, {String? text}) async {
  await Share.shareXFiles(
    paths.map((p) => XFile(p)).toList(),
    text: text,
  );
}
