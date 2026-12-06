import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/merit_entry.dart';
import '../services/merit_service.dart';
import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../widgets/glass_card.dart';
import '../utils/date_utils.dart';
import 'meditation_screen.dart';

/// Merit diary: local-only log of donations, precepts and meditation.
/// List + add/edit/delete, with a monthly summary header.
class MeritScreen extends StatefulWidget {
  const MeritScreen({super.key});

  @override
  State<MeritScreen> createState() => _MeritScreenState();
}

class _MeritScreenState extends State<MeritScreen> {
  final _service = const MeritService();
  List<MeritEntry> _entries = [];
  MeritMonthSummary? _summary;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final now = DateTime.now();
    final entries = await _service.loadAll();
    final summary = await _service.monthlySummary(now.year, now.month);
    if (!mounted) return;
    setState(() {
      _entries = entries;
      _summary = summary;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = themeById(settings.themeId);
    final my = settings.isMyanmar;
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: Text(my ? 'ကုသိုလ် မှတ်တမ်း' : 'Merit diary')),
      body: _loading
          ? const GlassLoading()
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                GlassCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    leading: const Icon(Icons.self_improvement),
                    title: Text(
                      my ? 'တရားထိုင်ချိန်' : 'Meditation timer',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      my
                          ? 'ကြာချိန် ရွေးပြီး တရားထိုင်ပါ — ပြီးဆုံးပါက ကုသိုလ် မှတ်တမ်းတွင် သိမ်းမည်'
                          : 'Pick a duration and meditate — minutes are saved when it finishes',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const MeditationScreen(),
                      ),
                    ),
                  ),
                ),
                if (_summary != null)
                  GlassCard(
                    color: theme.primary,
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            my
                                ? '${now.year} — ${_monthName(now.month, my)}'
                                : '${_monthName(now.month, my)} ${now.year}',
                            // Contrast pass: the summary card sits on the
                            // theme primary, which is dark red/purple/
                            // green on several palettes — hardcoded dark
                            // text was unreadable there. textOn picks
                            // dark-on-light / white-on-dark per palette.
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: textOn(theme.primary),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            my
                                ? 'မှတ်တမ်း ${_summary!.entries} ခု | လှူဒါန်းငွေ ${_summary!.totalDonation.toStringAsFixed(0)} ကျပ် | တရားထိုင်ချိန် ${_summary!.totalMeditationMinutes} မိနစ် | သီလစောင့်ရက် ${_summary!.preceptDays} ရက်'
                                : '${_summary!.entries} entries | Donated ${_summary!.totalDonation.toStringAsFixed(0)} Ks | Meditation ${_summary!.totalMeditationMinutes} min | Precept days ${_summary!.preceptDays}',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: textOn(theme.primary),
                            ),
                          ),
                        ],
                      ),
                  ),
                const SizedBox(height: 8),
                if (_entries.isEmpty)
                  GlassEmptyState(
                    icon: Icons.volunteer_activism,
                    text: my ? 'မှတ်တမ်း မရှိသေးပါ' : 'No entries yet',
                  ),
                for (final e in _entries)
                  Dismissible(
                    key: ValueKey(e.id),
                    background: Container(color: Colors.red),
                    onDismissed: (_) async {
                      await _service.delete(e.id);
                      _reload();
                    },
                    child: GlassCard(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: theme.accent,
                          child: Text(
                            '${e.date.day}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: textOn(theme.accent),
                            ),
                          ),
                        ),
                        title: Text(
                          e.note.isEmpty ? (my ? 'ကုသိုလ်' : 'Merit') : e.note,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${formatWestern(e.date)}'
                          '${e.donationAmount > 0 ? ' | ${e.donationAmount.toStringAsFixed(0)} Ks' : ''}'
                          '${e.fivePrecepts ? (my ? ' | ၅ ပါး' : ' | 5 precepts') : ''}'
                          '${e.eightPrecepts ? (my ? ' | ၈ ပါး' : ' | 8 precepts') : ''}'
                          '${e.meditationMinutes > 0 ? ' | ${e.meditationMinutes} min' : ''}',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: theme.onSurface.withValues(alpha: 0.85),
                          ),
                        ),
                        onTap: () => _editEntry(context, e),
                      ),
                    ),
                  ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: theme.accent,
        onPressed: () => _editEntry(context, null),
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _editEntry(BuildContext context, MeritEntry? existing) async {
    final settings = context.read<AppSettings>();
    final my = settings.isMyanmar;
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    final amountCtrl = TextEditingController(
      text: existing != null && existing.donationAmount > 0
          ? existing.donationAmount.toStringAsFixed(0)
          : '',
    );
    final minutesCtrl = TextEditingController(
      text: existing != null && existing.meditationMinutes > 0
          ? '${existing.meditationMinutes}'
          : '',
    );
    var date = existing?.date ?? DateTime.now();
    var five = existing?.fivePrecepts ?? false;
    var eight = existing?.eightPrecepts ?? false;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => GlassAlertDialog(
          title: Text(existing == null
              ? (my ? 'ကုသိုလ် အသစ်' : 'New merit entry')
              : (my ? 'ပြင်ဆင်ရန်' : 'Edit entry')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    my ? 'ရက်စွဲ' : 'Date',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    formatWestern(date),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final p = await showDatePicker(
                      context: ctx,
                      initialDate: date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (p != null) setD(() => date = p);
                  },
                ),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: my ? 'လှူဒါန်းငွေ (ကျပ်)' : 'Donation (Ks)',
                  ),
                ),
                TextField(
                  controller: minutesCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: my ? 'တရားထိုင်ချိန် (မိနစ်)' : 'Meditation (minutes)',
                  ),
                ),
                TextField(
                  controller: noteCtrl,
                  decoration: InputDecoration(
                    labelText: my ? 'မှတ်ချက်' : 'Note',
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(my ? '၅ ပါး သီလ စောင့်ထိန်းသည်' : 'Kept 5 precepts'),
                  value: five,
                  onChanged: (v) => setD(() => five = v ?? false),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(my ? '၈ ပါး သီလ စောင့်ထိန်းသည်' : 'Kept 8 precepts'),
                  value: eight,
                  onChanged: (v) => setD(() => eight = v ?? false),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(my ? 'မလုပ်တော့' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(my ? 'သိမ်းမည်' : 'Save'),
            ),
          ],
        ),
      ),
    );
    if (saved != true) return;
    final entry = (existing ??
            MeritEntry(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              date: date,
            ))
        .copyWith(
      date: MeritEntry.dayOnly(date),
      donationAmount: double.tryParse(amountCtrl.text.trim()) ?? 0,
      meditationMinutes: int.tryParse(minutesCtrl.text.trim()) ?? 0,
      note: noteCtrl.text.trim(),
      fivePrecepts: five,
      eightPrecepts: eight,
    );
    if (existing == null) {
      await _service.add(entry);
    } else {
      await _service.update(entry);
    }
    _reload();
  }

  String _monthName(int m, bool my) {
    const en = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    const myNames = [
      'ဇန်နဝါရီ', 'ဖေဖော်ဝါရီ', 'မတ်', 'ဧပြီ', 'မေ', 'ဇွန်',
      'ဇူလိုင်', 'သြဂုတ်', 'စက်တင်ဘာ', 'အောက်တိုဘာ', 'နိုဝင်ဘာ', 'ဒီဇင်ဘာ',
    ];
    return my ? myNames[m - 1] : en[m - 1];
  }
}
