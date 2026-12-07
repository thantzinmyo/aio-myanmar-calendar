// Backup & restore: one JSON file holding the user's own data —
// events, day notes, merit entries and reminder settings.
// Everything stays on the device: export shares a file the user
// chooses where to keep, import reads a file the user picks.
// No account, no server, nothing is uploaded anywhere.
//
// Platform split: on Android the export is written to a temp file
// and opened in the system share sheet; on web it triggers a
// browser download instead (see `platform_file.dart` — the export
// never touches `dart:io`, so the web build compiles). Import uses
// `file_picker`, which returns bytes on web, so it works unchanged.

import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../models/calendar_event.dart';
import '../models/day_note.dart';
import '../models/merit_entry.dart';
import 'event_service.dart';
import 'merit_service.dart';
import 'notes_service.dart';
import 'people_service.dart';
import 'platform_file.dart';
import 'settings_service.dart';

/// Identifies a genuine AIO Myanmar Calendar backup file.
const String kBackupFormat = 'aio-myanmar-calendar-backup';

/// Backup file format version. Bump only when the layout changes.
const int kBackupVersion = 1;

/// App id stamped into every backup file.
const String kBackupAppId = 'com.aiohub.psm.calendar';

/// Thrown when a picked file is not a usable backup. [message] is
/// shown to the user as-is, so keep it plain and specific.
class BackupException implements Exception {
  final String message;
  const BackupException(this.message);

  @override
  String toString() => message;
}

/// What one backup file holds, after validation.
class BackupData {
  final List<CalendarEvent> events;
  final List<DayNote> notes;
  final List<MeritEntry> merit;

  /// People (birthdays) — added in v1.3.0. Old backups have no
  /// `people` key and parse to an empty list.
  final List<Person> people;
  final BackupReminders reminders;

  /// Entries that were present but too broken to read (skipped).
  final int skippedEntries;

  const BackupData({
    required this.events,
    required this.notes,
    required this.merit,
    this.people = const <Person>[],
    required this.reminders,
    this.skippedEntries = 0,
  });
}

/// Reminder settings carried inside a backup.
class BackupReminders {
  final bool holidayEnabled;
  final int holidayHour;
  final int holidayMinute;
  final bool sabbathEnabled;
  final int sabbathHour;
  final int sabbathMinute;
  final bool moonEnabled;

  const BackupReminders({
    this.holidayEnabled = false,
    this.holidayHour = 7,
    this.holidayMinute = 0,
    this.sabbathEnabled = false,
    this.sabbathHour = 7,
    this.sabbathMinute = 0,
    this.moonEnabled = false,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
    'holidayEnabled': holidayEnabled,
    'holidayHour': holidayHour,
    'holidayMinute': holidayMinute,
    'sabbathEnabled': sabbathEnabled,
    'sabbathHour': sabbathHour,
    'sabbathMinute': sabbathMinute,
    'moonEnabled': moonEnabled,
  };

  factory BackupReminders.fromJson(Map<String, dynamic> json) {
    int hour(Object? v, int fallback) {
      final n = v is int ? v : int.tryParse('$v');
      if (n == null) return fallback;
      return n.clamp(0, 23);
    }

    int minute(Object? v, int fallback) {
      final n = v is int ? v : int.tryParse('$v');
      if (n == null) return fallback;
      return n.clamp(0, 59);
    }

    return BackupReminders(
      holidayEnabled: json['holidayEnabled'] == true,
      holidayHour: hour(json['holidayHour'], 7),
      holidayMinute: minute(json['holidayMinute'], 0),
      sabbathEnabled: json['sabbathEnabled'] == true,
      sabbathHour: hour(json['sabbathHour'], 7),
      sabbathMinute: minute(json['sabbathMinute'], 0),
      moonEnabled: json['moonEnabled'] == true,
    );
  }
}

/// How many records an import restored.
class BackupImportSummary {
  final int events;
  final int notes;
  final int merit;
  final int people;
  final int skipped;

  const BackupImportSummary({
    required this.events,
    required this.notes,
    required this.merit,
    this.people = 0,
    this.skipped = 0,
  });
}

class BackupService {
  const BackupService();

  // ------------------------------------------------------------------
  // Pure build / parse — no I/O, covered by unit tests.
  // ------------------------------------------------------------------

  /// Builds the backup document from already-loaded data.
  static Map<String, dynamic> buildBackupJson({
    required List<CalendarEvent> events,
    required List<DayNote> notes,
    required List<MeritEntry> merit,
    List<Person> people = const <Person>[],
    required BackupReminders reminders,
    DateTime? exportedAt,
  }) {
    return <String, dynamic>{
      'format': kBackupFormat,
      'version': kBackupVersion,
      'app': kBackupAppId,
      'exportedAt': (exportedAt ?? DateTime.now()).toIso8601String(),
      'data': <String, dynamic>{
        'events': events.map((e) => e.toJson()).toList(),
        'notes': notes.map((n) => n.toJson()).toList(),
        'merit': merit.map((e) => e.toJson()).toList(),
        'people': people.map((p) => p.toJson()).toList(),
        'reminders': reminders.toJson(),
      },
    };
  }

  /// Validates raw backup file text and returns the parsed data.
  /// Throws [BackupException] with a user-readable reason when the
  /// file is corrupt, foreign, or from an unsupported version.
  static BackupData parseBackup(String raw) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      throw const BackupException(
        'This file is not a valid backup — it could not be read as JSON. '
        'Please pick the .json file exported from AIO Myanmar Calendar.',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const BackupException(
        'This file is not an AIO Myanmar Calendar backup.',
      );
    }
    if (decoded['format'] != kBackupFormat) {
      throw const BackupException(
        'This file is not an AIO Myanmar Calendar backup. '
        'Only backup files exported from this app can be restored.',
      );
    }
    final version = decoded['version'];
    final versionNumber = version is int ? version : int.tryParse('$version');
    if (versionNumber == null) {
      throw const BackupException(
        'This backup file has no version number, so it cannot be restored.',
      );
    }
    if (versionNumber > kBackupVersion) {
      throw BackupException(
        'This backup was made by a newer version of the app '
        '(version $versionNumber). Please update the app first, '
        'then restore it.',
      );
    }
    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const BackupException(
        'This backup file is damaged — its data section is missing.',
      );
    }

    var skipped = 0;
    List<T> readList<T>(
      Object? rawList,
      T Function(Map<String, dynamic>) fromJson,
    ) {
      if (rawList is! List) return <T>[];
      final out = <T>[];
      for (final item in rawList) {
        if (item is! Map<String, dynamic>) {
          skipped++;
          continue;
        }
        try {
          out.add(fromJson(item));
        } catch (_) {
          skipped++;
        }
      }
      return out;
    }

    final reminders = data['reminders'] is Map<String, dynamic>
        ? BackupReminders.fromJson(data['reminders'] as Map<String, dynamic>)
        : const BackupReminders();

    return BackupData(
      events: readList<CalendarEvent>(data['events'], CalendarEvent.fromJson),
      notes: readList<DayNote>(data['notes'], DayNote.fromJson),
      merit: readList<MeritEntry>(data['merit'], MeritEntry.fromJson),
      people: readList<Person>(data['people'], Person.fromJson),
      reminders: reminders,
      skippedEntries: skipped,
    );
  }

  // ------------------------------------------------------------------
  // Export: gather data, write one JSON file, open the share sheet.
  // On web the file is downloaded in the browser instead (see
  // `platform_file.dart`); the JSON bytes are identical either way.
  // ------------------------------------------------------------------

  /// Exports everything to a .json file and opens the system share
  /// sheet so the user can save or send it (on web: downloads the
  /// file in the browser). Returns the file path that was shared
  /// (on web: the downloaded file name).
  Future<String> exportBackup({
    required EventService eventService,
    required NotesService notesService,
    required MeritService meritService,
    required PeopleService peopleService,
    required AppSettings settings,
  }) async {
    final events = await eventService.loadAll();
    final notes = await notesService.loadAll();
    final merit = await meritService.loadAll();
    final people = await peopleService.loadAll();
    final doc = buildBackupJson(
      events: events,
      notes: notes,
      merit: merit,
      people: people,
      reminders: BackupReminders(
        holidayEnabled: settings.holidayReminderEnabled,
        holidayHour: settings.holidayReminderHour,
        holidayMinute: settings.holidayReminderMinute,
        sabbathEnabled: settings.sabbathReminderEnabled,
        sabbathHour: settings.sabbathReminderHour,
        sabbathMinute: settings.sabbathReminderMinute,
        moonEnabled: settings.moonReminderEnabled,
      ),
    );
    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}-'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}';
    final filename = 'aio-myanmar-calendar-backup-$stamp.json';
    final path = await saveBytesToTempFile(
      Uint8List.fromList(
        utf8.encode(const JsonEncoder.withIndent('  ').convert(doc)),
      ),
      filename,
      mimeType: 'application/json',
    );
    await shareFile(
      path,
      text:
          'AIO Myanmar Calendar backup — '
          '${events.length} events, ${notes.length} notes, '
          '${merit.length} merit entries, ${people.length} people.',
    );
    return path;
  }

  // ------------------------------------------------------------------
  // Import: let the user pick a .json file, validate, restore.
  // Restoring REPLACES the current events, notes, merit entries and
  // people with the backup's contents; reminder settings are applied
  // too.
  // Callers should re-schedule reminders after a successful import.
  // ------------------------------------------------------------------

  /// Opens the file picker and restores the chosen backup.
  /// Returns null when the user cancels the picker.
  /// Throws [BackupException] when the picked file is unusable.
  Future<BackupImportSummary?> importBackup({
    required EventService eventService,
    required NotesService notesService,
    required MeritService meritService,
    required PeopleService peopleService,
    required AppSettings settings,
  }) async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (files.isEmpty) return null;
    final picked = files.first;
    final String raw;
    try {
      raw = utf8.decode(await picked.readAsBytes());
    } catch (_) {
      throw const BackupException(
        'The picked file could not be read. Please try again.',
      );
    }
    final data = parseBackup(raw);
    await eventService.saveAll(data.events);
    await notesService.saveAll(data.notes);
    await meritService.saveAll(data.merit);
    await peopleService.saveAll(data.people);
    final r = data.reminders;
    await settings.setHolidayReminder(r.holidayEnabled);
    await settings.setHolidayReminderTime(r.holidayHour, r.holidayMinute);
    await settings.setSabbathReminder(r.sabbathEnabled);
    await settings.setSabbathReminderTime(r.sabbathHour, r.sabbathMinute);
    await settings.setMoonReminder(r.moonEnabled);
    return BackupImportSummary(
      events: data.events.length,
      notes: data.notes.length,
      merit: data.merit.length,
      people: data.people.length,
      skipped: data.skippedEntries,
    );
  }
}
