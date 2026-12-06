// Search across the user's own entries: events, day notes, merit diary.
//
// Pure substring matching (Myanmar has no case, so plain substring is
// enough). The matching itself is pure — [matchSearch] takes the three
// lists and the query, so it is unit-testable without SharedPreferences.
// [SearchService] loads the three stores and matches in memory. No new
// storage, no new dependencies.

import '../data/holidays.dart';
import '../models/calendar_event.dart';
import '../models/day_note.dart';
import '../models/merit_entry.dart';
import 'event_service.dart';
import 'merit_service.dart';
import 'notes_service.dart';

/// What kind of entry a search result came from.
enum SearchResultType { event, note, merit, holiday }

/// One search hit: the entry's type, its calendar day, a headline and
/// the matched text as a snippet. Tapping it opens Day Detail for [date].
class SearchResult {
  final SearchResultType type;
  final DateTime date; // day only
  final String title;
  final String snippet;

  const SearchResult({
    required this.type,
    required this.date,
    required this.title,
    required this.snippet,
  });
}

String _truncate(String text, int maxLength) {
  final String t = text.trim();
  if (t.length <= maxLength) return t;
  // Note: no '…' (U+2026) anywhere here — Padauk has no ellipsis
  // glyph, so it renders as a tofu box; '...' is used instead.
  return '${t.substring(0, maxLength).trimRight()}...';
}

/// Searchable text for a merit entry: its note plus a plain-language
/// summary of the rest, so "အလှူ" or "သီလ" also finds entries whose
/// note is empty.
String meritSearchText(MeritEntry entry) {
  final List<String> parts = <String>[];
  if (entry.note.trim().isNotEmpty) parts.add(entry.note.trim());
  if (entry.donationAmount > 0) {
    parts.add('အလှူ ${entry.donationAmount.toStringAsFixed(entry.donationAmount.truncateToDouble() == entry.donationAmount ? 0 : 2)} ကျပ်');
  }
  if (entry.fivePrecepts) parts.add('၅ပါး သီလ');
  if (entry.eightPrecepts) parts.add('၈ပါး သီလ');
  if (entry.meditationMinutes > 0) {
    parts.add('တရားထိုင် ${entry.meditationMinutes} မိနစ်');
  }
  return parts.join(' | ');
}

/// Pure matcher: search [query] (substring) across [events], [notes]
/// and [merits]. Empty/blank query returns no results. Results are
/// newest first by calendar day.
List<SearchResult> matchSearch({
  required List<CalendarEvent> events,
  required List<DayNote> notes,
  required List<MeritEntry> merits,
  List<Holiday> holidays = const [],
  DateTime? now,
  required String query,
}) {
  final String q = query.trim();
  if (q.isEmpty) return <SearchResult>[];
  final List<SearchResult> results = <SearchResult>[];

  for (final CalendarEvent event in events) {
    String? snippet;
    if (event.title.contains(q)) {
      snippet = event.title;
    } else if (event.notes != null && event.notes!.contains(q)) {
      snippet = event.notes;
    } else if (event.location != null && event.location!.contains(q)) {
      snippet = event.location;
    } else {
      for (final String tag in event.tags) {
        if (tag.contains(q)) {
          snippet = tag;
          break;
        }
      }
    }
    if (snippet != null) {
      final DateTime d = event.start;
      results.add(SearchResult(
        type: SearchResultType.event,
        date: DateTime(d.year, d.month, d.day),
        title: event.title,
        snippet: _truncate(snippet, 100),
      ));
    }
  }

  for (final DayNote note in notes) {
    if (!note.text.contains(q)) continue;
    final String firstLine = note.text.trim().split('\n').first;
    results.add(SearchResult(
      type: SearchResultType.note,
      date: DayNote.dayOnly(note.date),
      title: _truncate(firstLine, 60),
      snippet: _truncate(note.text, 100),
    ));
  }

  for (final MeritEntry entry in merits) {
    final String searchable = meritSearchText(entry);
    if (!searchable.contains(q)) continue;
    final String firstLine = entry.note.trim().isNotEmpty
        ? entry.note.trim().split('\n').first
        : 'ကုသိုလ် မှတ်တမ်း';
    results.add(SearchResult(
      type: SearchResultType.merit,
      date: MeritEntry.dayOnly(entry.date),
      title: _truncate(firstLine, 60),
      snippet: _truncate(searchable, 100),
    ));
  }

  // Holidays: match the Burmese name (substring) or the English name
  // (case-insensitive). Variable-date holidays are skipped — they have
  // no fixed date to open, and pointing at today would be a fake date.
  final reference = now ?? DateTime.now();
  final qLower = q.toLowerCase();
  for (final Holiday h in holidays) {
    if (h.isVariableDate) continue;
    if (!h.nameMy.contains(q) &&
        !h.nameEn.toLowerCase().contains(qLower)) {
      continue;
    }
    final next = holidayNextDate(h, reference);
    if (next == null) continue;
    results.add(SearchResult(
      type: SearchResultType.holiday,
      date: next,
      title: h.nameMy,
      snippet: h.nameEn,
    ));
  }

  // Newest first; same-day hits keep event < note < merit order.
  results.sort((SearchResult a, SearchResult b) {
    final int byDate = b.date.compareTo(a.date);
    if (byDate != 0) return byDate;
    return a.type.index.compareTo(b.type.index);
  });
  return results;
}

/// Loads the three stores and searches them.
class SearchService {
  const SearchService();

  Future<List<SearchResult>> search(String query) async {
    final String q = query.trim();
    if (q.isEmpty) return <SearchResult>[];
    final List<CalendarEvent> events = await const EventService().loadAll();
    final List<DayNote> notes = await const NotesService().loadAll();
    final List<MeritEntry> merits = await const MeritService().loadAll();
    return matchSearch(
      events: events,
      notes: notes,
      merits: merits,
      holidays: allHolidays,
      now: DateTime.now(),
      query: q,
    );
  }
}
