// What's New — the changelog for this app, kept as a local list.
// Original AIO wording only; nothing copied from any other app.

import 'package:flutter/material.dart';

import '../services/update_service.dart';
import '../widgets/glass_card.dart';

/// One released version and what it brought.
class WhatsNewEntry {
  final String version;
  final String date;
  final String headline;
  final List<String> points;

  const WhatsNewEntry({
    required this.version,
    required this.date,
    required this.headline,
    required this.points,
  });
}

/// The changelog, newest first. Add a new entry at the top on release.
const List<WhatsNewEntry> kWhatsNewEntries = <WhatsNewEntry>[
  WhatsNewEntry(
    version: '1.4.1',
    date: 'December 2026',
    headline: 'Studio လ အကုန်၊ တည်နေရာ မြို့နယ် အစုံ၊ Font / Reminders မျက်နှာပြင် သီးသန့်၊ Permission များ။',
    points: <String>[
      'Home မှာ ရှာဖွေရေး ဘားကြီး ဖယ်လိုက်ပြီ — ရှာဖွေခြင်း အပေါ် ဘားက အိုင်ကွန်နဲ့ ဆက်လုပ်လို့ရပြီ။',
      'Studio editor မှာ Project ရဲ့ လ အကုန်လုံး လှန်ကြည့်လို့ရပြီ; PDF / PNG ထုတ်ရင် လတိုင်း ဇယားကွက် အပြည့်အစုံနဲ့ တစ်လတစ်ရွက် ထွက်ပြီ။',
      'တည်နေရာ — မြန်မာနိုင်ငံ မြို့နယ် ၃၃၄ ခု အကုန်ပါပြီ (တိုင်း/ပြည်နယ် အစုံ); GPS နဲ့ အလိုအလျောက် ရှာနိုင်ပြီ။',
      'Font နဲ့ Reminders တို့ကို ကိုယ်ပိုင် မျက်နှာပြင်နဲ့ ဖွင့်ပြီ; အသစ်အပြောင်းအလဲနဲ့ Open Source လိုင်စင်တို့ကို About ထဲ ရွှေ့ပြီ; Backup / Restore ကို Privacy & Data ထဲ ရွှေ့ပြီ။',
      'Display Preferences မှာ Easy Reading၊ Grid Layout၊ Week Start (တနင်္လာ / တနင်္ဂနွေ) တို့ ထည့်ပြီ — ဇယားကွက် တကယ် လိုက်ပြောင်းပြီ။',
      'App ပထမဆုံး ဖွင့်ရင် လိုတဲ့ Permission တွေ (Notification၊ Exact alarm၊ Location) ကို မြန်မာလို ရှင်းပြပြီး တောင်းပြီ; Settings မှာ Permissions အခြေအနေ ကြည့်လို့ရပြီ။',
    ],
  ),
  WhatsNewEntry(
    version: '1.4.0',
    date: 'December 2026',
    headline: 'အောက်ဘက် မီနူး အသစ်၊ Studio Project များ၊ အဖြစ်အပျက် အသစ်၊ တည်နေရာ ရွေးချယ်ခြင်း။',
    points: <String>[
      'အောက်ဘက် မီနူး အသစ် — ပြက္ခဒိန် / ရှုထောင့်များ / အဖြစ်အပျက် / စတူဒီယို / ပြောင်းလဲ / ဆက်တင် (၆ ခု); ရှာဖွေခြင်းကို အပေါ် ဘားကို ရွှေ့ပြီ; ပိတ်ရက်များကို Views ထဲက ရှာဖွေရန် အပိုင်းမှာ ကြည့်နိုင်ပြီ။',
      'Calendar Studio အသစ် — Project များ စာရင်း၊ Preset ၂၃ ခု ရွေးပြီး ဒီဇိုင်းဆွဲနိုင်ပြီ (နံရံ / စားပွဲတင် / ဆိုရှယ် / စတိုရီ / နှစ်ချုပ်); Preset တစ်ခုချင်းစီကို မြန်မာ အနုပညာ (စေတီ၊ ယွန်း၊ ကျောက်စိမ်း၊ ကြာပန်း) နဲ့ ကိုယ်တိုင် ပြန်ဆွဲထားသည်; ၃ ဆင့် ပြင်ဆင်မှု (ပြက္ခဒိန် / Theme / ပုံစံ) နဲ့ Project ဖန်တီးနိုင်ပြီ; Project ဖိုင် ထည့်သွင်းနိုင်ပြီ။',
      'အဖြစ်အပျက် မျက်နှာပြင် အသစ် — ရက်တန်း (အတိတ်ရက်တွေပါ ပြန်ကြည့်နိုင်ပြီ)၊ ... မီနူး (ရက်ရွေးရန် / ဒီနေ့ကို ခုန်ရန် / ပြန်လည်ဆန်းသစ်ရန် / အမျိုးအစားများ); အဖြစ်အပျက် အသစ် ဖန်တီးရန် ဖောင် အသစ် — အမျိုးအစား၊ ဦးစားပေး၊ တဂ်၊ အရောင်၊ ရက်အများကြီး၊ သတိပေးချက် ပါပြီ။',
      'တည်နေရာ ရွေးချယ်ခြင်း အသစ် — Settings → တည်နေရာမှာ မြန်မာနိုင်ငံ မြို့ ၁၀၅ မြို့ ရွေးနိုင်ပြီ; GPS နဲ့ အလိုအလျောက် ရှာနိုင်ပြီ။',
    ],
  ),
  WhatsNewEntry(
    version: '1.3.0',
    date: 'December 2026',
    headline: 'လပြည့်နေ့ ရက်အရေအတွက် ပြန်ပါပြီ — အရောင်တွေက theme အတိုင်း လိုက်ပြောင်းပြီ၊ အိုင်ကွန်တွေလဲ အသစ်ပြန်လုပ်ပြီ။',
    points: <String>[
      'Today ကဒ်မှာ လပြည့်နေ့အထိ X ရက် ရက်အရေအတွက် ပြန်ပါပြီ — ရက်အမျိုးအစား pill နဲ့ အတူတူပြပေးသည်။',
      'အရောင်အားလုံး theme အတိုင်း လိုက်ပြောင်းပြီ — Hero၊ ဘောင်၊ အောက်ဘက် မီနူး၊ အိုင်ကွန်အားလုံး theme အရောင်နဲ့ ပြသည်။',
      'အိုင်ကွန်တွေ အသစ်ပြန်လုပ်ပြီ — အောက်ဘက် မီနူး၊ Views၊ Settings မှာ ရောင်စုံ လေးထောင့်အိုင်ကွန်၊ launcher အိုင်ကွန်လဲ ပိုသန့်ရှင်းသွားပြီ။',
      'Theme မျက်နှာပြင် အသစ် — App ပုံစံ (အလိုအလျောက် / Clear / Material)၊ Theme ပုံစံ (အလင်း / အမှောင် / စနစ်)၊ Theme ၅ ခု + Custom colours (အရောင်တစ်ခု ရွေးရင် အလင်း/အမှောင် ပုံစံ တစ်ခုလုံး ဆင်းသက်လာသည်)။',
      'Calendar Studio preset gallery — ၂၃ ခု (နံရံ / စားပွဲတင် / ဆိုရှယ် / စတိုရီ / နှစ်ချုပ် × အေးဆေး / နွေးထွေး / ည / ရဲရင့် / အမွေ)၊ ကိုယ်ပိုင်ဒီဇိုင်းနဲ့ ထုတ်လို့ရသေးသည်။',
      'Settings ကို GENERAL / CALENDAR / OTHERS ဆိုပြီး ပြန်ဖွဲ့စည်းပြီ။',
      'AI ဗေဒင် Prompt မှာ ဒီနေ့ ရက်ရာဇာ / ပြဿဒါး / ဥပုသ် ပါပြီ။ Backup မှာ လူများ (မွေးနေ့) ပါဝင်ပြီ။',
    ],
  ),
  WhatsNewEntry(
    version: '1.2.1',
    date: 'December 2026',
    headline: '1.2.0 ကို install လုပ်လို့မရတဲ့ ပြဿနာ ပြင်ဆင်ခြင်း။',
    points: <String>[
      '1.1.5 ကနေ update လုပ်လို့မရဘဲ install မရတာကို ပြင်လိုက်ပြီ — အခု တစ်ခါတည်း update လုပ်လို့ရပါပြီ။',
    ],
  ),
  WhatsNewEntry(
    version: '1.2.0',
    date: 'December 2026',
    headline: 'ရက်ရာဇာ၊ ပြဿဒါး၊ ဥပုသ်နေ့၊ ပိတ်ရက် — Today ကဒ်နဲ့ Grid မှာ အသေးစိတ်ပြပြီ။',
    points: <String>[
      'Today ကဒ်မှာ ဒီနေ့ ရက်ရာဇာ၊ ပြဿဒါး၊ ဥပုသ်နေ့၊ ပိတ်ရက် ဖြစ်မဖြစ် ပြပေးပြီ — လပြည့်နေ့အထိ ရက်အစား။',
      'ပြက္ခဒိန်မှာ English ဂဏန်းတွေ ကြီးကြီးနဲ့၊ လဆန်း/လဆုတ် ရက်စွဲနဲ့ ရက်အမျိုးအစား အမှတ်အသားတွေ ပါပြီ။',
      'Day Detail မှာ လ နှင့် နက္ခတ် ကဒ် အသစ် — လအခြေအနေ၊ နောက်လပြည့်/လကွယ်/ဥပုသ်၊ ရက်ရာဇာ၊ ပြဿဒါး၊ နက္ခတ်၊ နဂါးခေါင်း — အကုန် မြန်မာလို။',
      'Theme ၅ ခု (အနီ၊ အပြာ၊ ကျောက်စိမ်း၊ သင်္ကြန်၊ ရွှေရောင်) — တစ်ခုချင်းစီ အလင်း / အမှောင် / စနစ် နဲ့ တွဲသုံးလို့ရပြီ။',
      'အသစ်များ — နှစ်အလိုက် ကြည့်ရှုခြင်း၊ ဝါတွင်း၊ လူများ (မွေးနေ့နဲ့ မွေးနံ)၊ ပိတ်ရက်ရှည်၊ တရားထိုင်ချိန်၊ Privacy & Data — အားလုံး မြန်မာလို။',
    ],
  ),
  WhatsNewEntry(
    version: '1.1.5',
    date: 'December 2026',
    headline: 'Updates install directly — no more uninstall first.',
    points: <String>[
      'Updates now install directly — the app is signed with its own release key, so future updates no longer need an uninstall first.',
    ],
  ),
  WhatsNewEntry(
    version: '1.1.4',
    date: 'December 2026',
    headline: 'Automatic update checks on startup.',
    points: <String>[
      'The app now checks for updates by itself when it starts and shows the update dialog when a newer version is available — no need to open Settings to check.',
    ],
  ),
  WhatsNewEntry(
    version: '1.1.3',
    date: 'December 2026',
    headline: 'Search your diary and share a day as an image.',
    points: <String>[
      'Search from Home: find text across your events, day notes and merit diary, then tap a result to open that day.',
      'Share a day from Day Detail: a gold share card with the Myanmar date, English date, moon phase, yatyaza, pyathada, nakhat, holidays, events and notes — shared as a PNG through the system share sheet.',
    ],
  ),
  WhatsNewEntry(
    version: '1.1.2',
    date: 'December 2026',
    headline: 'In-app updates: download and install inside the app.',
    points: <String>[
      'Updates now download and install inside the app — no browser needed. Download shows a progress bar with percent and MB, and the installer opens by itself when the download finishes.',
      'The update dialog now shows the real changelog instead of raw release notes.',
      'A downloaded update is reused when you tap Download again for the same version, instead of downloading twice.',
    ],
  ),
  WhatsNewEntry(
    version: '1.1.1',
    date: 'December 2026',
    headline: 'Widget fixes: reliable pinning, fresh dates, and web links.',
    points: <String>[
      'Pinning a widget from the Widgets screen now checks it actually landed — if the system dialog is dismissed, the app tells you how to add it by hand instead of failing silently.',
      'Placed widgets now stay correct even if the app is not opened: the date is saved and verified before rendering, and a daily background refresh keeps it fresh after midnight.',
      'The Today widget clock now ticks every minute (seconds froze at the last update before).',
      'Tapping a widget opens the right page without stacking duplicate screens, and a tap while already on Home just stays there.',
      'About now lists the web version: info website, the PWA web app, and the App Sharing Zone.',
    ],
  ),
  WhatsNewEntry(
    version: '1.1.0',
    date: 'December 2026',
    headline: 'Widgets screen, Theme screen, and contrast fixes.',
    points: <String>[
      'New Widgets screen: see all four home-screen widgets — Today, Moon, Week and Countdown — and tap one to pin it to your home screen.',
      'New dedicated Theme screen: pick from all 14 themes with a live preview, and switch Light, Dark or System mode in one place.',
      'Home-screen widgets now follow the app theme colours.',
      'Theme contrast fixes: text that was pale or unreadable on some themes (gold on light themes, the reset row, the Lotus Sabbath mark) is now crisp on every theme.',
    ],
  ),
  WhatsNewEntry(
    version: '1.0.0',
    date: 'December 2026',
    headline: 'First release — the whole calendar, offline.',
    points: <String>[
      'Myanmar and Western dates side by side, with moon phase, Sabbath days and astrology for every day.',
      'Five colour themes — Red, Blue, Jade, Thingyan and AIO Gold — each in Light and Dark, plus System mode.',
      'Home-screen widgets: Today, Moon, Week and Countdown.',
      'Holiday, Sabbath and full-moon reminders, with your own reminder times.',
      'Your own events, day notes and a merit diary — all stored on your phone, nothing uploaded.',
      'Calendar Studio: design wall, desk, social and story calendars and share them as PDF or image.',
      'Myanmar ⇄ Western date converter and good-days (yatyaza / pyathada) lookup.',
      'Works fully offline — the calendar is computed on your device.',
    ],
  ),
];

/// The local changelog entry for [version] (a leading "v" is
/// ignored), or null when this build does not carry one.
WhatsNewEntry? findWhatsNewEntry(String version) {
  final String wanted = version.trim().toLowerCase().replaceFirst(
    RegExp(r'^v'),
    '',
  );
  for (final WhatsNewEntry entry in kWhatsNewEntries) {
    if (entry.version.trim().toLowerCase() == wanted) return entry;
  }
  return null;
}

/// Notes to show in the update dialog for [version].
class UpdateChangelog {
  /// Headline from the local entry ('' when falling back to the
  /// GitHub body).
  final String headline;

  /// One line per point, plain text, no markdown.
  final List<String> points;

  /// The "Full Changelog" compare URL when the GitHub body carried
  /// one (shown once, as a plain link row); null otherwise.
  final String? fullChangelogUrl;

  const UpdateChangelog({
    required this.headline,
    required this.points,
    this.fullChangelogUrl,
  });
}

String? _firstUrl(String text) {
  final int start = text.indexOf('http');
  if (start < 0) return null;
  final String url = text.substring(start).trim();
  return url.isEmpty ? null : url;
}

/// Notes to show in the update dialog for [version].
///
/// The app's own local entry wins whenever we have one for the
/// version — it is written by us, so it can never show raw GitHub
/// markdown. Otherwise the GitHub body is cleaned up (see
/// [cleanReleaseNotes]) and its Full Changelog compare URL is pulled
/// out into [UpdateChangelog.fullChangelogUrl] instead of being
/// shown as a repeated text line.
UpdateChangelog changelogForVersion(String version, String rawBody) {
  final WhatsNewEntry? entry = findWhatsNewEntry(version);
  if (entry != null) {
    return UpdateChangelog(headline: entry.headline, points: entry.points);
  }
  String? changelogUrl;
  final List<String> points = <String>[];
  for (final String line in cleanReleaseNotes(rawBody).split('\n')) {
    final String text = line.trim();
    if (text.isEmpty) continue;
    final bool isChangelogLine =
        text.toLowerCase().contains('full changelog') ||
        (text.startsWith('https://github.com/') &&
            text.contains('/compare/'));
    if (isChangelogLine) {
      changelogUrl ??= _firstUrl(text);
      continue;
    }
    points.add(text);
  }
  return UpdateChangelog(
    headline: '',
    points: points,
    fullChangelogUrl: changelogUrl,
  );
}

/// Simple changelog screen fed by [kWhatsNewEntries].
class WhatsNewScreen extends StatelessWidget {
  const WhatsNewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("What's New")),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: kWhatsNewEntries.length,
        itemBuilder: (context, index) {
          final entry = kWhatsNewEntries[index];
          return GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'v${entry.version}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      entry.date,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  entry.headline,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                for (final point in entry.points)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('•  '),
                        Expanded(child: Text(point)),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
