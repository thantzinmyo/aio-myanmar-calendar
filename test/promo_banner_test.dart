import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:aio_myanmar_calendar/ads/promo_banner.dart';
import 'package:aio_myanmar_calendar/ads/promo_service.dart';
import 'package:aio_myanmar_calendar/services/settings_service.dart';

void main() {
  test('promo JSON parses from local fallback shape', () {
    const jsonText = '''
{"version":1,"promos":[
  {"id":"aio_vpn","titleMy":"AIO HUB PSM VPN","subtitleMy":"VPN","titleEn":"AIO HUB PSM VPN","url":"https://t.me/aiohubpsmshop"},
  {"id":"recap_bot","titleMy":"Recap Bot","subtitleMy":"Recap","titleEn":"Recap Bot","url":"https://t.me/dtrecap_bot"}
]}''';
    final promos = parsePromos(jsonText);
    expect(promos.length, 2);
    expect(promos.first.id, 'aio_vpn');
    expect(promos.first.url, 'https://t.me/aiohubpsmshop');
    expect(parsePromos('not json'), isEmpty);
    expect(parsePromos('{"promos":[]}'), isEmpty);
  });

  test('fallback promo list covers all five AIO products', () {
    expect(fallbackPromos.length, 5);
    expect(
      fallbackPromos.map((p) => p.id).toSet(),
      {'aio_vpn', 'recap_bot', 'aio_dl', 'watching_zone', 'aiocut'},
    );
    for (final p in fallbackPromos) {
      expect(p.url, startsWith('https://t.me/'));
    }
  });

  testWidgets('banner renders from the local fallback list when offline',
      (tester) async {
    final settings = AppSettings();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppSettings>.value(
        value: settings,
        child: MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                const Expanded(child: SizedBox()),
                PromoBanner(promos: fallbackPromos),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    // First fallback promo + the AIO label must be visible.
    expect(find.text('AIO HUB PSM VPN'), findsOneWidget);
    expect(find.text('AIO'), findsOneWidget);
    // Dismiss hides the banner for the session.
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(find.text('AIO HUB PSM VPN'), findsNothing);
  });
}
