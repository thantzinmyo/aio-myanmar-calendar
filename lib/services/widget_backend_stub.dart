// Web stub for `package:home_widget/home_widget.dart`.
//
// Only compiled on web (see `widget_backend.dart`). Mirrors the
// subset of the `HomeWidget` static API the app uses; every call is
// a no-op because the web build has no home widgets. Android
// behaviour is untouched — the real plugin is used there.

/// No-op stand-in for the `home_widget` plugin on web.
class HomeWidget {
  static Future<bool?> saveWidgetData<T>(
    String id,
    T? data, {
    bool deleteFile = true,
    String? appGroupId,
  }) async => false;

  static Future<bool?> updateWidget({
    String? name,
    String? androidName,
    String? iOSName,
    String? qualifiedAndroidName,
  }) async => false;

  static Future<bool?> isRequestPinWidgetSupported() async => false;

  // Added in v1.1.1 (widget verify + installed-count) — the stub was
  // missed then, which broke the web build (dart2js takes this branch
  // while `flutter analyze` takes the real plugin branch, so analyze
  // stayed green). Keep this stub in sync with every HomeWidget API
  // the app uses, or the web build fails again the same way.
  static Future<T?> getWidgetData<T>(
    String id, {
    T? defaultValue,
    String? appGroupId,
  }) async => defaultValue;

  static Future<List<HomeWidgetInfo>> getInstalledWidgets() async =>
      <HomeWidgetInfo>[];

  static Future<void> requestPinWidget({
    String? name,
    String? androidName,
    String? qualifiedAndroidName,
  }) async {}

  static Future<Uri?> initiallyLaunchedFromHomeWidget() async => null;

  static Stream<Uri?> get widgetClicked => const Stream<Uri?>.empty();
}

/// No-op stand-in for the plugin's `HomeWidgetInfo` on web.
/// Only `androidClassName` is read by the app (installed-widget count);
/// the list is always empty on web anyway.
class HomeWidgetInfo {
  final String? androidClassName;
  const HomeWidgetInfo({this.androidClassName});
}
