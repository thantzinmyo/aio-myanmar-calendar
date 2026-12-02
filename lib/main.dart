import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:home_widget/home_widget.dart';
import 'package:provider/provider.dart';

import 'ads/promo_banner.dart';
import 'screens/about_screen.dart';
import 'screens/converter_screen.dart';
import 'screens/day_detail_screen.dart';
import 'screens/events_screen.dart';
import 'screens/good_days_screen.dart';
import 'screens/holidays_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/studio_screen.dart';
import 'screens/views_screen.dart';
import 'services/calendar_service.dart';
import 'services/settings_service.dart';
import 'services/widget_service.dart';
import 'themes/app_themes.dart';

/// Global navigator key so home-widget taps can open a page.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

/// A widget tap carries a URI like `aio-calendar:///views`; open its page.
void _handleWidgetUri(Uri? uri) {
  if (uri == null) return;
  final route = uri.path.isNotEmpty ? uri.path : '/${uri.host}';
  if (route.isEmpty || route == '/') return;
  appNavigatorKey.currentState?.pushNamed(route);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  CalendarService.ensureConfigured();
  final settings = AppSettings();
  await settings.load();
  runApp(
    ChangeNotifierProvider<AppSettings>.value(
      value: settings,
      child: const AioMyanmarCalendarApp(),
    ),
  );
  // Push today's data to the home widgets, and honour widget taps.
  unawaited(WidgetService.updateTodayWidget());
  unawaited(HomeWidget.initiallyLaunchedFromHomeWidget().then(_handleWidgetUri));
  HomeWidget.widgetClicked.listen(_handleWidgetUri);
}

class AioMyanmarCalendarApp extends StatelessWidget {
  const AioMyanmarCalendarApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final theme = themeById(settings.themeId);
    final base = toThemeData(theme);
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
    TextStyle? withFamily(TextStyle? s) => s?.apply(
          fontFamily: fontFamily,
          fontFamilyFallback: fallback,
        );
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
            subtitleTextStyle:
                withFamily(t.listTileTheme.subtitleTextStyle),
          ),
          inputDecorationTheme: t.inputDecorationTheme.copyWith(
            hintStyle: withFamily(t.inputDecorationTheme.hintStyle),
            labelStyle: withFamily(t.inputDecorationTheme.labelStyle),
            floatingLabelStyle:
                withFamily(t.inputDecorationTheme.floatingLabelStyle),
          ),
          chipTheme: t.chipTheme.copyWith(
            labelStyle: withFamily(t.chipTheme.labelStyle),
          ),
          bottomNavigationBarTheme:
              t.bottomNavigationBarTheme.copyWith(
            selectedLabelStyle:
                withFamily(t.bottomNavigationBarTheme.selectedLabelStyle),
            unselectedLabelStyle: withFamily(
                t.bottomNavigationBarTheme.unselectedLabelStyle),
          ),
          snackBarTheme: t.snackBarTheme.copyWith(
            contentTextStyle: withFamily(t.snackBarTheme.contentTextStyle),
          ),
        );
    return MaterialApp(
      title: 'AIO Myanmar Calendar',
      debugShowCheckedModeBanner: false,
      navigatorKey: appNavigatorKey,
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
      // Explicit light/dark overrides the palette brightness; 'system'
      // leaves the palette's own brightness alone.
      theme: (settings.themeMode == 'light' || settings.themeMode == 'dark')
          ? withFont(base).copyWith(
              brightness: settings.themeMode == 'dark'
                  ? Brightness.dark
                  : Brightness.light,
            )
          : withFont(base),
      darkTheme: withFont(base),
      themeMode: switch (settings.themeMode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('my'), Locale('en')],
      locale: Locale(settings.appLanguage),
      home: settings.onboarded ? const MainShell() : const OnboardingScreen(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const List<Widget> _pages = <Widget>[
    HomeScreen(),
    HolidaysScreen(),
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
          Expanded(child: IndexedStack(index: _index, children: _pages)),
          // In-house AIO promos only — no third-party ad SDK.
          // Shown on Home and Holidays, above the bottom nav.
          if (_index == 0 || _index == 1) const PromoBanner(),
        ],
      ),
      bottomNavigationBar: _bottomNav(settings, my),
    );
  }

  /// Bottom nav: frosted-glass bar (translucent + blur) in Soft Glass,
  /// plain bar for the other themes.
  Widget _bottomNav(AppSettings settings, bool my) {
    final theme = themeById(settings.themeId);
    final bar = BottomNavigationBar(
      currentIndex: _index,
      type: BottomNavigationBarType.fixed,
      selectedItemColor: theme.accent,
      onTap: (i) => setState(() => _index = i),
      items: [
        BottomNavigationBarItem(
          icon: const Icon(Icons.calendar_month),
          label: my ? 'ပြက္ခဒိန်' : 'Calendar',
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.celebration),
          label: my ? 'ပိတ်ရက်' : 'Holidays',
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.event_note),
          label: my ? 'အဖြစ်အပျက်' : 'Events',
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.design_services),
          label: my ? 'စတူဒီယို' : 'Studio',
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.swap_horiz),
          label: my ? 'ပြောင်းလဲ' : 'Convert',
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.settings),
          label: my ? 'ဆက်တင်' : 'Settings',
        ),
      ],
    );
    if (!theme.isGlass) return bar;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            color: theme.surface.withValues(alpha: 0.65),
            border: Border(
              top: BorderSide(
                color: theme.accent.withValues(alpha: 0.45),
              ),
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
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
  );
}
