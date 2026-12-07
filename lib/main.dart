import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ads/promo_banner.dart';
import 'screens/about_screen.dart';
import 'screens/converter_screen.dart';
import 'screens/day_detail_screen.dart';
import 'screens/events_screen.dart';
import 'screens/good_days_screen.dart';
import 'screens/holidays_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/permission_onboarding_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/studio_screen.dart';
import 'screens/views_screen.dart';
import 'services/calendar_service.dart';
import 'services/permission_service.dart';
import 'services/settings_service.dart';
import 'services/update_service.dart';
import 'services/widget_backend.dart';
import 'services/widget_refresh.dart';
import 'services/widget_service.dart';
import 'themes/app_themes.dart';
import 'widgets/section_icon.dart';
import 'widgets/update_dialog.dart';

/// Global navigator key so home-widget taps can open a page.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

/// Routes a home-widget tap can open. Anything else is ignored — a
/// malformed or foreign URI must never push an unknown route.
const Set<String> kWidgetRoutes = {
  '/today',
  '/moon',
  '/views',
  '/holidays',
  '/good-days',
};

/// Maps a widget-tap URI to the app route it should open, or null when
/// the URI carries no known page. Pure — unit-tested in
/// widget_service_test.dart. Both URI shapes work:
/// `aio-calendar:///today` (path) and `aio-calendar://today` (host).
/// Only the app's own `aio-calendar` scheme is accepted — a foreign
/// scheme that happens to carry a matching path must never navigate.
String? widgetTapRoute(Uri? uri) {
  if (uri == null) return null;
  if (uri.scheme != 'aio-calendar') return null;
  final route = uri.path.isNotEmpty ? uri.path : '/${uri.host}';
  if (!kWidgetRoutes.contains(route)) return null;
  return route;
}

/// Tracks the top route name so a widget tap never stacks a page that
/// is already open. The initial (home) route is '/'.
class _TopRouteObserver extends NavigatorObserver {
  String? topName;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    topName = route.settings.name;
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    topName = previousRoute?.settings.name;
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    topName = previousRoute?.settings.name;
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    topName = newRoute?.settings.name;
  }
}

final _TopRouteObserver _topRouteObserver = _TopRouteObserver();

/// Last widget-tap URI + when it was handled. A cold-start tap is
/// delivered twice (once via initiallyLaunchedFromHomeWidget, once via
/// the widgetClicked stream); the second delivery is the same URI
/// within a second and must not navigate twice.
Uri? _lastWidgetUri;
DateTime? _lastWidgetUriAt;

/// A widget tap carries a URI like `aio-calendar:///views`; open its page.
///
/// Guarded three ways: the same tap delivered twice is handled once;
/// navigation waits for the first frame (the Navigator may not exist
/// yet when the launch intent is read at cold start — racing it pushed
/// a route during the launch transition); and '/today' never pushes a
/// duplicate MainShell — it pops back to the home stack instead. Any
/// other target is pushed only when it is not already on top.
void handleWidgetUri(Uri? uri) {
  final route = widgetTapRoute(uri);
  if (route == null) return;
  final now = DateTime.now();
  if (_lastWidgetUri == uri &&
      _lastWidgetUriAt != null &&
      now.difference(_lastWidgetUriAt!).inSeconds < 2) {
    return;
  }
  _lastWidgetUri = uri;
  _lastWidgetUriAt = now;
  // Navigate now when the Navigator already exists (the normal case:
  // the plugin callbacks arrive after runApp, once the first frame has
  // built). Only defer to the next frame when the app is still cold-
  // starting and the Navigator is not ready yet — a post-frame callback
  // is timing-sensitive (and flaky under test), so it is the fallback,
  // not the default path.
  if (appNavigatorKey.currentState != null) {
    _pushWidgetRoute(route);
  } else {
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _pushWidgetRoute(route),
    );
  }
}

/// Pushes a widget-tap route onto the app Navigator. '/today' is Home
/// (the root), so it pops back instead of stacking a second MainShell.
/// A tap for the page already on top is ignored. Never throws.
void _pushWidgetRoute(String route) {
  final state = appNavigatorKey.currentState;
  if (state == null) return;
  try {
    if (route == '/today') {
      // Home is the root: return to it instead of stacking a second shell.
      state.popUntil((r) => r.isFirst);
      return;
    }
    if (_topRouteObserver.topName == route) return;
    state.pushNamed(route);
  } catch (_) {
    // A failed navigation must never take the app down with it.
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  CalendarService.ensureConfigured();
  final settings = AppSettings();
  await settings.load();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppSettings>.value(value: settings),
        // Owns the launch permission flow and the Settings
        // Permissions row, which watches it (Batch 4).
        ChangeNotifierProvider<PermissionService>.value(
          value: PermissionService(),
        ),
      ],
      child: const AioMyanmarCalendarApp(),
    ),
  );
  // Push today's data to the home widgets, and honour widget taps.
  // Web has no home widgets — skip the whole block there.
  if (!kIsWeb) {
    unawaited(WidgetService.updateTodayWidget());
    unawaited(WidgetRefresh.scheduleDaily());
    unawaited(
      HomeWidget.initiallyLaunchedFromHomeWidget().then(handleWidgetUri),
    );
    HomeWidget.widgetClicked.listen(handleWidgetUri);
  }
}

class AioMyanmarCalendarApp extends StatefulWidget {
  const AioMyanmarCalendarApp({super.key});

  @override
  State<AioMyanmarCalendarApp> createState() => _AioMyanmarCalendarAppState();
}

class _AioMyanmarCalendarAppState extends State<AioMyanmarCalendarApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    // System mode follows the phone: when the OS flips light/dark,
    // re-resolve the current palette's variant.
    final settings = context.read<AppSettings>();
    if (settings.themeMode == 'system') {
      unawaited(settings.reResolveTheme());
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = settings.currentTheme;
    final base = toThemeData(theme, glass: settings.useGlass);
    // Padauk is the default Myanmar font (medial-RA ြ renders correctly);
    // Pyidaungsu/Noto follow as fallbacks. Zawgyi mode forces Zawgyi.
    // (Flutter 3.51 removed fontFamily from ThemeData.copyWith, so the
    // family is applied through the text themes instead.)
    // NOTE: the component themes carry explicit text styles (AppBar title,
    // ListTile title/subtitle, input hint/label, chip label, bottom-nav
    // labels, snackbar) which REPLACE the ambient text style instead of
    // inheriting it — so the family must be applied to them too, or those
    // rows fall back to the system font and Myanmar medial-RA renders
    // wrong (and renders as tofu/Ahem in golden tests).
    final fontFamily = settings.effectiveFontFamily;
    final fallback = settings.fontFamilyFallback;
    TextStyle? withFamily(TextStyle? s) =>
        s?.apply(fontFamily: fontFamily, fontFamilyFallback: fallback);
    ThemeData withFont(ThemeData t) => t.copyWith(
      textTheme: t.textTheme.apply(
        fontFamily: fontFamily,
        fontFamilyFallback: fallback,
      ),
      primaryTextTheme: t.primaryTextTheme.apply(
        fontFamily: fontFamily,
        fontFamilyFallback: fallback,
      ),
      appBarTheme: t.appBarTheme.copyWith(
        titleTextStyle: withFamily(t.appBarTheme.titleTextStyle),
      ),
      listTileTheme: t.listTileTheme.copyWith(
        titleTextStyle: withFamily(t.listTileTheme.titleTextStyle),
        subtitleTextStyle: withFamily(t.listTileTheme.subtitleTextStyle),
      ),
      inputDecorationTheme: t.inputDecorationTheme.copyWith(
        hintStyle: withFamily(t.inputDecorationTheme.hintStyle),
        labelStyle: withFamily(t.inputDecorationTheme.labelStyle),
        floatingLabelStyle: withFamily(
          t.inputDecorationTheme.floatingLabelStyle,
        ),
      ),
      chipTheme: t.chipTheme.copyWith(
        labelStyle: withFamily(t.chipTheme.labelStyle),
      ),
      bottomNavigationBarTheme: t.bottomNavigationBarTheme.copyWith(
        selectedLabelStyle: withFamily(
          t.bottomNavigationBarTheme.selectedLabelStyle,
        ),
        unselectedLabelStyle: withFamily(
          t.bottomNavigationBarTheme.unselectedLabelStyle,
        ),
      ),
      snackBarTheme: t.snackBarTheme.copyWith(
        contentTextStyle: withFamily(t.snackBarTheme.contentTextStyle),
      ),
    );
    return MaterialApp(
      title: 'AIO Myanmar Calendar',
      debugShowCheckedModeBanner: false,
      navigatorKey: appNavigatorKey,
      navigatorObservers: [_topRouteObserver],
      // Deep links from home widgets (aio-calendar:///views etc.).
      onGenerateRoute: (routeSettings) {
        Widget? page;
        switch (routeSettings.name) {
          case '/views':
            page = const ViewsScreen();
          case '/holidays':
            page = const HolidaysScreen();
          case '/good-days':
            page = const GoodDaysScreen();
          case '/moon':
            page = DayDetailScreen(date: DateTime.now());
          case '/today':
            page = const MainShell();
        }
        if (page == null) return null;
        return MaterialPageRoute<void>(
          builder: (_) => page!,
          settings: routeSettings,
        );
      },
      // Global font-size scale from Settings — applies to every screen
      // (Home, Day Detail, Holidays, Events, Studio, Converter, Settings,
      // About) via the MediaQuery text scaler.
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(settings.effectiveFontScale),
          ),
          child: child!,
        );
      },
      // The stored theme id is already the resolved light/dark
      // variant of the chosen palette for the current mode, so the
      // Material theme is just that variant — no brightness override.
      // System mode follows the phone via didChangePlatformBrightness
      // above, which re-resolves the variant when the OS flips.
      theme: withFont(base),
      darkTheme: withFont(base),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('my'), Locale('en')],
      locale: Locale(settings.appLanguage),
      home: const _LaunchGate(),
    );
  }
}

/// Decides the first screen: the existing onboarding for fresh
/// installs, then the permission flow (first launch, or when a new
/// permission was added since it was last shown), then [MainShell].
///
/// Any failure in the permission check falls through to [MainShell] —
/// the permission flow must never block entry into the app. The same
/// fallback applies when the service is absent (tests pumping the app
/// standalone) and on web, where there is no permission flow.
class _LaunchGate extends StatefulWidget {
  const _LaunchGate();

  @override
  State<_LaunchGate> createState() => _LaunchGateState();
}

class _LaunchGateState extends State<_LaunchGate> {
  /// Null while the permission check is running; true/false after.
  bool? _showPermissions;

  /// Whether the check has been kicked off for this launch.
  bool _checkStarted = false;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    if (!settings.onboarded) {
      return const OnboardingScreen();
    }
    if (_showPermissions == null) {
      if (!_checkStarted) {
        _checkStarted = true;
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _checkPermissions(),
        );
      }
      // One local SharedPreferences read — a frame or two at most.
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_showPermissions!) {
      return PermissionOnboardingScreen(
        onContinue: () {
          if (!mounted) return;
          setState(() => _showPermissions = false);
        },
      );
    }
    return const MainShell();
  }

  Future<void> _checkPermissions() async {
    bool show = false;
    try {
      if (!kIsWeb) {
        // Read the service up front: context must not be used across
        // the async gap below.
        final service = context.read<PermissionService>();
        show = await service.shouldShowOnboarding();
      }
    } catch (_) {
      // Any failure falls through to the normal home screen.
      show = false;
    }
    if (!mounted) return;
    setState(() => _showPermissions = show);
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  /// The automatic update check runs at most once per process, even
  /// when MainShell is recreated or pushed again (a widget tap for
  /// '/today' builds a second MainShell on top of the first).
  static bool _autoUpdateCheckDone = false;

  @override
  void initState() {
    super.initState();
    // Automatic update check (v1.1.4): once per cold start, after
    // the first frame, in the background — never blocks startup.
    // MainShell only exists post-onboarding, so this never runs
    // during onboarding. The dialog appears only when a newer
    // version exists and this version was not already dismissed.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _autoCheckForUpdate(),
    );
  }

  Future<void> _autoCheckForUpdate() async {
    if (_autoUpdateCheckDone) return;
    _autoUpdateCheckDone = true;
    if (kIsWeb) return;
    if (!mounted) return;
    final AppSettings settings = Provider.of<AppSettings>(
      context,
      listen: false,
    );
    AppUpdateInfo? info;
    try {
      info = await checkForUpdate(
        currentVersion: kAppVersion,
        currentBuildNumber: kAppBuildNumber,
        updateCheckUrl: settings.updateCheckUrl.isEmpty
            ? null
            : settings.updateCheckUrl,
      );
    } catch (_) {
      // A failed check stays silent on the automatic path — no
      // dialog, no status line, nothing. The user can still check
      // by hand in Settings, where the failure is reported.
      return;
    }
    if (info == null || !mounted) return;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!shouldShowAutoUpdate(
      readDismissedAutoUpdateVersion(prefs),
      info.latestVersion,
    )) {
      return;
    }
    if (!mounted) return;
    final bool? go = await showUpdateAvailableDialog(
      context: context,
      info: info,
      isMyanmar: settings.isMyanmar,
    );
    if (!mounted) return;
    if (go == true) {
      await downloadAndInstallUpdate(
        context: context,
        info: info,
        settings: settings,
      );
    } else {
      // Dismissed without starting the download: do not show the
      // auto dialog again for this version (the manual Settings
      // check still shows it). A newer version shows again.
      await recordDismissedAutoUpdateVersion(prefs, info.latestVersion);
    }
  }

  // Bottom nav (2026-12-07, reference structure): Calendar, Views,
  // Events, Studio, Convert, Settings. Views takes the slot Holidays
  // occupied; Holidays lives in the Views hub EXPLORE section instead.
  static const List<Widget> _pages = <Widget>[
    HomeScreen(),
    ViewsScreen(),
    EventsScreen(),
    StudioScreen(),
    ConverterScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final my = settings.isMyanmar;
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: IndexedStack(index: _index, children: _pages),
          ),
          // In-house AIO promos only — no third-party ad SDK.
          // Shown on Home and Views, above the bottom nav.
          if (_index == 0 || _index == 1) const PromoBanner(),
        ],
      ),
      bottomNavigationBar: _bottomNav(settings, my),
    );
  }

  /// Bottom nav: frosted-glass bar (translucent + blur) on every
  /// palette — glass is the design language, not a single theme.
  /// Each tab wears its own section colour: the selected tab shows a
  /// colourful rounded-square tile (reference style), the rest stay
  /// plain. Colours come from the theme roles, so they follow the
  /// palette — gold in AIO Gold, green in Jade, red in Red.
  Widget _bottomNav(AppSettings settings, bool my) {
    final theme = settings.currentTheme;
    BottomNavigationBarItem navItem(
      int index,
      IconData icon,
      String label,
    ) {
      final color = SectionIcon.sectionColor(theme, index);
      return BottomNavigationBarItem(
        icon: Icon(icon),
        activeIcon: SectionIcon(
          color: color,
          icon: icon,
          size: 34,
          iconSize: 20,
          radius: 10,
        ),
        label: label,
      );
    }

    final bar = BottomNavigationBar(
      currentIndex: _index,
      type: BottomNavigationBarType.fixed,
      selectedItemColor: theme.accentText,
      onTap: (i) => setState(() => _index = i),
      items: [
        navItem(
          0,
          Icons.calendar_month,
          my ? 'ပြက္ခဒိန်' : 'Calendar',
        ),
        navItem(
          1,
          Icons.dashboard,
          my ? 'ရှုထောင့်များ' : 'Views',
        ),
        navItem(
          2,
          Icons.event_note,
          my ? 'အဖြစ်အပျက်' : 'Events',
        ),
        navItem(
          3,
          Icons.design_services,
          my ? 'စတူဒီယို' : 'Studio',
        ),
        navItem(
          4,
          Icons.swap_horiz,
          my ? 'ပြောင်းလဲ' : 'Convert',
        ),
        navItem(
          5,
          Icons.settings,
          my ? 'ဆက်တင်' : 'Settings',
        ),
      ],
    );
    if (!theme.isGlass || !settings.useGlass) return bar;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            color: theme.surface.withValues(alpha: 0.65),
            border: Border(
              top: BorderSide(color: theme.accent.withValues(alpha: 0.45)),
            ),
          ),
          child: bar,
        ),
      ),
    );
  }
}

/// Shared About navigation helper.
void openAbout(BuildContext context) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const AboutScreen()));
}
