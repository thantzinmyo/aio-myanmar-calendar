import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aio_myanmar_calendar/data/holidays.dart';
import 'package:aio_myanmar_calendar/models/calendar_event.dart';
import 'package:aio_myanmar_calendar/models/day_note.dart';
import 'package:aio_myanmar_calendar/models/merit_entry.dart';
import 'package:aio_myanmar_calendar/screens/day_detail_screen.dart';
import 'package:aio_myanmar_calendar/screens/home_screen.dart';
import 'package:aio_myanmar_calendar/screens/search_screen.dart';
import 'package:aio_myanmar_calendar/services/calendar_service.dart';
import 'package:aio_myanmar_calendar/services/event_service.dart';
import 'package:aio_myanmar_calendar/services/merit_service.dart';
import 'package:aio_myanmar_calendar/services/notes_service.dart';
import 'package:aio_myanmar_calendar/services/search_service.dart';
import 'package:aio_myanmar_calendar/services/settings_service.dart';
import 'package:aio_myanmar_calendar/widgets/day_share_card.dart';

List<CalendarEvent> _sampleEvents() => <CalendarEvent>[
      CalendarEvent(
        id: 'e1',
        title: 'မွေးနေ့ပွဲ',
        notes: 'အိမ်မှာ ကျင်းပမယ်',
        start: DateTime(2026, 12, 5, 18, 0),
        location: 'ရန်ကုန်',
        tags: <String>['မိသားစု'],
      ),
      CalendarEvent(
        id: 'e2',
        title: 'အလုပ်အစည်းအဝေး',
        start: DateTime(2026, 12, 3, 9, 0),
      ),
      CalendarEvent(
        id: 'e3',
        title: 'မင်္ဂလာပွဲ',
        start: DateTime(2026, 12, 10, 10, 0),
      ),
    ];

List<DayNote> _sampleNotes() => <DayNote>[
      DayNote(
        id: 'n1',
        date: DateTime(2026, 12, 2),
        text: 'ဒီနေ့ ဆွမ်းကပ်ခဲ့တယ်',
      ),
      DayNote(
        id: 'n2',
        date: DateTime(2026, 12, 4),
        text: 'စာအုပ်ဝယ်ရန်',
      ),
    ];

List<MeritEntry> _sampleMerits() => <MeritEntry>[
      MeritEntry(
        id: 'm1',
        date: DateTime(2026, 12, 2),
        donationAmount: 5000,
        note: 'ဆွမ်းကပ်',
        fivePrecepts: true,
        meditationMinutes: 30,
      ),
      MeritEntry(
        id: 'm2',
        date: DateTime(2026, 12, 1),
        meditationMinutes: 45,
      ),
    ];

void main() {
  group('search matching (pure)', () {
    test('Myanmar substring matches across all three stores', () {
      final results = matchSearch(
        events: _sampleEvents(),
        notes: _sampleNotes(),
        merits: _sampleMerits(),
        query: 'ဆွမ်း',
      );
      // Note n1 ("ဒီနေ့ ဆွမ်းကပ်ခဲ့တယ်") + merit m1 (note "ဆွမ်းကပ်"),
      // both on 2026-12-02; same day keeps note before merit.
      expect(results.length, 2);
      expect(results[0].type, SearchResultType.note);
      expect(results[0].snippet, 'ဒီနေ့ ဆွမ်းကပ်ခဲ့တယ်');
      expect(results[1].type, SearchResultType.merit);
      expect(results[1].snippet, contains('ဆွမ်းကပ်'));
    });

    test('event title, notes, location and tags all match', () {
      final byTitle = matchSearch(
        events: _sampleEvents(),
        notes: _sampleNotes(),
        merits: _sampleMerits(),
        query: 'မွေးနေ့',
      );
      expect(byTitle.length, 1);
      expect(byTitle.first.type, SearchResultType.event);
      expect(byTitle.first.snippet, 'မွေးနေ့ပွဲ');

      final byLocation = matchSearch(
        events: _sampleEvents(),
        notes: _sampleNotes(),
        merits: _sampleMerits(),
        query: 'ရန်ကုန်',
      );
      expect(byLocation.length, 1);
      expect(byLocation.first.snippet, 'ရန်ကုန်');

      final byTag = matchSearch(
        events: _sampleEvents(),
        notes: _sampleNotes(),
        merits: _sampleMerits(),
        query: 'မိသားစု',
      );
      expect(byTag.length, 1);
      expect(byTag.first.snippet, 'မိသားစု');
    });

    test('merit entries match on their generated summary too', () {
      final byDonation = matchSearch(
        events: _sampleEvents(),
        notes: _sampleNotes(),
        merits: _sampleMerits(),
        query: 'အလှူ',
      );
      expect(byDonation.length, 1);
      expect(byDonation.first.type, SearchResultType.merit);

      final byMeditation = matchSearch(
        events: _sampleEvents(),
        notes: _sampleNotes(),
        merits: _sampleMerits(),
        query: 'တရားထိုင်',
      );
      expect(byMeditation.length, 2);
      // m2 has no note, so its title falls back to the diary label.
      expect(
        byMeditation.map((r) => r.title),
        contains('ကုသိုလ် မှတ်တမ်း'),
      );
    });

    test('results are newest first', () {
      final results = matchSearch(
        events: _sampleEvents(),
        notes: _sampleNotes(),
        merits: _sampleMerits(),
        query: 'ပွဲ',
      );
      expect(results.length, 2);
      expect(results[0].title, 'မင်္ဂလာပွဲ');
      expect(results[0].date, DateTime(2026, 12, 10));
      expect(results[1].title, 'မွေးနေ့ပွဲ');
    });

    test('empty query and no match return nothing', () {
      expect(
        matchSearch(
          events: _sampleEvents(),
          notes: _sampleNotes(),
          merits: _sampleMerits(),
          query: '',
        ),
        isEmpty,
      );
      expect(
        matchSearch(
          events: _sampleEvents(),
          notes: _sampleNotes(),
          merits: _sampleMerits(),
          query: '   ',
        ),
        isEmpty,
      );
      expect(
        matchSearch(
          events: _sampleEvents(),
          notes: _sampleNotes(),
          merits: _sampleMerits(),
          query: 'မရှိတဲ့စာ',
        ),
        isEmpty,
      );
    });
  });

  group('search screen', () {
    Future<void> pumpSearch(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarded': true,
        'theme_id': 'aio_gold',
        kEventsStorageKey: jsonEncode(
          _sampleEvents().map((e) => e.toJson()).toList(),
        ),
        kNotesStorageKey: jsonEncode(
          _sampleNotes().map((n) => n.toJson()).toList(),
        ),
        kMeritStorageKey: jsonEncode(
          _sampleMerits().map((m) => m.toJson()).toList(),
        ),
      });
      final settings = AppSettings();
      await settings.load();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettings>.value(
          value: settings,
          child: const MaterialApp(home: SearchScreen()),
        ),
      );
      await tester.pump();
    }

    testWidgets('shows hint, then results, then opens the day',
        (tester) async {
      await pumpSearch(tester);
      // Hint state: the example word lives in the hint itself, so
      // assert on the hint text and on the absence of a result row.
      expect(
        find.text(
          'Event, မှတ်စု, ကုသိုလ် မှတ်တမ်း၊ ပိတ်ရက်တွေထဲက ရှာနိုင်ပါတယ် — ဥပမာ "ဆွမ်း"',
        ),
        findsOneWidget,
      );
      expect(find.text('ဒီနေ့ ဆွမ်းကပ်ခဲ့တယ်'), findsNothing);
      expect(find.text('မတွေ့ပါ — တခြား စကားလုံး စမ်းကြည့်ပါ'),
          findsNothing);

      await tester.enterText(
        find.byKey(const ValueKey('search_field')),
        'ဆွမ်း',
      );
      await tester.pumpAndSettle();
      expect(find.text('ဒီနေ့ ဆွမ်းကပ်ခဲ့တယ်'), findsOneWidget);
      expect(find.text('မှတ်စု'), findsOneWidget);
      expect(find.text('ကုသိုလ်'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('search_field')),
        'မရှိတဲ့စာ',
      );
      await tester.pumpAndSettle();
      expect(find.text('မတွေ့ပါ — တခြား စကားလုံး စမ်းကြည့်ပါ'),
          findsOneWidget);
    });

    testWidgets('tapping a result opens Day Detail for that date',
        (tester) async {
      await pumpSearch(tester);
      await tester.enterText(
        find.byKey(const ValueKey('search_field')),
        'မွေးနေ့',
      );
      await tester.pumpAndSettle();
      expect(find.text('မွေးနေ့ပွဲ'), findsOneWidget);
      await tester.tap(find.text('မွေးနေ့ပွဲ'));
      await tester.pumpAndSettle();
      expect(find.byType(DayDetailScreen), findsOneWidget);
    });

    testWidgets('Home AppBar search icon opens the Search screen',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final settings = AppSettings();
      await settings.load();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettings>.value(
          value: settings,
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();
      // Batch 4 removed the big search bar below the hero — the
      // AppBar search icon is now the only search entry.
      expect(find.text('Event, မှတ်စု, ကုသိုလ် ရှာပါ...'), findsNothing);
      expect(find.byType(SearchScreen), findsNothing);
      await tester.tap(find.byIcon(Icons.search));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
    });
  });

  group('day share card', () {
    testWidgets('renders the day, holiday, event and note', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarded': true,
        'theme_id': 'aio_gold',
      });
      final settings = AppSettings();
      await settings.load();
      final date = DateTime(2026, 12, 2);
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettings>.value(
          value: settings,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: DayShareCard(
                  date: date,
                  day: CalendarService.dayFor(date),
                  holidays: const <Holiday>[
                    Holiday(
                      id: 'sample-new-year',
                      nameMy: 'နှစ်သစ်ကူးနေ့',
                      nameEn: 'New Year Day',
                      type: HolidayType.public,
                      westernMonth: 12,
                      westernDay: 2,
                      descriptionMy: 'နှစ်သစ်ကူးပိတ်ရက်',
                      descriptionEn: 'New Year holiday',
                    ),
                  ],
                  events: <CalendarEvent>[
                    CalendarEvent(
                      id: 'e1',
                      title: 'မိသားစု ထမင်းစားပွဲ',
                      start: DateTime(2026, 12, 2, 18, 30),
                    ),
                  ],
                  note: DayNote(
                    id: 'n1',
                    date: date,
                    text: 'ဒီနေ့ မှတ်စု',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('AIO မြန်မာ ပြက္ခဒိန်'), findsOneWidget);
      expect(find.textContaining('တန်ဆောင်မုန်း'), findsOneWidget);
      expect(find.text('2 December 2026 | ဗုဒ္ဓဟူး'), findsOneWidget);
      expect(find.text('နှစ်သစ်ကူးနေ့'), findsOneWidget);
      expect(find.text('မိသားစု ထမင်းစားပွဲ'), findsOneWidget);
      expect(find.text('6:30 PM'), findsOneWidget);
      expect(find.text('ဒီနေ့ မှတ်စု'), findsOneWidget);
      expect(
        find.text('AIO Myanmar Calendar | Products by AIO HUB PSM'),
        findsOneWidget,
      );
    });
  });
}
