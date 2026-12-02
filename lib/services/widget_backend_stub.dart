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

  static Future<void> requestPinWidget({
    String? name,
    String? androidName,
    String? qualifiedAndroidName,
  }) async {}

  static Future<Uri?> initiallyLaunchedFromHomeWidget() async => null;

  static Stream<Uri?> get widgetClicked => const Stream<Uri?>.empty();
}
