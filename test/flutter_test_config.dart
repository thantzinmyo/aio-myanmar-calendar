import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the Material Icons font for golden tests.
///
/// flutter_test does not bundle the framework's icon font, so without this
/// every `Icon` renders as a tofu box in golden screenshots. The OTF is a
/// test-only copy (test/fonts/) — it is NOT a pubspec asset and is never
/// bundled into the APK. On a real device the system ships the icon font.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  try {
    final bytes =
        await File('test/fonts/MaterialIcons-Regular.otf').readAsBytes();
    final loader = FontLoader('MaterialIcons');
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  } catch (_) {
    // Icons will show as boxes in goldens; harmless on real devices.
  }
  await testMain();
}
