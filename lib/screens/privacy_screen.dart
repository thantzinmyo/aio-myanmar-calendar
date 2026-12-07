import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/backup_service.dart';
import '../services/event_service.dart';
import '../services/merit_service.dart';
import '../services/notes_service.dart';
import '../services/notification_service.dart';
import '../services/people_service.dart';
import '../services/settings_service.dart';
import '../widgets/glass_card.dart';

/// Privacy & Data (reference: the mCal Settings "Privacy & Data"
/// section): what is stored, where it lives, backup/restore and
/// delete-all. Everything is local — no account, no server, nothing
/// leaves the phone. The .json backup covers events, notes, merit
/// entries, people and settings.
class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  int _events = 0;
  int _notes = 0;
  int _merit = 0;
  int _people = 0;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  Future<void> _loadCounts() async {
    final events = await const EventService().loadAll();
    final notes = await const NotesService().loadAll();
    final merit = await const MeritService().loadAll();
    final people = await const PeopleService().loadAll();
    if (!mounted) return;
    setState(() {
      _events = events.length;
      _notes = notes.length;
      _merit = merit.length;
      _people = people.length;
      _loading = false;
    });
  }

  void _snack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _exportBackup(AppSettings settings) async {
    setState(() => _busy = true);
    try {
      await const BackupService().exportBackup(
        eventService: const EventService(),
        notesService: const NotesService(),
        meritService: const MeritService(),
        peopleService: const PeopleService(),
        settings: settings,
      );
      if (!mounted) return;
      _snack(
        settings.isMyanmar
            ? (kIsWeb
                  ? 'Backup ဖိုင် ဒေါင်းလုဒ်လုပ်ပြီးပါပြီ'
                  : 'Backup ဖိုင်ကို မျှဝေရန် အဆင်သင့်ဖြစ်ပါပြီ')
            : (kIsWeb ? 'Backup downloaded' : 'Backup file ready to share'),
      );
    } catch (e) {
      if (!mounted) return;
      _snack(
        settings.isMyanmar
            ? 'Backup ထုတ်၍ မရပါ: $e'
            : 'Could not create the backup: $e',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importBackup(AppSettings settings) async {
    setState(() => _busy = true);
    try {
      final summary = await const BackupService().importBackup(
        eventService: const EventService(),
        notesService: const NotesService(),
        meritService: const MeritService(),
        peopleService: const PeopleService(),
        settings: settings,
      );
      if (!mounted) return;
      if (summary == null) return; // user cancelled the picker
      // A restore may have replaced the reminder settings — re-schedule
      // so the alarms match what is stored now (as Settings used to do).
      await ReminderScheduler.rescheduleFromSettings(settings);
      _snack(
        settings.isMyanmar
            ? 'ပြန်သွင်းပြီးပါပြီ — အဖြစ်အပျက် ${summary.events} ခု, '
                  'မှတ်စု ${summary.notes} ခု, ကုသိုလ် ${summary.merit} ခု, '
                  'လူ ${summary.people} ဦး'
                  '${summary.skipped > 0 ? ' (ပျက်နေသော ${summary.skipped} ခု ကျော်သွားသည်)' : ''}'
            : 'Restored — ${summary.events} events, ${summary.notes} notes, '
                  '${summary.merit} merit entries, ${summary.people} people'
                  '${summary.skipped > 0 ? ' (${summary.skipped} broken entries skipped)' : ''}',
      );
      await _loadCounts();
    } on BackupException catch (e) {
      if (!mounted) return;
      _snack(e.message);
    } catch (e) {
      if (!mounted) return;
      _snack(
        settings.isMyanmar
            ? 'Backup ပြန်သွင်း၍ မရပါ: $e'
            : 'Could not restore the backup: $e',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmDeleteAll(AppSettings settings) async {
    final my = settings.isMyanmar;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(my ? 'ဒေတာ အားလုံး ဖျက်မလား?' : 'Delete all data?'),
        content: Text(
          my
              ? 'အဖြစ်အပျက်၊ မှတ်စု၊ ကုသိုလ် မှတ်တမ်း နှင့် လူများ အားလုံး ဖျက်မည်။ ဤလုပ်ဆောင်ချက်ကို ပြန်ပြင်၍ မရပါ။ Backup ထုတ်ထားခြင်း ရှိမရှိ အရင် စစ်ဆေးပါ။'
              : 'This deletes all events, notes, merit entries and people. It cannot be undone — check you have a backup first.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(my ? 'မလုပ်တော့' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(my ? 'ဖျက်မည်' : 'Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    await const EventService().saveAll([]);
    await const NotesService().saveAll([]);
    await const MeritService().saveAll([]);
    await const PeopleService().saveAll([]);
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(my ? 'ဒေတာ အားလုံး ဖျက်ပြီးပါပြီ' : 'All data deleted');
    await _loadCounts();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    final my = settings.isMyanmar;
    return Scaffold(
      appBar: AppBar(
        title: Text(my ? 'ကိုယ်ရေးကိုယ်တာ နှင့် ဒေတာ' : 'Privacy & Data'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.lock, color: theme.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        my
                            ? 'သင့်ဒေတာ သင့်ဖုန်းထဲမှာပဲ ရှိသည်'
                            : 'Your data stays on your phone',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  my
                      ? 'အကောင့် မလိုပါ၊ ဆာဗာ မရှိပါ — အဖြစ်အပျက်၊ မှတ်စု၊ ကုသိုလ် မှတ်တမ်း နှင့် လူများ အားလုံး ဤဖုန်းထဲမှာပဲ သိမ်းထားသည်။ အပြင်ကို ဘာမှ မပို့ပါ။'
                      : 'No account, no server — your events, notes, merit diary and people all live on this phone only. Nothing is sent anywhere.',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: theme.onSurface.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GlassCard(
            child: _loading
                ? const GlassLoading()
                : Column(
                    children: [
                      _countRow(my ? 'အဖြစ်အပျက်များ' : 'Events', _events),
                      _countRow(my ? 'မှတ်စုများ' : 'Notes', _notes),
                      _countRow(
                        my ? 'ကုသိုလ် မှတ်တမ်းများ' : 'Merit entries',
                        _merit,
                      ),
                      _countRow(my ? 'လူများ' : 'People', _people),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          GlassCard(
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(my ? 'အသုံးပြုမှု စာရင်း' : 'Usage statistics'),
                  subtitle: Text(
                    my
                        ? 'ပိတ်ထားသည် (မူလ) — ဖွင့်လျှင်လည်း သင့်ဖုန်းထဲမှာပဲ သိမ်းသည်'
                        : 'Off by default — even when on, it stays on your phone',
                  ),
                  value: settings.usageStats,
                  onChanged: settings.setUsageStats,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(my ? 'အမှားအစီရင်ခံစာ' : 'Crash reports'),
                  subtitle: Text(
                    my
                        ? 'ပိတ်ထားသည် (မူလ) — ဖွင့်လျှင်လည်း သင့်ဖုန်းထဲမှာပဲ သိမ်းသည်'
                        : 'Off by default — even when on, it stays on your phone',
                  ),
                  value: settings.crashReports,
                  onChanged: settings.setCrashReports,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GlassCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: _busy
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.backup),
                  title: Text(my ? 'Backup ထုတ်ရန်' : 'Back up my data'),
                  subtitle: Text(
                    my
                        ? 'အဖြစ်အပျက်၊ မှတ်စု၊ ကုသိုလ် မှတ်တမ်း၊ လူများ အားလုံးကို .json ဖိုင်တစ်ဖိုင်အဖြစ် သိမ်းမည်'
                        : 'Saves your events, notes, merit diary and people as one .json file',
                  ),
                  onTap: _busy ? null : () => _exportBackup(settings),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.restore),
                  title: Text(
                    my ? 'Backup ပြန်သွင်းရန်' : 'Restore from backup',
                  ),
                  subtitle: Text(
                    my
                        ? 'ထုတ်ထားသော .json ဖိုင်ကို ရွေးပြီး ယခု ဒေတာအစား ပြန်သွင်းမည်'
                        : 'Pick an exported .json file — it replaces your current data',
                  ),
                  onTap: _busy ? null : () => _importBackup(settings),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.delete_forever, color: Colors.red),
                  title: Text(
                    my ? 'ဒေတာ အားလုံး ဖျက်ရန်' : 'Delete all data',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Colors.red,
                    ),
                  ),
                  subtitle: Text(
                    my
                        ? 'အဖြစ်အပျက်၊ မှတ်စု၊ ကုသိုလ် နှင့် လူများ အားလုံး — ပြန်ပြင်၍ မရပါ'
                        : 'All events, notes, merit entries and people — cannot be undone',
                  ),
                  onTap: _busy ? null : () => _confirmDeleteAll(settings),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _countRow(String label, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(
            '$count',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
