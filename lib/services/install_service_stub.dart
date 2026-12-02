// Non-web side of `install_service.dart`: no browser install prompt
// exists on Android/iOS, so the PWA install button never shows.

/// Always false off web: there is no `beforeinstallprompt` to capture.
class InstallService {
  static bool get canInstall => false;

  static bool get isStandalone => false;

  /// Never called off web (the button is hidden); returns
  /// 'unavailable' for completeness.
  static Future<String> promptInstall() async => 'unavailable';
}
