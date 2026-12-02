// Platform file save/share, split by platform.
//
// On native platforms a file is written to the temp directory and
// shared with the system share sheet (the previous behaviour). On
// web there is no filesystem or share sheet for files, so saving
// triggers a browser download instead and sharing is a no-op.
// See `platform_file_io.dart` / `platform_file_web.dart`.
export 'platform_file_io.dart'
    if (dart.library.js_interop) 'platform_file_web.dart';
