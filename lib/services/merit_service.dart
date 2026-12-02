// Merit diary storage (SharedPreferences JSON list) — local only.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/merit_entry.dart';

const String kMeritStorageKey = 'aio_calendar_merit_v1';

class MeritService {
  const MeritService();

  Future<List<MeritEntry>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(kMeritStorageKey);
    if (raw == null || raw.isEmpty) return <MeritEntry>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <MeritEntry>[];
      final entries = decoded
          .whereType<Map<String, dynamic>>()
          .map(MeritEntry.fromJson)
          .toList();
      entries.sort((a, b) => b.date.compareTo(a.date));
      return entries;
    } catch (_) {
      return <MeritEntry>[];
    }
  }

  Future<void> saveAll(List<MeritEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      kMeritStorageKey,
      jsonEncode(entries.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> add(MeritEntry entry) async {
    final entries = await loadAll();
    entries.removeWhere((e) => e.id == entry.id);
    entries.add(entry);
    await saveAll(entries);
  }

  Future<void> update(MeritEntry entry) async {
    final entries = await loadAll();
    final i = entries.indexWhere((e) => e.id == entry.id);
    if (i >= 0) {
      entries[i] = entry;
    } else {
      entries.add(entry);
    }
    await saveAll(entries);
  }

  Future<void> delete(String id) async {
    final entries = await loadAll();
    entries.removeWhere((e) => e.id == id);
    await saveAll(entries);
  }

  /// Entries in a western month, newest first.
  Future<List<MeritEntry>> entriesInMonth(int year, int month) async {
    final all = await loadAll();
    return all
        .where((e) => e.date.year == year && e.date.month == month)
        .toList();
  }

  /// Monthly totals for the summary header.
  Future<MeritMonthSummary> monthlySummary(int year, int month) async {
    final entries = await entriesInMonth(year, month);
    var donation = 0.0;
    var meditation = 0;
    var preceptDays = 0;
    for (final e in entries) {
      donation += e.donationAmount;
      meditation += e.meditationMinutes;
      if (e.fivePrecepts || e.eightPrecepts) preceptDays++;
    }
    return MeritMonthSummary(
      entries: entries.length,
      totalDonation: donation,
      totalMeditationMinutes: meditation,
      preceptDays: preceptDays,
    );
  }
}
