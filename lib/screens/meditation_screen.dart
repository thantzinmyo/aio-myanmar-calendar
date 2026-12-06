import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/merit_entry.dart';
import '../services/merit_service.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../widgets/glass_card.dart';

/// Meditation timer (reference: the mCal merit features): pick a
/// duration, count down on screen, and on completion log the minutes
/// to the merit diary and fire a local notification. The countdown
/// runs while this screen stays open — if the app is closed the timer
/// stops (no background scheduling in this version).
class MeditationScreen extends StatefulWidget {
  const MeditationScreen({super.key});

  @override
  State<MeditationScreen> createState() => _MeditationScreenState();
}

class _MeditationScreenState extends State<MeditationScreen> {
  static const _durations = [5, 10, 15, 20, 30];
  int _minutes = 10;
  int _remaining = 0;
  bool _running = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _timer?.cancel();
    setState(() {
      _remaining = _minutes * 60;
      _running = true;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remaining <= 1) {
        _finish();
        return;
      }
      setState(() => _remaining -= 1);
    });
  }

  void _pause() {
    _timer?.cancel();
    setState(() => _running = false);
  }

  void _resume() {
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remaining <= 1) {
        _finish();
        return;
      }
      setState(() => _remaining -= 1);
    });
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _remaining = 0;
    });
  }

  Future<void> _finish() async {
    _timer?.cancel();
    final minutes = _minutes;
    if (!mounted) return;
    setState(() {
      _running = false;
      _remaining = 0;
    });
    await const MeritService().add(
      MeritEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        date: DateTime.now(),
        meditationMinutes: minutes,
        note: 'တရားထိုင်ခြင်း $minutes မိနစ်',
      ),
    );
    await NotificationService.showNow(
      id: 9001,
      title: 'တရားထိုင်ခြင်း ပြီးပါပြီ',
      body: '$minutes မိနစ် ပြီးပါပြီ — ကုသိုလ် မှတ်တမ်းတွင် သိမ်းဆည်းပြီးပါပြီ',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.read<AppSettings>().isMyanmar
              ? 'တရားထိုင်ခြင်း $minutes မိနစ် ပြီးပါပြီ — ကုသိုလ် မှတ်တမ်းတွင် သိမ်းဆည်းပြီးပါပြီ'
              : 'Meditation done — $minutes minutes saved to your merit diary',
        ),
      ),
    );
  }

  String _clock(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = themeById(settings.themeId);
    final my = settings.isMyanmar;
    final total = _minutes * 60;
    final progress = _remaining > 0 ? _remaining / total : 0.0;
    final active = _remaining > 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(my ? 'တရားထိုင်ချိန်' : 'Meditation timer'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GlassCard(
            child: Column(
              children: [
                Text(
                  my ? 'ကြာချိန် ရွေးပါ' : 'Choose a duration',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: _durations
                      .map(
                        (m) => ChoiceChip(
                          label: Text(
                            my ? '$m မိနစ်' : '$m min',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          selected: _minutes == m,
                          onSelected: active
                              ? null
                              : (_) => setState(() => _minutes = m),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 220,
                  height: 220,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: active ? progress : 0,
                          strokeWidth: 10,
                          backgroundColor:
                              theme.onSurface.withValues(alpha: 0.15),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            theme.accent,
                          ),
                        ),
                      ),
                      Text(
                        active ? _clock(_remaining) : _clock(total),
                        style: const TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: !active
                          ? _start
                          : _running
                              ? _pause
                              : _resume,
                      icon: Icon(
                        !active || !_running
                            ? Icons.play_arrow
                            : Icons.pause,
                      ),
                      label: Text(
                        !active
                            ? (my ? 'စတင်ရန်' : 'Start')
                            : _running
                                ? (my ? 'ရပ်ရန်' : 'Pause')
                                : (my ? 'ဆက်လုပ်ရန်' : 'Resume'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: active ? _reset : null,
                      child: Text(my ? 'အစက ပြန်စ' : 'Reset'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            my
                ? 'ပြီးဆုံးပါက မိနစ်များကို ကုသိုလ် မှတ်တမ်းတွင် အလိုအလျောက် သိမ်းဆည်းပြီး အကြောင်းကြားစာ ပို့ပါမည်။ တိုင်မာသည် ဤမျက်နှာပြင် ဖွင့်ထားစဉ် သာ လည်ပတ်ပါသည်။'
                : 'When it finishes, the minutes are saved to your merit diary and a notification is sent. The timer runs while this screen stays open.',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: theme.onSurface.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }
}
