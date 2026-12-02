// Web side of `install_service.dart`: calls the plain JS functions
// defined in `web/index.html` through `dart:js_interop` (the JS
// interop layer the `web` package is built on).
//
// Every call is guarded: if the functions are absent (an older
// index.html served from cache, or a browser without
// `beforeinstallprompt`), the call throws and we report unavailable
// instead of crashing.

import 'dart:js_interop';

@JS('aioCanInstall')
external bool? _jsCanInstall();

@JS('aioPromptInstall')
external JSPromise<JSString> _jsPromptInstall();

@JS('aioIsStandalone')
external bool? _jsIsStandalone();

/// One-tap PWA install on web (Chrome/Edge). The button only appears
/// once Chrome has fired `beforeinstallprompt` and stored the event;
/// on iOS Safari (no such event) this stays false and the landing site
/// carries the Share → Add to Home Screen note instead.
class InstallService {
  /// True when a deferred install prompt is stored and the app is not
  /// already running standalone (installed).
  static bool get canInstall {
    try {
      return _jsCanInstall() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// True when the app was launched from the home screen.
  static bool get isStandalone {
    try {
      return _jsIsStandalone() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Shows the browser install prompt. Resolves with the user's
  /// choice: 'accepted', 'dismissed', or 'unavailable' when no prompt
  /// was stored. The prompt can only be shown once per captured event.
  static Future<String> promptInstall() async {
    try {
      final outcome = await _jsPromptInstall().toDart;
      return outcome.toDart;
    } catch (_) {
      return 'unavailable';
    }
  }
}
