// Home-widget backend, split by platform.
//
// `home_widget` has no web implementation — its Dart code imports
// `dart:io`, so a plain import breaks the web build. On native
// platforms the real plugin is used; on web a stub with the same
// static API (all no-ops) is compiled instead, so `lib/` never
// imports the plugin directly. See `widget_service.dart`.
export 'package:home_widget/home_widget.dart'
    if (dart.library.js_interop) 'widget_backend_stub.dart';
