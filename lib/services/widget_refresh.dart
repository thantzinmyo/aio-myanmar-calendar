// Daily background refresh for the home widgets.
//
// The native widgets only re-render what Dart saved, and the system never
// refreshes them on its own (updatePeriodMillis is 0 by design), so a
// widget placed on Monday would still show Monday on Friday if the app
// was never opened. A WorkManager periodic task (~once a day, just after
// midnight) runs [WidgetService.updateTodayWidget] in a background
// isolate, so the data stays current without opening the app and without
// waking the phone often.
//
// Split by platform like widget_backend.dart: workmanager has no web
// implementation, so the web build compiles the stub instead and never
// sees the plugin import.
export 'widget_refresh_io.dart'
    if (dart.library.js_interop) 'widget_refresh_stub.dart';
