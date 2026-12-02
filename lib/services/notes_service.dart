// Per-day notes storage (SharedPreferences JSON list) — local only.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/day_note.dart';

const String kNotesStorageKey = 'aio_calendar_notes_v1';

class NotesService {
  const NotesService();

  Future<List<DayNote>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(kNotesStorageKey);
    if (raw == null || raw.isEmpty) return <DayNote>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <DayNote>[];
      final notes = decoded
          .whereType<Map<String, dynamic>>()
          .map(DayNote.fromJson)
          .toList();
      notes.sort((a, b) => b.date.compareTo(a.date));
      return notes;
    } catch (_) {
      return <DayNote>[];
    }
  }

  Future<void> saveAll(List<DayNote> notes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      kNotesStorageKey,
      jsonEncode(notes.map((n) => n.toJson()).toList()),
    );
  }

  /// The note for a calendar day, or null.
  Future<DayNote?> noteFor(DateTime day) async {
    final d = DayNote.dayOnly(day);
    final notes = await loadAll();
    for (final n in notes) {
      if (DayNote.dayOnly(n.date) == d) return n;
    }
    return null;
  }

  /// Upsert: one note per day (replaces the note for that day).
  Future<void> saveNote(DayNote note) async {
    final notes = await loadAll();
    final d = DayNote.dayOnly(note.date);
    notes.removeWhere((n) => DayNote.dayOnly(n.date) == d);
    notes.add(note.copyWith(updatedAt: DateTime.now()));
    await saveAll(notes);
  }

  Future<void> delete(String id) async {
    final notes = await loadAll();
    notes.removeWhere((n) => n.id == id);
    await saveAll(notes);
  }

  Future<void> deleteForDay(DateTime day) async {
    final notes = await loadAll();
    final d = DayNote.dayOnly(day);
    notes.removeWhere((n) => DayNote.dayOnly(n.date) == d);
    await saveAll(notes);
  }

  /// Days (day-only) that have a note — used for calendar dots.
  Future<Set<DateTime>> datesWithNotes() async {
    final notes = await loadAll();
    return notes.map((n) => DayNote.dayOnly(n.date)).toSet();
  }
}
