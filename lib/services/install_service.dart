// One-tap PWA install, split by platform.
//
// The `beforeinstallprompt` event only exists on web (Chrome/Edge on
// Android and desktop). The web variant calls the three plain JS
// functions defined in `web/index.html` (`aioCanInstall`,
// `aioPromptInstall`, `aioIsStandalone`); every other platform gets
// the stub, which always reports unavailable — there is no browser
// install prompt to show there.
export 'install_service_stub.dart'
    if (dart.library.js_interop) 'install_service_web.dart';
