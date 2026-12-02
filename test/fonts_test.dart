import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Font verification: Padauk must render medial-RA ြ words (ပြင်, ကြည့်)
/// correctly. In a widget test the proof is a golden PNG rendered with the
/// real Padauk TTF loaded via FontLoader — read test/goldens/font_ra.png
/// and check ြ appears as a small mark, not a big box outline.
/// Run: flutter test --update-goldens test/fonts_test.dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('all 10 bundled fonts are valid TTF files', () async {
    const files = [
      'assets/fonts/Padauk-Regular.ttf',
      'assets/fonts/Padauk-Bold.ttf',
      'assets/fonts/Pyidaungsu-Regular.ttf',
      'assets/fonts/Pyidaungsu-Bold.ttf',
      'assets/fonts/NotoSansMyanmar-Regular.ttf',
      'assets/fonts/NotoSansMyanmar-Bold.ttf',
      'assets/fonts/Zawgyi.ttf',
      'assets/fonts/MyanmarFlower.ttf',
      'assets/fonts/MyanmarJasmine.ttf',
      'assets/fonts/MyanmarSagar.ttf',
    ];
    for (final path in files) {
      final bytes = await rootBundle.load(path);
      expect(bytes.lengthInBytes, greaterThan(50000), reason: path);
      // TrueType magic: 0x00010000.
      final bd = bytes.buffer.asByteData();
      expect(bd.getUint32(0), 0x00010000, reason: path);
    }
  });

  test('Padauk TTF declares family name Padauk', () async {
    final bytes = await rootBundle.load('assets/fonts/Padauk-Regular.ttf');
    final data = bytes.buffer.asUint8List();
    // The 'name' table contains the family string in UTF-16BE; search raw.
    final text = String.fromCharCodes(data);
    expect(text.contains('Padauk'), isTrue);
  });

  testWidgets('medial-RA headline renders with Padauk', (tester) async {
    final loader = FontLoader('Padauk')
      ..addFont(rootBundle.load('assets/fonts/Padauk-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Padauk-Bold.ttf'));
    await loader.load();
    tester.view.physicalSize = const Size(780, 400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Colors.black,
          body: Center(
            child: Text(
              // ' | ' not ' • ': Padauk has no U+2022 bullet glyph.
              'ပြင်ဆင်နေပါတယ် | ကြည့်ရှုပါ',
              style: TextStyle(
                fontFamily: 'Padauk',
                fontSize: 32,
                color: Color(0xFFD4AF37),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('ပြင်ဆင်နေပါတယ် | ကြည့်ရှုပါ'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/font_ra.png'),
    );
  });
}
