/// Web stub for the daily widget refresh: no home widgets on web,
// so scheduling is a no-op. Compiled instead of widget_refresh_io.dart
// on web (see widget_refresh.dart) so the web build never imports
/// workmanager.
class WidgetRefresh {
  static Future<void> scheduleDaily() async {}
}
