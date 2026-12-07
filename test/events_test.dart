// Events rebuild tests (v1.3.0): model fields + migration, multi-date
// queries, backup round-trip, form validation, day-strip navigation
// (including past days), and the "..." menu.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aio_myanmar_calendar/models/calendar_event.dart';
import 'package:aio_myanmar_calendar/screens/event_form_screen.dart';
import 'package:aio_myanmar_calendar/screens/events_screen.dart';
import 'package:aio_myanmar_calendar/services/backup_service.dart';
import 'package:aio_myanmar_calendar/services/event_service.dart';
import 'package:aio_myanmar_calendar/services/settings_service.dart';
import 'package:aio_myanmar_calendar/widgets/live_clock.dart';

Future<AppSettings> _settings() async {
  final s = AppSettings();
  await s.load();
  return s;
}

Widget _wrap(Widget child, AppSettings settings) {
  return ChangeNotifierProvider<AppSettings>.value(
    value: settings,
    child: MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.amber),
        fontFamily: 'Padauk',
      ),
      home: Scaffold(body: child),
    ),
  );
}

/// Tall test surface (same pattern as batch3_test): the form's lower
/// sections sit below the fold of the default 800x600 viewport.
void _tallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void _seedEvents(List<CalendarEvent> events) {
  SharedPreferences.setMockInitialValues(<String, Object>{
    kEventsStorageKey: jsonEncode(
      events.map((e) => e.toJson()).toList(),
    ),
  });
}

CalendarEvent _event({
  String id = 'e1',
  String title = 'Test event',
  DateTime? start,
  List<DateTime> extraDates = const <DateTime>[],
  EventCategory category = EventCategory.personal,
  EventPriority priority = EventPriority.normal,
  List<String> tags = const <String>[],
  int? colorValue,
  bool isAllDay = false,
}) {
  return CalendarEvent(
    id: id,
    title: title,
    start: start ?? DateTime(2026, 12, 7, 9),
    extraDates: extraDates,
    category: category,
    priority: priority,
    tags: tags,
    colorValue: colorValue,
    isAllDay: isAllDay,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // Padauk, like design_preview_test: without it the test font (Ahem)
    // overflows the fixed-height tiles and chips.
    final regular = FontLoader('Padauk')
      ..addFont(rootBundle.load('assets/fonts/Padauk-Regular.ttf'));
    await regular.load();
    final bold = FontLoader('Padauk')
      ..addFont(rootBundle.load('assets/fonts/Padauk-Bold.ttf'));
    await bold.load();
    LiveClock.debugFrozenNow = DateTime(2026, 12, 2, 18, 13, 22);
  });

  tearDownAll(() {
    LiveClock.debugFrozenNow = null;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('model: new fields + migration', () {
    test('old JSON without the new keys loads with safe defaults', () {
      final e = CalendarEvent.fromJson(<String, dynamic>{
        'id': 'old-1',
        'title': 'Old event',
        'start': '2026-12-07T09:00:00.000',
        'category': 'work',
      });
      expect(e.priority, EventPriority.normal);
      expect(e.tags, isEmpty);
      expect(e.colorValue, isNull);
      expect(e.extraDates, isEmpty);
      expect(e.isAllDay, isFalse);
      // Null colour means "follow the category colour".
      expect(
        e.effectiveColorValue,
        categoryColorValues[EventCategory.work],
      );
    });

    test('toJson/fromJson round-trips priority, tags, colour, dates', () {
      final e = _event(
        priority: EventPriority.urgent,
        tags: <String>['မိသားစု', 'အရေးကြီး'],
        colorValue: 0xFFD32F2F,
        isAllDay: true,
        extraDates: <DateTime>[
          DateTime(2026, 12, 9),
          DateTime(2026, 12, 12),
        ],
      );
      final back = CalendarEvent.fromJson(
        jsonDecode(jsonEncode(e.toJson())) as Map<String, dynamic>,
      );
      expect(back.priority, EventPriority.urgent);
      expect(back.tags, <String>['မိသားစု', 'အရေးကြီး']);
      expect(back.colorValue, 0xFFD32F2F);
      expect(back.effectiveColorValue, 0xFFD32F2F);
      expect(back.isAllDay, isTrue);
      expect(back.extraDates.length, 2);
    });

    test('unknown priority string falls back to normal', () {
      final e = CalendarEvent.fromJson(<String, dynamic>{
        'id': 'x',
        'title': 'x',
        'start': '2026-12-07T09:00:00.000',
        'priority': 'critical',
      });
      expect(e.priority, EventPriority.normal);
    });

    test('category colours are distinct across the five form categories',
        () {
      final colours = formCategories
          .map((c) => categoryColorValues[c])
          .toSet();
      expect(colours.length, formCategories.length);
    });
  });

  group('EventService', () {
    test('multi-date event appears on each of its dates', () async {
      _seedEvents(<CalendarEvent>[
        _event(
          start: DateTime(2026, 12, 7, 9),
          extraDates: <DateTime>[
            DateTime(2026, 12, 9),
            DateTime(2026, 12, 12),
          ],
        ),
      ]);
      const service = EventService();
      for (final day in <DateTime>[
        DateTime(2026, 12, 7),
        DateTime(2026, 12, 9),
        DateTime(2026, 12, 12),
      ]) {
        final onDay = await service.eventsOn(day);
        expect(onDay.map((e) => e.id), contains('e1'));
      }
      // And not on a date it does not cover.
      expect(await service.eventsOn(DateTime(2026, 12, 8)), isEmpty);
      expect(await service.eventsOn(DateTime(2026, 12, 10)), isEmpty);
    });

    test('category/priority/tags/colour persist through save + reload',
        () async {
      _seedEvents(<CalendarEvent>[]);
      const service = EventService();
      await service.add(
        _event(
          category: EventCategory.work,
          priority: EventPriority.urgent,
          tags: <String>['အလုပ်', 'Q4'],
          colorValue: 0xFFD32F2F,
          isAllDay: true,
        ),
      );
      final loaded = await service.loadAll();
      expect(loaded.length, 1);
      final e = loaded.first;
      expect(e.category, EventCategory.work);
      expect(e.priority, EventPriority.urgent);
      expect(e.tags, <String>['အလုပ်', 'Q4']);
      expect(e.colorValue, 0xFFD32F2F);
      expect(e.isAllDay, isTrue);
    });

    test('earliestEventDate covers start and extra dates', () async {
      _seedEvents(<CalendarEvent>[
        _event(
          id: 'a',
          start: DateTime(2026, 11, 20, 9),
          extraDates: <DateTime>[DateTime(2026, 10, 21)],
        ),
        _event(id: 'b', start: DateTime(2026, 12, 7, 9)),
      ]);
      const service = EventService();
      expect(
        await service.earliestEventDate(),
        DateTime(2026, 10, 21),
      );
      _seedEvents(<CalendarEvent>[]);
      expect(await service.earliestEventDate(), isNull);
    });

    test('backup round-trip keeps the new fields', () {
      final e = _event(
        category: EventCategory.health,
        priority: EventPriority.high,
        tags: <String>['ဆရာဝန်'],
        colorValue: 0xFF00897B,
        isAllDay: true,
        extraDates: <DateTime>[DateTime(2026, 12, 9)],
      );
      final raw = jsonEncode(
        BackupService.buildBackupJson(
          events: <CalendarEvent>[e],
          notes: const [],
          merit: const [],
          reminders: const BackupReminders(),
        ),
      );
      final data = BackupService.parseBackup(raw);
      expect(data.events.length, 1);
      final back = data.events.first;
      expect(back.priority, EventPriority.high);
      expect(back.tags, <String>['ဆရာဝန်']);
      expect(back.colorValue, 0xFF00897B);
      expect(back.isAllDay, isTrue);
      expect(back.extraDates, <DateTime>[DateTime(2026, 12, 9)]);
    });
  });

  group('EventFormScreen', () {
    testWidgets('Add stays disabled with an empty title; error appears',
        (tester) async {
      _tallSurface(tester);
      final settings = await _settings();
      await tester.pumpWidget(
        _wrap(
          EventFormScreen(initialDate: DateTime(2026, 12, 2)),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      final addButton = find.byKey(const ValueKey('event_form_add'));
      expect(
        tester.widget<FilledButton>(addButton).onPressed,
        isNull,
        reason: 'Add must be disabled while the title is empty',
      );
      // Type a title and clear it: the error shows, Add stays disabled.
      await tester.enterText(
        find.byKey(const ValueKey('event_form_title')),
        'x',
      );
      await tester.pump();
      expect(
        tester.widget<FilledButton>(addButton).onPressed,
        isNotNull,
      );
      await tester.enterText(
        find.byKey(const ValueKey('event_form_title')),
        '',
      );
      await tester.pump();
      expect(
        find.text('အဖြစ်အပျက် ခေါင်းစဉ် ထည့်ပေးပါ'),
        findsOneWidget,
      );
      expect(
        tester.widget<FilledButton>(addButton).onPressed,
        isNull,
      );
    });

    testWidgets(
        'form saves category, priority, tags and home location pick',
        (tester) async {
      _tallSurface(tester);
      _seedEvents(<CalendarEvent>[]);
      final settings = await _settings();
      await tester.pumpWidget(
        _wrap(
          EventFormScreen(
            initialDate: DateTime(2026, 12, 2),
            homeLocationName: 'ရန်ကုန်',
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('event_form_title')),
        'မိသားစု ထမင်းစားပွဲ',
      );
      // Home-location quick pick fills the location field.
      await tester.tap(find.textContaining('ရန်ကုန်'));
      await tester.pump();
      // Category chip: Work.
      await tester.tap(find.text('အလုပ်'));
      await tester.pump();
      // Priority: Urgent.
      await tester.ensureVisible(find.text('အရေးပေါ်'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('အရေးပေါ်'));
      await tester.pump();
      // Tag: type + return.
      await tester.ensureVisible(
        find.byKey(const ValueKey('event_form_tag')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('event_form_tag')),
        'မိသားစု',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(find.text('မိသားစု'), findsWidgets);

      // Save.
      await tester.tap(find.byKey(const ValueKey('event_form_add')));
      await tester.pumpAndSettle();

      final loaded = await const EventService().loadAll();
      expect(loaded.length, 1);
      final e = loaded.first;
      expect(e.title, 'မိသားစု ထမင်းစားပွဲ');
      expect(e.category, EventCategory.work);
      expect(e.priority, EventPriority.urgent);
      expect(e.location, 'ရန်ကုန်');
      expect(e.tags, contains('မိသားစု'));
      expect(e.isAllDay, isTrue, reason: 'all-day defaults ON');
      expect(e.start, DateTime(2026, 12, 2, 9));
    });

    testWidgets('Add more dates adds an extra date chip', (tester) async {
      _tallSurface(tester);
      final settings = await _settings();
      await tester.pumpWidget(
        _wrap(
          EventFormScreen(initialDate: DateTime(2026, 12, 2)),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('ရက်ထပ်ထည့်ပါ'));
      await tester.pumpAndSettle();
      // Pick the 15th in the date picker, then confirm.
      await tester.tap(find.text('15').first);
      await tester.pump();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('15 Dec 2026'), findsOneWidget);
    });
  });

  group('EventsScreen', () {
    testWidgets('day-strip navigation shows that day\'s events',
        (tester) async {
      _seedEvents(<CalendarEvent>[
        _event(id: 'dec7', title: 'စာမေးပွဲ', start: DateTime(2026, 12, 7, 9)),
      ]);
      final settings = await _settings();
      await tester.pumpWidget(_wrap(const EventsScreen(), settings));
      await tester.pumpAndSettle();
      // Today (2 Dec) has no events.
      expect(find.text('ယနေ့တွင် အဖြစ်အပျက် မရှိပါ'), findsOneWidget);
      // Scroll the strip to 7 Dec and tap it.
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('strip-day-2026-12-7')),
        200,
      );
      await tester.tap(
        find.byKey(const ValueKey('strip-day-2026-12-7')),
      );
      await tester.pumpAndSettle();
      expect(find.text('စာမေးပွဲ'), findsOneWidget);
      expect(find.text('ယနေ့တွင် အဖြစ်အပျက် မရှိပါ'), findsNothing);
    });

    testWidgets('past-day selection reaches several weeks back',
        (tester) async {
      _seedEvents(<CalendarEvent>[
        _event(
          id: 'oct21',
          title: 'အောက်တိုဘာ ပွဲ',
          start: DateTime(2026, 10, 21, 9),
        ),
      ]);
      final settings = await _settings();
      await tester.pumpWidget(_wrap(const EventsScreen(), settings));
      await tester.pumpAndSettle();
      // 21 Oct is 6 weeks before today, i.e. BEFORE the strip's
      // current scroll position — scrollUntilVisible only drags
      // forward, so drag the strip backwards by hand until the day
      // cell is built.
      final pastDay = find.byKey(const ValueKey('strip-day-2026-10-21'));
      for (var i = 0; i < 12 && pastDay.evaluate().isEmpty; i++) {
        await tester.drag(
          find.byType(ListView).first,
          const Offset(400, 0),
        );
        await tester.pumpAndSettle();
      }
      expect(pastDay, findsOneWidget);
      await tester.tap(pastDay);
      await tester.pumpAndSettle();
      expect(find.text('အောက်တိုဘာ ပွဲ'), findsOneWidget);
    });

    testWidgets('"Jump to today" returns to today from another day',
        (tester) async {
      _seedEvents(<CalendarEvent>[
        _event(id: 'dec7', title: 'စာမေးပွဲ', start: DateTime(2026, 12, 7, 9)),
      ]);
      final settings = await _settings();
      await tester.pumpWidget(_wrap(const EventsScreen(), settings));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('strip-day-2026-12-7')),
        200,
      );
      await tester.tap(
        find.byKey(const ValueKey('strip-day-2026-12-7')),
      );
      await tester.pumpAndSettle();
      expect(find.text('စာမေးပွဲ'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ယနေ့သို့ သွားပါ'));
      await tester.pumpAndSettle();
      expect(find.text('ယနေ့တွင် အဖြစ်အပျက် မရှိပါ'), findsOneWidget);
    });

    testWidgets('empty state New Event button opens the form',
        (tester) async {
      final settings = await _settings();
      await tester.pumpWidget(_wrap(const EventsScreen(), settings));
      await tester.pumpAndSettle();
      await tester.tap(find.text('အဖြစ်အပျက် အသစ်'));
      await tester.pumpAndSettle();
      expect(find.byType(EventFormScreen), findsOneWidget);
    });
  });
}
