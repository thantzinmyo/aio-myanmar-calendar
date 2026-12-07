import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../layouts/grid_layouts.dart';
import '../services/install_service.dart';
import '../services/permission_service.dart';
import '../services/settings_service.dart';
import '../services/update_service.dart';
import '../widgets/app_icon.dart';
import '../widgets/glass_card.dart';
import '../widgets/section_icon.dart';
import '../widgets/update_dialog.dart';
import 'about_screen.dart';
import 'calendar_config_screen.dart';
import 'display_prefs_screen.dart';
import 'font_screen.dart';
import 'location_screen.dart';
import 'permission_onboarding_screen.dart';
import 'privacy_screen.dart';
import 'reminders_screen.dart';
import 'studio_screen.dart';
import 'theme_screen.dart';
import 'widgets_screen.dart';

/// Settings, organised like the reference app: GENERAL (Appearance,
/// Widgets, Language, Install app, Font), CALENDAR (Calendar
/// Configuration, Location, Calendar Studio, Display Preferences,
/// Reminders), OTHERS (Privacy & Data, Permissions, App Updates,
/// About) + Reset.
///
/// Font and Reminders are rows opening dedicated screens. Backup /
/// Restore live on the Privacy & Data screen; What's New and Open
/// Source Licenses live on the About screen (Batch 4).
///
/// Every nav row wears a colourful rounded-square SectionIcon in its
/// section colour (theme-aware). Usage/crash toggles live on the
/// Privacy & Data screen itself, not here.
///
/// Nothing here resets onboarding, and every pre-existing behaviour
/// (update check) is kept.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _updateStatus = '';
  bool _checking = false;
  bool _canInstall = false;

  @override
  void initState() {
    super.initState();
    // PWA install prompt (web only): the beforeinstallprompt event
    // may fire after this screen builds, so this is a snapshot —
    // the row stays tappable and reports the real outcome.
    _canInstall = InstallService.canInstall;
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    final my = settings.isMyanmar;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBarIcon(),
        title: Text(my ? 'ဆက်တင်များ' : 'Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          // ---------------------------------------------------- GENERAL
          // Appearance, Language, Install app (web), Font — the
          // reference app's GENERAL group.
          _section(my ? 'အထွေထွေ' : 'General', [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: SectionIcon(color: theme.primary, icon: Icons.palette, size: 40, iconSize: 22),
              title: Text(my ? 'Theme' : 'Theme'),
              subtitle: Text(
                settings.currentTheme.nameMy,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    settings.themeMode == 'light'
                        ? (my ? 'အလင်း' : 'Light')
                        : settings.themeMode == 'dark'
                            ? (my ? 'အမှောင်' : 'Dark')
                            : (my ? 'စနစ်' : 'System'),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right),
                ],
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ThemeScreen()),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: SectionIcon(color: theme.accent, icon: Icons.widgets, size: 40, iconSize: 22),
              title: Text(my ? 'Widgets' : 'Widgets'),
              subtitle: Text(
                my
                    ? 'Home screen widget များ ကြည့်ပြီး တင်ရန်'
                    : 'Preview and pin the home-screen widgets',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const WidgetsScreen(),
                ),
              ),
            ),            const Divider(),
            _header(my ? 'ဘာသာစကား' : 'Language'),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: SectionIcon(color: theme.sabbathColor, icon: Icons.language, size: 40, iconSize: 22),
              title: Text(my ? 'App ဘာသာစကား' : 'App language'),
              subtitle: Text(
                my
                    ? 'မီနူးနှင့် စာသားများ ဘယ်ဘာသာနဲ့ ပြမလဲ'
                    : 'The language of menus and labels',
              ),
              trailing: DropdownButton<String>(
                value: settings.appLanguage,
                items: const [
                  DropdownMenuItem(value: 'my', child: Text('မြန်မာ')),
                  DropdownMenuItem(value: 'en', child: Text('English')),
                ],
                onChanged: (v) => v == null ? null : settings.setAppLanguage(v),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: SectionIcon(color: theme.todayColor, icon: Icons.translate, size: 40, iconSize: 22),
              title: Text(my ? 'ပြက္ခဒိန် ဘာသာစကား' : 'Calendar language'),
              subtitle: Text(
                my
                    ? 'မြန်မာရက်စွဲများ ဘယ်စာနဲ့ ပြမလဲ'
                    : 'How the Myanmar dates themselves are shown',
              ),
              trailing: DropdownButton<String>(
                value: settings.calendarLanguage,
                items: const [
                  DropdownMenuItem(value: 'my', child: Text('မြန်မာ')),
                  DropdownMenuItem(value: 'en', child: Text('English')),
                  DropdownMenuItem(value: 'zawgyi', child: Text('Zawgyi')),
                ],
                onChanged: (v) =>
                    v == null ? null : settings.setCalendarLanguage(v),
              ),
            ),            if (kIsWeb)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: SectionIcon(color: theme.yatyazaColor, icon: Icons.install_mobile, size: 40, iconSize: 22),
                title: Text(my ? 'App Install လုပ်မည်' : 'Install app'),
                subtitle: Text(
                  my
                      ? 'Web ဗားရှင်းကို ဖုန်းမှာ app အဖြစ် တင်ရန်'
                      : 'Install the web version as an app on your phone',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _canInstall ? () => _installApp(settings) : null,
              ),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: SectionIcon(color: theme.holidayColor, icon: Icons.text_fields, size: 40, iconSize: 22),
              title: Text(my ? 'ဖောင့်' : 'Font'),
              subtitle: Text(
                '${settings.fontFamily} | ${(settings.fontScale * 100).round()}%',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const FontScreen()),
              ),
            ),
          ]),
          // --------------------------------------------------- CALENDAR
          // Calendar Configuration, Location, Calendar Studio,
          // Display Preferences, Reminders — the reference app's
          // CALENDAR group.
          _section(my ? 'ပြက္ခဒိန်' : 'Calendar', [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: SectionIcon(color: theme.primary, icon: Icons.tune, size: 40, iconSize: 22),
              title: Text(
                my ? 'ပြက္ခဒိန် ပြင်ဆင်မှု' : 'Calendar Configuration',
              ),
              subtitle: Text(
                my
                    ? 'အပတ်အစနေ့၊ အချိန်ဇုန်၊ ဘာသာစကား'
                    : 'Week start, time zone, languages',
              ),
              trailing: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('UTC+6:30'),
                  SizedBox(width: 4),
                  Icon(Icons.chevron_right),
                ],
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CalendarConfigScreen(),
                ),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: SectionIcon(color: theme.todayColor, icon: Icons.location_on, size: 40, iconSize: 22),
              title: Text(my ? 'တည်နေရာ' : 'Location'),
              subtitle: Text(
                my
                    ? '${settings.currentLocation.labelMy} (UTC+6:30)'
                    : '${settings.currentLocation.labelEn} (UTC+6:30)',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const LocationScreen(),
                  ),
                );
                // The picker may have saved a new town — redraw the row.
                if (mounted) setState(() {});
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: SectionIcon(color: theme.yatyazaColor, icon: Icons.design_services, size: 40, iconSize: 22),
              title: Text(my ? 'Calendar Studio' : 'Calendar Studio'),
              subtitle: Text(
                my
                    ? 'နံရံ / စားပွဲ / ဆိုရှယ် ပြက္ခဒိန် ဒီဇိုင်းဆွဲရန်'
                    : 'Design wall, desk and social calendars',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const StudioScreen()),
              ),
            ),
            const Divider(),
            _header(my ? 'ပြသမှု' : 'Display Preferences'),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: SectionIcon(color: theme.accent, icon: Icons.visibility, size: 40, iconSize: 22),
              title: Text(
                my ? 'ပြသမှု ရွေးချယ်စရာများ' : 'Display Preferences',
              ),
              subtitle: Text(
                my
                    ? 'ပိတ်ရက်၊ ဥပုသ်၊ နက္ခတ်၊ ရက်စွဲများ ပြမပြကို ရွေးရန်'
                    : 'Choose what the grid shows: holidays, Sabbath, astrology, dates',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const DisplayPrefsScreen(),
                ),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(my ? 'ဖတ်ရလွယ်သော စာလုံး' : 'Easy reading'),
              subtitle: Text(
                my
                    ? 'စာလုံးအရွယ်ကို Large (ကြီး) ထက် မသေးစေပါ'
                    : 'Keeps text at Large size or bigger',
              ),
              value: settings.easyReading,
              onChanged: settings.setEasyReading,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(my ? 'ဇယား ပုံစံ' : 'Grid layout'),
              subtitle: Text(
                my
                    ? 'လပြက္ခဒိန် ဇယား ဘယ်ပုံစံနဲ့ ပြမလဲ'
                    : 'How the month grid is laid out',
              ),
              trailing: DropdownButton<String>(
                value: settings.layoutId,
                items: allGridLayouts
                    .map(
                      (l) => DropdownMenuItem(
                        value: l.style.name,
                        child: Text(my ? l.nameMy : l.nameEn),
                      ),
                    )
                    .toList(),
                onChanged: (v) => v == null ? null : settings.setLayout(v),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(my ? 'အပတ် အစနေ့' : 'Week starts on'),
              subtitle: Text(
                my
                    ? 'ဇယားရဲ့ ပထမကော်လံ ဘယ်နေ့က စမလဲ'
                    : 'Which day is the first column of the grid',
              ),
              trailing: DropdownButton<int>(
                value: settings.weekStart,
                items: const [
                  DropdownMenuItem(value: 1, child: Text('Monday')),
                  DropdownMenuItem(value: 7, child: Text('Sunday')),
                ],
                onChanged: (v) => v == null ? null : settings.setWeekStart(v),
              ),
            ),            const Divider(),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: SectionIcon(color: theme.accent, icon: Icons.notifications_active, size: 40, iconSize: 22),
              title: Text(my ? 'သတိပေးချက်' : 'Reminders'),
              subtitle: Text(
                my
                    ? (settings.notificationsEnabled
                          ? 'သတိပေးချက်များ ဖွင့်ထားသည်'
                          : 'သတိပေးချက်များ ပိတ်ထားသည်')
                    : (settings.notificationsEnabled
                          ? 'Notifications on'
                          : 'Notifications off'),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RemindersScreen(),
                ),
              ),
            ),
          ]),
          // ----------------------------------------------------- OTHERS
          // Privacy & Data, Permissions, App Updates, About — the
          // reference app's OTHERS group. Usage/crash toggles live on
          // the Privacy & Data screen itself; Settings keeps one row
          // to it.
          _section(my ? 'အခြား' : 'Others', [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: SectionIcon(color: theme.sabbathColor, icon: Icons.privacy_tip, size: 40, iconSize: 22),
              title: Text(
                my ? 'ကိုယ်ရေးကိုယ်တာ နှင့် ဒေတာ' : 'Privacy & Data',
              ),
              subtitle: Text(
                my
                    ? 'သိမ်းထားသော ဒေတာ၊ Backup နှင့် ဒေတာ ဖျက်ခြင်း'
                    : 'Stored data, backup and delete-all',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PrivacyScreen(),
                ),
              ),
            ),
            const _PermissionsRow(),
            if (!kIsWeb)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: SectionIcon(color: theme.todayColor, icon: Icons.system_update, size: 40, iconSize: 22),
              title: Text(my ? 'Update စစ်ဆေးရန်' : 'Check for updates'),
                subtitle: Text(
                  _updateStatus.isEmpty
                      ? (my
                            ? 'GitHub Releases မှ စစ်ဆေးသည်'
                            : 'Checked via GitHub Releases')
                      : _updateStatus,
                ),
                trailing: _checking
                    ? const CircularProgressIndicator()
                    : const Icon(Icons.system_update),
                onTap: _checking ? null : () => _checkForUpdate(settings),
              ),            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: SectionIcon(color: theme.primary, icon: Icons.info, size: 40, iconSize: 22),
              title: Text(my ? 'AIO HUB PSM အကြောင်း' : 'About AIO HUB PSM'),
              subtitle: Text(
                my
                    ? 'ထုတ်လုပ်သူ၊ ဆက်သွယ်ရန်နှင့် လိုင်စင်'
                    : 'Maker, contacts and licence',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
              ),
            ),
          ]),

          _section(my ? 'ပြန်လည်သတ်မှတ်ခြင်း' : 'Reset', [
            ListTile(
              contentPadding: EdgeInsets.zero,
              // Contrast fix: raw Colors.red is 3.68 vs a light surface
              // (below 4.5 on all 6 light themes); the theme's holiday
              // colour is the same red family at >= 4.98 everywhere.
              leading: Icon(
                Icons.restart_alt,
                color: settings.currentTheme.holidayColor,
              ),
              title: Text(
                my ? 'ဆက်တင်အားလုံး ပြန်လည်သတ်မှတ်မည်' : 'Reset All Settings',
                style: TextStyle(
                  color: settings.currentTheme.holidayColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                my
                    ? 'Theme, ဘာသာစကား, သတိပေးချက်များ အားလုံး မူလအတိုင်း ပြန်ဖြစ်မည်။ အဖြစ်အပျက်၊ မှတ်စုနှင့် ကုသိုလ်မှတ်တမ်းများ မထိခိုက်ပါ။'
                    : 'Theme, language and reminders go back to defaults. Events, notes and merit entries are not touched.',
              ),
              onTap: () => _confirmReset(settings),
            ),
          ]),
          const SizedBox(height: 16),
          const Center(
            child: Text('AIO Myanmar Calendar v1.4.1+11 | Made by AIO HUB PSM'),
          ),
          const SizedBox(height: 4),
          const Center(child: Text('Developer By Thant Zin Myo')),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------
  // PWA install (web only)
  // ------------------------------------------------------------------

  Future<void> _installApp(AppSettings settings) async {
    final outcome = await InstallService.promptInstall();
    if (!mounted) return;
    _snack(
      settings.isMyanmar
          ? (outcome == 'accepted'
                ? 'App Install လုပ်ပြီးပါပြီ'
                : outcome == 'dismissed'
                ? 'Install မလုပ်ဖြစ်ပါ'
                : 'ဒီဘရောက်ဆာတွင် Install မရနိုင်ပါ')
          : (outcome == 'accepted'
                ? 'App installed'
                : outcome == 'dismissed'
                ? 'Install not completed'
                : 'Install is not available in this browser'),
    );
  }


  void _snack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Reset All Settings: confirm first, then restore fresh-install
  /// defaults (events, notes and merit entries are not touched).
  Future<void> _confirmReset(AppSettings settings) async {
    final my = settings.isMyanmar;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => GlassAlertDialog(
        title: Text(
          my ? 'ဆက်တင်အားလုံး ပြန်လည်သတ်မှတ်မလား?' : 'Reset all settings?',
        ),
        content: Text(
          my
              ? 'Theme, ဘာသာစကား, သတိပေးချက်များ အားလုံး မူလအတိုင်း ပြန်ဖြစ်မည်။ အဖြစ်အပျက်၊ မှတ်စုနှင့် ကုသိုလ်မှတ်တမ်းများ မထိခိုက်ပါ။'
              : 'Theme, language and reminders go back to defaults. Events, notes and merit entries are not touched.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(my ? 'မလုပ်ပါ' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(my ? 'ပြန်လည်သတ်မှတ်မည်' : 'Reset'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await settings.resetAll();
    if (!mounted) return;
    _snack(
      my
          ? 'ဆက်တင်များ မူလအတိုင်း ပြန်ဖြစ်သွားပါပြီ'
          : 'Settings reset to defaults',
    );
  }

  // ------------------------------------------------------------------
  // Update check (manual — the automatic startup check lives in
  // lib/main.dart and shares the dialog in update_dialog.dart)
  // ------------------------------------------------------------------

  Future<void> _checkForUpdate(AppSettings settings) async {
    // Skipped on web (the section is hidden there too).
    if (kIsWeb) return;
    final my = settings.isMyanmar;
    setState(() => _checking = true);
    AppUpdateInfo? info;
    bool checkFailed = false;
    try {
      info = await checkForUpdate(
        currentVersion: kAppVersion,
        currentBuildNumber: kAppBuildNumber,
        updateCheckUrl: settings.updateCheckUrl.isEmpty
            ? null
            : settings.updateCheckUrl,
      );
    } catch (_) {
      // The check itself failed (offline / bad response): null here
      // means "could not check", not "no update" — the status line
      // says so instead of lumping the two together.
      checkFailed = true;
    }
    if (!mounted) return;
    setState(() {
      _checking = false;
      _updateStatus = updateCheckStatusText(
        failed: checkFailed,
        info: info,
        isMyanmar: my,
      );
    });
    if (info != null && mounted) {
      final bool? go = await showUpdateAvailableDialog(
        context: context,
        info: info,
        isMyanmar: my,
      );
      if (go == true && mounted) {
        await downloadAndInstallUpdate(
          context: context,
          info: info,
          settings: settings,
        );
      }
    }
  }


  Widget _section(String title, List<Widget> children) => GlassCard(
    margin: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [_header(title), ...children],
    ),
  );

  Widget _header(String title) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Text(
      title,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
    ),
  );
}

/// Permissions row (Settings → OTHERS): live status of the three
/// permissions (Notifications, Exact alarm, Location) from
/// [PermissionService]; tap opens [PermissionOnboardingScreen] where
/// each permission can be re-requested or opened in system settings.
///
/// The service is provided in main.dart (Worker D owns
/// permission_service.dart). When it is absent — e.g. a test pumping
/// Settings standalone — the row still renders with a "tap to check"
/// subtitle instead of crashing, and tapping still opens the
/// onboarding screen.
class _PermissionsRow extends StatefulWidget {
  const _PermissionsRow();

  @override
  State<_PermissionsRow> createState() => _PermissionsRowState();
}

class _PermissionsRowState extends State<_PermissionsRow> {
  PermissionService? _service;
  Map<AppPermission, PermissionState>? _statuses;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    try {
      _service = context.read<PermissionService>();
    } on ProviderNotFoundException {
      _service = null;
    }
    _refresh();
  }

  Future<void> _refresh() async {
    final service = _service;
    if (service == null) return;
    try {
      final statuses = await service.checkStatuses();
      if (!mounted) return;
      setState(() {
        _statuses = statuses;
        _failed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    final my = settings.isMyanmar;
    final granted = _statuses?.values
        .where((s) => s == PermissionState.granted)
        .length;
    final subtitle = _service == null || _failed
        ? (my ? 'တို့ပြီး စစ်ဆေးရန်' : 'Tap to check')
        : _statuses == null
            ? (my ? 'စစ်ဆေးနေသည်' : 'Checking')
            : (my
                ? 'ခွင့်ပြုပြီး $granted / 3 ခု'
                : '$granted of 3 granted');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: SectionIcon(
        color: theme.pyathadaColor,
        icon: Icons.shield,
        size: 40,
        iconSize: 22,
      ),
      title: Text(my ? 'ခွင့်ပြုချက်များ' : 'Permissions'),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const PermissionOnboardingScreen(),
          ),
        );
        // Statuses may have changed on the onboarding screen.
        await _refresh();
      },
    );
  }
}

