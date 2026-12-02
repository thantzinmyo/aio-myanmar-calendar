// Backup round-trip tests: build a backup document from sample data,
// serialise it to JSON, parse it back, and check nothing is lost.
// Also: corrupt and foreign files must fail with a clear error,
// never a crash and never silent garbage.

import 'dart:convert';

import 'package:aio_myanmar_calendar/models/calendar_event.dart';
import 'package:aio_myanmar_calendar/models/day_note.dart';
import 'package:aio_myanmar_calendar/models/merit_entry.dart';
import 'package:aio_myanmar_calendar/services/backup_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sampleEvents = <CalendarEvent>[
    CalendarEvent(
      id: 'ev-1',
      title: 'Family dinner',
      start: DateTime(2026, 12, 5, 18, 30),
      end: DateTime(2026, 12, 5, 20, 0),
      repeat: EventRepeat.weekly,
      weekdays: const [5],
      category: EventCategory.family,
      priority: EventPriority.high,
      location: 'Home',
      tags: const ['family'],
    ),
    CalendarEvent(
      id: 'ev-2',
      title: 'Meditation',
      start: DateTime(2026, 12, 6, 6, 0),
    ),
  ];
  final sampleNotes = <DayNote>[
    DayNote(
      id: 'note-1',
      date: DateTime(2026, 12, 5),
      text: 'Buy flowers for the pagoda.',
    ),
  ];
  final sampleMerit = <MeritEntry>[
    MeritEntry(
      id: 'merit-1',
      date: DateTime(2026, 12, 5),
      donationAmount: 5000,
      note: 'Offered flowers',
      fivePrecepts: true,
      meditationMinutes: 30,
    ),
  ];
  const sampleReminders = BackupReminders(
    holidayEnabled: true,
    holidayHour: 7,
    holidayMinute: 30,
    sabbathEnabled: false,
    moonEnabled: true,
  );

  String buildJson() => jsonEncode(BackupService.buildBackupJson(
        events: sampleEvents,
        notes: sampleNotes,
        merit: sampleMerit,
        reminders: sampleReminders,
        exportedAt: DateTime(2026, 12, 2, 10, 0),
      ));

  test('round trip keeps events, notes, merit and reminders', () {
    final restored = BackupService.parseBackup(buildJson());
    expect(restored.events.length, 2);
    expect(restored.events.first.title, 'Family dinner');
    expect(restored.events.first.repeat, EventRepeat.weekly);
    expect(restored.events.first.weekdays, const [5]);
    expect(restored.events.first.category, EventCategory.family);
    expect(restored.events.first.location, 'Home');
    expect(restored.events.first.tags, const ['family']);
    expect(restored.events[1].title, 'Meditation');
    expect(restored.notes.length, 1);
    expect(restored.notes.first.text, 'Buy flowers for the pagoda.');
    expect(restored.merit.length, 1);
    expect(restored.merit.first.donationAmount, 5000);
    expect(restored.merit.first.fivePrecepts, isTrue);
    expect(restored.merit.first.meditationMinutes, 30);
    expect(restored.reminders.holidayEnabled, isTrue);
    expect(restored.reminders.holidayHour, 7);
    expect(restored.reminders.holidayMinute, 30);
    expect(restored.reminders.moonEnabled, isTrue);
    expect(restored.skippedEntries, 0);
  });

  test('backup document carries format, version, app and export date', () {
    final doc = jsonDecode(buildJson()) as Map<String, dynamic>;
    expect(doc['format'], kBackupFormat);
    expect(doc['version'], kBackupVersion);
    expect(doc['app'], kBackupAppId);
    expect(doc['exportedAt'], '2026-12-02T10:00:00.000');
  });

  test('empty data round-trips to empty lists', () {
    final restored = BackupService.parseBackup(jsonEncode(
      BackupService.buildBackupJson(
        events: const [],
        notes: const [],
        merit: const [],
        reminders: const BackupReminders(),
      ),
    ));
    expect(restored.events, isEmpty);
    expect(restored.notes, isEmpty);
    expect(restored.merit, isEmpty);
    expect(restored.reminders.holidayEnabled, isFalse);
  });

  test('corrupt JSON fails with a clear error, not a crash', () {
    expect(
      () => BackupService.parseBackup('{not json at all'),
      throwsA(
        isA<BackupException>().having(
          (e) => e.message,
          'message',
          contains('not a valid backup'),
        ),
      ),
    );
    expect(
      () => BackupService.parseBackup(''),
      throwsA(isA<BackupException>()),
    );
  });

  test('foreign JSON (right shape, wrong app) is rejected clearly', () {
    final foreign = jsonEncode(<String, dynamic>{
      'format': 'some-other-app-backup',
      'version': 1,
      'data': <String, dynamic>{},
    });
    expect(
      () => BackupService.parseBackup(foreign),
      throwsA(
        isA<BackupException>().having(
          (e) => e.message,
          'message',
          contains('not an AIO Myanmar Calendar backup'),
        ),
      ),
    );
  });

  test('backup from a newer app version is rejected, not misread', () {
    final newer = jsonEncode(<String, dynamic>{
      'format': kBackupFormat,
      'version': kBackupVersion + 5,
      'data': <String, dynamic>{},
    });
    expect(
      () => BackupService.parseBackup(newer),
      throwsA(
        isA<BackupException>().having(
          (e) => e.message,
          'message',
          contains('newer version'),
        ),
      ),
    );
  });

  test('missing data section is rejected', () {
    final broken = jsonEncode(<String, dynamic>{
      'format': kBackupFormat,
      'version': 1,
    });
    expect(
      () => BackupService.parseBackup(broken),
      throwsA(isA<BackupException>()),
    );
  });

  test('one broken entry is skipped, the rest still restore', () {
    final doc =
        jsonDecode(buildJson()) as Map<String, dynamic>;
    final data = doc['data'] as Map<String, dynamic>;
    final events = (data['events'] as List).toList()
      ..add('this is not an event');
    data['events'] = events;
    final restored = BackupService.parseBackup(jsonEncode(doc));
    expect(restored.events.length, 2);
    expect(restored.skippedEntries, 1);
  });
}
