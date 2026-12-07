// Permissions asked at app launch (Batch 4, v1.4.1).
//
// Alexander: "Permission တွေလိုလဲလိုတာ app ဖွင့်ကထဲကတောင်း" —
// ask for the permissions the app needs right at launch, on first
// launch and again after an update that adds a new permission.
//
// The service wraps three permissions the app already needs:
//   * notifications — holiday / Sabbath / full-moon reminders
//     (Android 13+ asks at runtime);
//   * exact alarm — so reminders fire on time. This one can NOT be
//     granted by a runtime dialog: requesting it opens the system
//     exact-alarm settings page and the state is re-checked when the
//     user comes back;
//   * location — GPS auto-detect in the Location picker.
//
// No new dependency: notifications + exact alarm go through the
// flutter_local_notifications plugin the app already uses
// (areNotificationsEnabled / requestNotificationsPermission /
// canScheduleExactNotifications / requestExactAlarmsPermission),
// location goes through the geolocator package the app already uses
// (via the existing [LocationProvider] seam in location_service.dart),
// and opening the app's system settings page is
// Geolocator.openAppSettings(). The `permission_handler` package was
// deliberately NOT added — every required check and request is
// available through those two.
//
// One mapping needs a note: neither plugin reports a notification
// "permanently denied" state directly — areNotificationsEnabled is a
// plain bool. Android stops showing the runtime dialog after the
// second denial and auto-denies later requests, so the service counts
// its own notification requests (persisted): never asked -> notAsked,
// one recorded denial -> denied, two recorded denials while still
// disabled -> permanentlyDenied. Location reports denied-forever
// directly from geolocator, and exact alarm has no permanently-denied
// state (its settings page is always reachable).
//
// All platform calls sit behind [PermissionPlatform], so tests can
// fake every permission state without touching the real platform.

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'location_service.dart';
import 'update_service.dart';

/// A permission the app asks for at launch.
enum AppPermission {
  /// Post notifications (reminders). Android 13+ runtime permission.
  notifications,

  /// Schedule exact alarms (reminders on time). System settings only.
  exactAlarm,

  /// Fine location (GPS auto-detect in the Location picker).
  location,
}

/// What a permission looks like, in the app's own words.
enum PermissionState {
  /// Granted.
  granted,

  /// Denied once — asking again is still allowed.
  denied,

  /// Denied for good — only the phone's Settings can turn it back on.
  permanentlyDenied,

  /// Never asked yet (by this app, through this service).
  notAsked,
}

/// The platform calls the permission flow needs, behind an interface
/// so tests can fake every permission state. The real implementation
/// is [DefaultPermissionPlatform]; tests use a fake (see
/// test/batch4_permissions_test.dart).
abstract class PermissionPlatform {
  /// Whether notifications are currently enabled for the app.
  Future<bool> areNotificationsEnabled();

  /// Show the runtime notification-permission dialog. Returns true
  /// when the permission ends up granted.
  Future<bool> requestNotificationsPermission();

  /// Whether exact alarms can currently be scheduled.
  Future<bool> canScheduleExactNotifications();

  /// Open the system exact-alarm settings page for this app (there
  /// is no runtime dialog for this permission). Returns true when
  /// exact alarms are allowed after the user comes back.
  Future<bool> requestExactAlarmsPermission();

  /// The current location permission, without prompting.
  Future<LocationPermissionState> checkLocationPermission();

  /// Show the runtime location-permission dialog.
  Future<LocationPermissionState> requestLocationPermission();

  /// Open the app's page in the phone's Settings.
  Future<bool> openAppSettings();
}

/// The real [PermissionPlatform]: flutter_local_notifications for
/// notifications + exact alarm, geolocator for location + app
/// settings. Every call is guarded — a platform failure degrades to
/// the safe default (false / denied) instead of throwing, so the
/// permission flow can never crash the launch.
class DefaultPermissionPlatform implements PermissionPlatform {
  DefaultPermissionPlatform({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  /// The location calls, reused from the Location picker's seam.
  final LocationProvider _location = const GeolocatorLocationProvider();

  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (kIsWeb || _initialized) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );
    _initialized = true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> areNotificationsEnabled() async {
    // No notification plugin on web.
    if (kIsWeb) return false;
    try {
      await _ensureInitialized();
      final android = _android;
      if (android != null) {
        return await android.areNotificationsEnabled() ?? false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> requestNotificationsPermission() async {
    // No notification permission to ask for on web.
    if (kIsWeb) return false;
    try {
      await _ensureInitialized();
      final android = _android;
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }
      final ios = _ios;
      if (ios != null) {
        return await ios.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> canScheduleExactNotifications() async {
    // Exact alarm is an Android concept; elsewhere there is nothing
    // to grant, so report it as allowed.
    if (kIsWeb) return true;
    try {
      await _ensureInitialized();
      final android = _android;
      if (android != null) {
        return await android.canScheduleExactNotifications() ?? true;
      }
      return true;
    } catch (_) {
      return true;
    }
  }

  @override
  Future<bool> requestExactAlarmsPermission() async {
    // On Android 12+ this opens the system exact-alarm settings page
    // and answers with the state when the user comes back; below that
    // (and elsewhere) exact alarms need no grant.
    if (kIsWeb) return true;
    try {
      await _ensureInitialized();
      final android = _android;
      if (android != null) {
        return await android.requestExactAlarmsPermission() ?? false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<LocationPermissionState> checkLocationPermission() async {
    try {
      return await _location.checkPermission();
    } catch (_) {
      return LocationPermissionState.denied;
    }
  }

  @override
  Future<LocationPermissionState> requestLocationPermission() async {
    try {
      return await _location.requestPermission();
    } catch (_) {
      return LocationPermissionState.denied;
    }
  }

  @override
  Future<bool> openAppSettings() async {
    try {
      return await Geolocator.openAppSettings();
    } catch (_) {
      return false;
    }
  }
}

/// Owns the launch-time permission flow and the Settings Permissions
/// row (Worker A watches this service).
///
/// [checkStatuses] reports each permission, [requestPermission] asks
/// for one (exact alarm opens its system settings page instead of a
/// runtime dialog), [openAppSettings] opens the app's system settings
/// page, and [shouldShowOnboarding]/[markOnboardingShown] gate the
/// launch flow: it shows on a fresh install, or after an update that
/// added a new permission since it was last shown.
///
/// The [platform] seam and the [prefs]/[version] overrides exist for
/// tests: pass a fake platform to drive every permission state
/// without touching the real platform, and a [SharedPreferences]
/// instance from [SharedPreferences.setMockInitialValues] to control
/// the persisted stamp.
class PermissionService extends ChangeNotifier {
  PermissionService({
    PermissionPlatform? platform,
    SharedPreferences? prefs,
    String? version,
  }) : _platform = platform ?? DefaultPermissionPlatform(),
       _prefs = prefs,
       _version = version ?? '$kAppVersion+$kAppBuildNumber';

  final PermissionPlatform _platform;

  /// Injected prefs (tests); null means lazy SharedPreferences.
  final SharedPreferences? _prefs;

  /// The build this service stamps the onboarding as shown for.
  final String _version;

  SharedPreferences? _cachedPrefs;

  /// Permissions the onboarding was last shown for (null = never
  /// shown). Owned by this service.
  static const String _kShownPermissionsKey = 'permission_onboarding_shown';

  /// Build the onboarding was last shown for. Owned by this service.
  static const String _kShownVersionKey =
      'permission_onboarding_shown_version';

  /// How many times the notification permission has been requested
  /// through this service (drives the denied -> permanentlyDenied
  /// mapping — see the file doc comment).
  static const String _kNotificationRequestsKey =
      'permission_notification_requests';

  /// Whether the exact-alarm settings page has been opened through
  /// this service (drives notAsked -> denied).
  static const String _kExactAlarmAskedKey = 'permission_exact_alarm_asked';

  /// Whether the location permission has been requested through this
  /// service (drives notAsked -> denied).
  static const String _kLocationAskedKey = 'permission_location_asked';

  Future<SharedPreferences> _sharedPrefs() async {
    return _cachedPrefs ??= _prefs ?? await SharedPreferences.getInstance();
  }

  /// The current state of every permission. Never throws — a
  /// platform failure for one permission reports it as notAsked so
  /// the UI offers to ask (which then fails gracefully too).
  Future<Map<AppPermission, PermissionState>> checkStatuses() async {
    return <AppPermission, PermissionState>{
      AppPermission.notifications: await _notificationState(),
      AppPermission.exactAlarm: await _exactAlarmState(),
      AppPermission.location: await _locationState(),
    };
  }

  Future<PermissionState> _notificationState() async {
    try {
      if (await _platform.areNotificationsEnabled()) {
        return PermissionState.granted;
      }
      final prefs = await _sharedPrefs();
      final requests = prefs.getInt(_kNotificationRequestsKey) ?? 0;
      if (requests == 0) return PermissionState.notAsked;
      if (requests >= 2) return PermissionState.permanentlyDenied;
      return PermissionState.denied;
    } catch (_) {
      return PermissionState.notAsked;
    }
  }

  Future<PermissionState> _exactAlarmState() async {
    try {
      if (await _platform.canScheduleExactNotifications()) {
        return PermissionState.granted;
      }
      final prefs = await _sharedPrefs();
      final asked = prefs.getBool(_kExactAlarmAskedKey) ?? false;
      // Exact alarm has no permanently-denied state: its settings
      // page is always reachable, so an asked-but-not-granted alarm
      // stays plain denied.
      return asked ? PermissionState.denied : PermissionState.notAsked;
    } catch (_) {
      return PermissionState.notAsked;
    }
  }

  Future<PermissionState> _locationState() async {
    try {
      final state = await _platform.checkLocationPermission();
      switch (state) {
        case LocationPermissionState.granted:
          return PermissionState.granted;
        case LocationPermissionState.deniedForever:
          return PermissionState.permanentlyDenied;
        case LocationPermissionState.denied:
          final prefs = await _sharedPrefs();
          final asked = prefs.getBool(_kLocationAskedKey) ?? false;
          return asked ? PermissionState.denied : PermissionState.notAsked;
      }
    } catch (_) {
      return PermissionState.notAsked;
    }
  }

  /// Ask for [permission] and return its state afterwards.
  ///
  /// Notifications and location show the runtime dialog; exact alarm
  /// opens the system exact-alarm settings page (it cannot be granted
  /// by a runtime dialog) and the state is re-checked on return. A
  /// denial is just reported — the caller never blocks on it. Never
  /// throws: a platform failure reports [PermissionState.denied].
  /// Notifies listeners so the Settings Permissions row refreshes.
  Future<PermissionState> requestPermission(AppPermission permission) async {
    try {
      final prefs = await _sharedPrefs();
      PermissionState state;
      switch (permission) {
        case AppPermission.notifications:
          await prefs.setInt(
            _kNotificationRequestsKey,
            (prefs.getInt(_kNotificationRequestsKey) ?? 0) + 1,
          );
          await _platform.requestNotificationsPermission();
          state = await _notificationState();
        case AppPermission.exactAlarm:
          await prefs.setBool(_kExactAlarmAskedKey, true);
          await _platform.requestExactAlarmsPermission();
          state = await _exactAlarmState();
        case AppPermission.location:
          await prefs.setBool(_kLocationAskedKey, true);
          await _platform.requestLocationPermission();
          state = await _locationState();
      }
      notifyListeners();
      return state;
    } catch (_) {
      return PermissionState.denied;
    }
  }

  /// Open the app's page in the phone's Settings (for
  /// permanently-denied permissions). Never throws.
  Future<void> openAppSettings() async {
    try {
      await _platform.openAppSettings();
    } catch (_) {
      // Opening Settings must never crash the flow.
    }
  }

  /// Whether the launch permission flow should be shown: true on a
  /// fresh install (never shown before) or after an update that added
  /// a NEW permission since it was last shown. Never throws — a
  /// storage failure reports false so the app just starts.
  Future<bool> shouldShowOnboarding() async {
    try {
      final prefs = await _sharedPrefs();
      final shown = prefs.getStringList(_kShownPermissionsKey);
      if (shown == null) return true;
      final shownSet = shown.toSet();
      return AppPermission.values.any((p) => !shownSet.contains(p.name));
    } catch (_) {
      return false;
    }
  }

  /// Persist that the launch permission flow was shown for the
  /// current build and the current permission set. Never throws.
  Future<void> markOnboardingShown() async {
    try {
      final prefs = await _sharedPrefs();
      await prefs.setStringList(
        _kShownPermissionsKey,
        AppPermission.values.map((p) => p.name).toList(),
      );
      await prefs.setString(_kShownVersionKey, _version);
    } catch (_) {
      // Persisting the stamp must never block entry into the app.
    }
  }
}
