// What's New — the changelog for this app, kept as a local list.
// Original AIO wording only; nothing copied from any other app.

import 'package:flutter/material.dart';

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
      'Soft Glass look with 14 themes, plus Light, Dark and System theme modes.',
      'Home-screen widgets: Today, Moon, Week and Countdown.',
      'Holiday, Sabbath and full-moon reminders, with your own reminder times.',
      'Your own events, day notes and a merit diary — all stored on your phone, nothing uploaded.',
      'Calendar Studio: design wall, desk, social and story calendars and share them as PDF or image.',
      'Myanmar ⇄ Western date converter and good-days (yatyaza / pyathada) lookup.',
      'Works fully offline — the calendar is computed on your device.',
    ],
  ),
];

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
