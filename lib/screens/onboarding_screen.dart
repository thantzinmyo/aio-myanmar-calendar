import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/notification_service.dart';
import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../widgets/glass_card.dart';

/// First-run onboarding: language, look, privacy, reminders, summary.
///
/// Shown once, gated by the persisted `onboarded` flag in [AppSettings];
/// after the Start button calls [AppSettings.setOnboarded] the app shows
/// [MainShell] instead and this screen never appears again.
///
/// Only languages the app actually has translations for are offered —
/// Mon, Shan and Karen are deliberately left out (no translations exist
/// for them yet). Privacy toggles are OFF by default and stay local:
/// even when on, everything stays on this phone, nothing is uploaded.
/// The exact-alarm permission is NOT requested here — it is only asked
/// (with an explanation) when a reminder is actually set.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  /// 0 language, 1 look, 2 privacy, 3 reminders, 4 summary.
  int _step = 0;

  bool get _isSummary => _step == 4;

  void _next() {
    if (_step < 4) setState(() => _step++);
  }

  void _back() {
    if (_step > 0) setState(() => _step--);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    final my = settings.isMyanmar;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(my ? 'AIO မြန်မာ ပြက္ခဒိန်' : 'AIO Myanmar Calendar'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Progress bar + "Step X of 4" (summary shows a full bar).
          LinearProgressIndicator(
            value: _isSummary ? 1.0 : (_step + 1) / 4,
            backgroundColor: theme.accent.withValues(alpha: 0.25),
            color: theme.accent,
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
          ),
          const SizedBox(height: 8),
          if (!_isSummary)
            Text(
              my ? 'အဆင့် ${_step + 1} / 4' : 'Step ${_step + 1} of 4',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          const SizedBox(height: 16),
          if (_step == 0) _languageStep(settings, my),
          if (_step == 1) _lookStep(context, settings, my),
          if (_step == 2) _privacyStep(settings, my),
          if (_step == 3) _remindersStep(settings, my),
          if (_isSummary) _summaryStep(settings, my),
          const SizedBox(height: 16),
          if (_step > 0 && !_isSummary)
            TextButton(
              key: const Key('onboarding_back'),
              onPressed: _back,
              child: Text(my ? '← နောက်သို့' : '← Back'),
            ),
        ],
      ),
    );
  }

  Widget _stepTitle(String myTitle, String enTitle, bool my) {
    return Text(
      my ? myTitle : enTitle,
      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
    );
  }

  /// Tappable option row with a check mark when selected.
  Widget _option({
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GlassCard(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: EdgeInsets.zero,
      child: ListTile(
        key: key,
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        trailing: selected
            ? Icon(
                Icons.check_circle,
                color: Theme.of(context).colorScheme.secondary,
              )
            : const Icon(Icons.circle_outlined),
        onTap: onTap,
      ),
    );
  }

  Widget _continueButton(AppSettings settings, bool my) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton(
          key: const Key('onboarding_continue'),
          onPressed: _next,
          child: Text(
            my ? 'ဆက်သွားမည်' : 'Continue',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------- Step 1: language
  Widget _languageStep(AppSettings settings, bool my) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('ဘာသာစကား', 'Language', my),
        const SizedBox(height: 8),
        Text(
          my
              ? 'App ကို ဘယ်ဘာသာနဲ့ သုံးမလဲ ရွေးပါ။'
              : 'Choose the language for the app.',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        _sectionTitle(my ? 'App ဘာသာစကား' : 'App language'),
        _option(
          key: const Key('app_lang_my'),
          label: 'မြန်မာ',
          selected: settings.appLanguage == 'my',
          onTap: () => settings.setAppLanguage('my'),
        ),
        _option(
          key: const Key('app_lang_en'),
          label: 'English',
          selected: settings.appLanguage == 'en',
          onTap: () => settings.setAppLanguage('en'),
        ),
        _sectionTitle(my ? 'ပြက္ခဒိန် ဘာသာစကား' : 'Calendar language'),
        _option(
          key: const Key('cal_lang_my'),
          label: 'မြန်မာ',
          selected: settings.calendarLanguage == 'my',
          onTap: () => settings.setCalendarLanguage('my'),
        ),
        _option(
          key: const Key('cal_lang_en'),
          label: 'English',
          selected: settings.calendarLanguage == 'en',
          onTap: () => settings.setCalendarLanguage('en'),
        ),
        _option(
          key: const Key('cal_lang_zawgyi'),
          label: 'Zawgyi',
          selected: settings.calendarLanguage == 'zawgyi',
          onTap: () => settings.setCalendarLanguage('zawgyi'),
        ),
        _continueButton(settings, my),
      ],
    );
  }

  // -------------------------------------------------------------- Step 2: look
  Widget _lookStep(BuildContext context, AppSettings settings, bool my) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('အသွင်အပြင်', 'Look', my),
        const SizedBox(height: 8),
        Text(
          my
              ? 'အလင်း / အမှောင် နဲ့ အရောင်အသွေး ရွေးပါ။'
              : 'Pick a light or dark mode and a colour theme.',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        _sectionTitle(my ? 'Theme ပုံစံ' : 'Theme mode'),
        SegmentedButton<String>(
          key: const Key('theme_mode_segmented'),
          segments: <ButtonSegment<String>>[
            ButtonSegment(
              value: 'light',
              label: Text(my ? 'အလင်း' : 'Light'),
              icon: const Icon(Icons.light_mode),
            ),
            ButtonSegment(
              value: 'dark',
              label: Text(my ? 'အမှောင်' : 'Dark'),
              icon: const Icon(Icons.dark_mode),
            ),
            ButtonSegment(
              value: 'system',
              label: Text(my ? 'စနစ်' : 'System'),
              icon: const Icon(Icons.settings_suggest),
            ),
          ],
          selected: <String>{settings.themeMode},
          showSelectedIcon: false,
          onSelectionChanged: (selection) =>
              settings.setThemeMode(selection.first),
        ),
        _sectionTitle(my ? 'အရောင်' : 'Colour theme'),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.6,
          ),
          itemCount: paletteIds.length,
          itemBuilder: (_, i) {
            final palette = paletteIds[i];
            // The tile shows the palette in the variant the current
            // mode resolves to (light / dark / system).
            final t = themeById(
              resolveThemeId(
                palette,
                mode: settings.themeMode,
                platformDark:
                    MediaQuery.platformBrightnessOf(context) ==
                    Brightness.dark,
              ),
            );
            final selected = paletteOf(settings.themeId) == palette;
            return GestureDetector(
              key: Key('onboarding_theme_$palette'),
              onTap: () => settings.setPalette(palette),
              child: Container(
                decoration: BoxDecoration(
                  color: t.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected
                        ? t.accent
                        : t.accent.withValues(alpha: 0.35),
                    width: selected ? 2.5 : 1,
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    CircleAvatar(radius: 10, backgroundColor: t.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        my ? t.nameMy : t.nameEn,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: t.onSurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (selected)
                      Icon(Icons.check_circle, color: t.accentText, size: 20),
                  ],
                ),
              ),
            );
          },
        ),
        _continueButton(settings, my),
      ],
    );
  }

  // ---------------------------------------------------------- Step 3: privacy
  Widget _privacyStep(AppSettings settings, bool my) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('ကိုယ်ရေးအချက်အလက်', 'Privacy', my),
        const SizedBox(height: 8),
        Text(
          my
              ? 'ဒီနှစ်ခုလုံး ပုံမှန်အားဖြင့် ပိတ်ထားပါတယ်။ ဖွင့်ထားရင်တောင် အချက်အလက်အားလုံး ဒီဖုန်းထဲမှာပဲ ရှိပြီး ဘယ်နေရာကိုမှ တင်ပို့ခြင်း မရှိပါ။'
              : 'Both are off by default. Even when on, everything stays on this phone — nothing is uploaded anywhere.',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        GlassCard(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: EdgeInsets.zero,
          child: SwitchListTile(
            key: const Key('usage_stats_switch'),
            title: Text(
              my ? 'အသုံးပြုမှု စာရင်းအင်း' : 'Usage statistics',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              my
                  ? 'App ကို ပိုကောင်းအောင် လုပ်ဖို့ အမည်မသိ အသုံးပြုမှုစာရင်းကို မျှဝေပါ — ဒီဖုန်းထဲမှာပဲ ရှိပါတယ်'
                  : 'Help improve the app by sharing anonymous usage statistics — everything stays on this phone, nothing is uploaded',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            value: settings.usageStats,
            onChanged: settings.setUsageStats,
          ),
        ),
        GlassCard(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: EdgeInsets.zero,
          child: SwitchListTile(
            key: const Key('crash_reports_switch'),
            title: Text(
              my ? 'Crash အစီရင်ခံစာ' : 'Crash reports',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              my
                  ? 'App ပျက်သွားတဲ့အခါ ပြင်နိုင်ဖို့ အစီရင်ခံစာ မျှဝေပါ — ဒီဖုန်းထဲမှာပဲ ရှိပါတယ်'
                  : 'Share crash reports so crashes can be fixed — everything stays on this phone, nothing is uploaded',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            value: settings.crashReports,
            onChanged: settings.setCrashReports,
          ),
        ),
        _continueButton(settings, my),
      ],
    );
  }

  // -------------------------------------------------------- Step 4: reminders
  Widget _remindersStep(AppSettings settings, bool my) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('သတိပေးချက်များ', 'Reminders', my),
        const SizedBox(height: 8),
        Text(
          my
              ? 'ပိတ်ရက်၊ ဥပုသ်နဲ့ လပြည့်နေ့တွေအတွက် သတိပေးချက်တွေ ရနိုင်ပါတယ်။'
              : 'Get reminders for holidays, Sabbath days and full-moon days.',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          my
              ? 'သတိပေးချက် တစ်ခုခု သတ်မှတ်တဲ့အခါမှ တိကျတဲ့နှိုးစက် (exact alarm) ခွင့်ပြုချက် လိုအပ်ပြီး အဲဒီအခါကျမှ App က ရှင်းပြပါမယ်။ ဒီမှာ အလိုအလျောက် ခွင့်ပြုပေးခြင်း မရှိပါ။'
              : 'Reminders need the exact-alarm permission only when a reminder is set — the app explains it then. It is not auto-granted here.',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            key: const Key('onboarding_allow_notifications'),
            onPressed: () async {
              // No notification permission to ask for on web.
              if (!kIsWeb) await NotificationService.requestPermission();
              await settings.setNotifications(true);
              _next();
            },
            child: Text(
              my ? 'သတိပေးချက်များ ခွင့်ပြုမည်' : 'Allow notifications',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            key: const Key('onboarding_not_now'),
            onPressed: () async {
              await settings.setNotifications(false);
              _next();
            },
            child: Text(
              my ? 'ယခု မလုပ်သေးပါ' : 'Not now',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------- Summary
  Widget _summaryStep(AppSettings settings, bool my) {
    final theme = settings.currentTheme;
    final appLang = settings.appLanguage == 'en' ? 'English' : 'မြန်မာ';
    final calLang = settings.calendarLanguage == 'en'
        ? 'English'
        : settings.calendarLanguage == 'zawgyi'
        ? 'Zawgyi'
        : 'မြန်မာ';
    final mode = settings.themeMode == 'light'
        ? (my ? 'အလင်း' : 'Light')
        : settings.themeMode == 'dark'
        ? (my ? 'အမှောင်' : 'Dark')
        : (my ? 'စနစ်' : 'System');
    String onOff(bool v) =>
        v ? (my ? 'ဖွင့်ထားသည်' : 'On') : (my ? 'ပိတ်ထားသည်' : 'Off');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('အကျဉ်းချုပ်', 'Summary', my),
        const SizedBox(height: 8),
        Text(
          my
              ? 'သင်ရွေးချယ်ထားတာတွေ မှန်ကန်မှုရှိမရှိ စစ်ဆေးပါ။'
              : 'Check your choices before you start.',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _summaryRow(my ? 'App ဘာသာစကား' : 'App language', appLang),
              _summaryRow(
                my ? 'ပြက္ခဒိန် ဘာသာစကား' : 'Calendar language',
                calLang,
              ),
              _summaryRow(my ? 'Theme ပုံစံ' : 'Theme mode', mode),
              _summaryRow(
                my ? 'အရောင်' : 'Colour theme',
                my ? theme.nameMy : theme.nameEn,
              ),
              _summaryRow(
                my ? 'အသုံးပြုမှု စာရင်းအင်း' : 'Usage statistics',
                onOff(settings.usageStats),
              ),
              _summaryRow(
                my ? 'Crash အစီရင်ခံစာ' : 'Crash reports',
                onOff(settings.crashReports),
              ),
              _summaryRow(
                my ? 'သတိပေးချက်များ' : 'Reminders',
                onOff(settings.notificationsEnabled),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            key: const Key('onboarding_start'),
            onPressed: () => settings.setOnboarded(),
            child: Text(
              my ? 'စတင်မည်' : 'Start',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
