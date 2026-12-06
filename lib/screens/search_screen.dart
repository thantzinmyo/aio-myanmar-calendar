// Search the user's own entries: events, day notes, merit diary.
//
// Substring match (Myanmar has no case). Each result carries a type
// badge, the date (Myanmar + English) and the matched text as a
// snippet; tapping a result opens Day Detail for that date.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/calendar_service.dart';
import '../services/search_service.dart';
import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../widgets/glass_card.dart';
import 'day_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final SearchService _service = const SearchService();
  List<SearchResult> _results = <SearchResult>[];
  bool _searched = false;
  bool _loading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _runSearch(String query) async {
    final String q = query.trim();
    if (q.isEmpty) {
      if (mounted) {
        setState(() {
          _results = <SearchResult>[];
          _searched = false;
          _loading = false;
        });
      }
      return;
    }
    setState(() => _loading = true);
    final List<SearchResult> results = await _service.search(q);
    if (!mounted) return;
    // Ignore a stale result when the query changed while loading.
    if (_controller.text.trim() != q) return;
    setState(() {
      _results = results;
      _searched = true;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = themeById(settings.themeId);
    final my = settings.isMyanmar;
    return Scaffold(
      appBar: AppBar(
        title: Text(my ? 'ရှာဖွေရန်' : 'Search'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              key: const ValueKey('search_field'),
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: my
                    ? 'Event, မှတ်စု, ကုသိုလ် ရှာပါ...'
                    : 'Search events, notes, merit...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        tooltip: my ? 'ရှင်းလင်းရန်' : 'Clear',
                        onPressed: () {
                          _controller.clear();
                          _runSearch('');
                        },
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onChanged: (value) {
                // Refresh the clear button as the text changes.
                setState(() {});
                _runSearch(value);
              },
              onSubmitted: _runSearch,
            ),
          ),
          if (_loading) ...[
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
          ] else if (!_searched) ...[
            Expanded(
              child: GlassEmptyState(
                icon: Icons.search,
                text: my
                    ? 'Event, မှတ်စု, ကုသိုလ် မှတ်တမ်း၊ ပိတ်ရက်တွေထဲက ရှာနိုင်ပါတယ် — ဥပမာ "ဆွမ်း"'
                    : 'Search across your events, notes, merit diary and holidays — e.g. "alms".',
              ),
            ),
          ] else if (_results.isEmpty) ...[
            Expanded(
              child: GlassEmptyState(
                icon: Icons.search_off,
                text: my
                    ? 'မတွေ့ပါ — တခြား စကားလုံး စမ်းကြည့်ပါ'
                    : 'No matches — try another word',
              ),
            ),
          ] else ...[
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                itemCount: _results.length,
                itemBuilder: (context, index) {
                  return _resultRow(
                    context,
                    theme,
                    my,
                    _results[index],
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _resultRow(
    BuildContext context,
    CalendarTheme theme,
    bool my,
    SearchResult result,
  ) {
    final String badge;
    final IconData badgeIcon;
    switch (result.type) {
      case SearchResultType.event:
        badge = my ? 'အဖြစ်အပျက်' : 'Event';
        badgeIcon = Icons.event;
      case SearchResultType.note:
        badge = my ? 'မှတ်စု' : 'Note';
        badgeIcon = Icons.note_alt;
      case SearchResultType.merit:
        badge = my ? 'ကုသိုလ်' : 'Merit';
        badgeIcon = Icons.volunteer_activism;
      case SearchResultType.holiday:
        badge = my ? 'ပိတ်ရက်' : 'Holiday';
        badgeIcon = Icons.celebration;
    }
    final MyanmarDay day = CalendarService.dayFor(result.date);
    final String myanmarDate = day.formattedMyanmar.isNotEmpty
        ? day.formattedMyanmar
        : '${day.myanmarYear} ${myanmarMonthNamesMy[day.myanmarMonth - 1]} ${day.myanmarDay} ရက်';
    final String englishDate =
        '${result.date.day}/${result.date.month}/${result.date.year}';
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => DayDetailScreen(date: result.date),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Chip(
              label: Text(
                badge,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              avatar: Icon(badgeIcon, size: 16),
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$myanmarDate | $englishDate',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: theme.accentText,
                    ),
                  ),
                  // The snippet is the matched text; when the match
                  // was the title itself, showing it twice is redundant.
                  if (result.snippet.isNotEmpty &&
                      result.snippet != result.title) ...[
                    const SizedBox(height: 4),
                    Text(
                      result.snippet,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: theme.onSurface.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 20),
          ],
        ),
      ),
    );
  }
}
