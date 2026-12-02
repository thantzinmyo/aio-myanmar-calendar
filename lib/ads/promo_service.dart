import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// In-house promo only. No AdMob, no third-party ad SDK, no tracking,
/// no personal data. These promos advertise Alexander's own AIO products
/// and link to his Telegram channel / bots.
///
/// Remote override: the app tries to fetch the same promos.json from the
/// GitHub raw URL (same repo as the in-app update check) and falls back
/// to the bundled [assets/promos.json] when offline or on any error.
class Promo {
  final String id;
  final String titleMy;
  final String subtitleMy;
  final String titleEn;
  final String url;

  const Promo({
    required this.id,
    required this.titleMy,
    required this.subtitleMy,
    required this.titleEn,
    required this.url,
  });

  factory Promo.fromJson(Map<String, dynamic> json) => Promo(
        id: json['id'] as String? ?? '',
        titleMy: json['titleMy'] as String? ?? '',
        subtitleMy: json['subtitleMy'] as String? ?? '',
        titleEn: json['titleEn'] as String? ?? '',
        url: json['url'] as String? ?? 'https://t.me/aiohubpsmshop',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'titleMy': titleMy,
        'subtitleMy': subtitleMy,
        'titleEn': titleEn,
        'url': url,
      };
}

/// Parse a promos JSON document. Returns [] on any malformed input.
List<Promo> parsePromos(String jsonText) {
  try {
    final decoded = jsonDecode(jsonText);
    if (decoded is! Map<String, dynamic>) return [];
    final list = decoded['promos'];
    if (list is! List) return [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(Promo.fromJson)
        .where((p) => p.id.isNotEmpty && p.titleMy.isNotEmpty)
        .toList();
  } catch (_) {
    return [];
  }
}

const String kPromosRemoteUrl =
    'https://raw.githubusercontent.com/thantzinmyo/aio-myanmar-calendar/main/assets/promos.json';

/// Hard-coded fallback, identical to assets/promos.json, used if even the
/// bundled asset cannot be read (e.g. in a unit test without asset loading).
const List<Promo> fallbackPromos = <Promo>[
  Promo(
    id: 'aio_vpn',
    titleMy: 'AIO HUB PSM VPN',
    subtitleMy: 'မြန်နှုန်းမြင့် VPN — လုံခြုံစိတ်ချစွာ သုံးပါ',
    titleEn: 'AIO HUB PSM VPN',
    url: 'https://t.me/aiohubpsmshop',
  ),
  Promo(
    id: 'recap_bot',
    titleMy: 'Recap Bot — မြန်မာ Recap',
    subtitleMy: 'ဇာတ်ကားအကျဉ်း မြန်မာလို ပြန်ပြောပေးတယ်',
    titleEn: 'Recap Bot',
    url: 'https://t.me/dtrecap_bot',
  ),
  Promo(
    id: 'aio_dl',
    titleMy: 'AIO DL Bot',
    subtitleMy: 'Video downloader — TikTok, YouTube, Facebook',
    titleEn: 'AIO DL Bot',
    url: 'https://t.me/aiohubpsmshop',
  ),
  Promo(
    id: 'watching_zone',
    titleMy: 'AIO Watching Zone',
    subtitleMy: 'မြန်မာစာတန်းထိုး ဇာတ်လမ်းတွဲနှင့် ရုပ်ရှင်',
    titleEn: 'AIO Watching Zone',
    url: 'https://t.me/aiohubpsmshop',
  ),
  Promo(
    id: 'aiocut',
    titleMy: 'AIOcut — Video Editor',
    subtitleMy: 'CapCut လို ဗီဒီယို တည်းဖြတ်ပါ',
    titleEn: 'AIOcut Video Editor',
    url: 'https://t.me/aiohubpsmshop',
  ),
];

class PromoService {
  /// Load the bundled promos from assets/promos.json.
  static Future<List<Promo>> loadLocal() async {
    try {
      final text = await rootBundle.loadString('assets/promos.json');
      final parsed = parsePromos(text);
      return parsed.isEmpty ? fallbackPromos : parsed;
    } catch (_) {
      return fallbackPromos;
    }
  }

  /// Try the remote JSON first (5s timeout), fall back to local on any error.
  static Future<List<Promo>> load({http.Client? client}) async {
    try {
      final httpClient = client ?? http.Client();
      final res = await httpClient
          .get(Uri.parse(kPromosRemoteUrl))
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final parsed = parsePromos(res.body);
        if (parsed.isNotEmpty) return parsed;
      }
    } catch (_) {
      // Offline or unreachable — local fallback below.
    }
    return loadLocal();
  }
}
