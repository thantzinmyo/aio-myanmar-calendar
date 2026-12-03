// In-app updater: downloads a release APK inside the app (with
// progress + cancel) and opens the Android system installer for it.
//
// No external browser is involved. The APK lives in the app cache
// under aio-update/app-<version>.apk so a repeat tap for the same
// version reuses the download instead of fetching it again.

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Thrown when the user cancels a download.
class ApkDownloadCancelled implements Exception {
  const ApkDownloadCancelled();
}

/// One progress sample of an in-progress APK download.
class ApkDownloadProgress {
  /// Bytes received so far.
  final int receivedBytes;

  /// Total bytes when the server sent a content length, else 0.
  final int totalBytes;

  const ApkDownloadProgress(this.receivedBytes, this.totalBytes);

  /// 0.0–1.0 while the total is known, else 0.0 (indeterminate).
  double get fraction =>
      totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : 0.0;

  /// Whole percent, 0–100.
  int get percent => (fraction * 100).round();

  /// "12.3 MB / 63.1 MB" (total shows "..." while unknown).
  String get sizeLabel => '${_human(receivedBytes)} / '
      '${totalBytes > 0 ? _human(totalBytes) : '...'}';

  static String _human(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// Downloads release APKs into the app cache and installs them.
///
/// The download runs through a streamed [http] request so progress is
/// reported per chunk and [cancelDownload] aborts it promptly: the
/// HTTP client is closed, the stream fails, and the partial file is
/// deleted.
class AppUpdater {
  AppUpdater({MethodChannel? installChannel})
      : _installChannel =
            installChannel ?? const MethodChannel('aio.calendar/install');

  final MethodChannel _installChannel;

  http.Client? _activeClient;
  bool _cancelRequested = false;

  /// Cache file for [version], e.g. `.../aio-update/app-1.1.5.apk`.
  Future<File> apkFileForVersion(String version) async {
    final Directory dir = await _updateDir();
    return File('${dir.path}/app-$version.apk');
  }

  Future<Directory> _updateDir() async {
    final Directory tmp = await getTemporaryDirectory();
    final Directory dir = Directory('${tmp.path}/aio-update');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// The cached APK for [version] when it exists and its size matches
  /// [expectedSize] (0 = size unknown, any existing file is accepted).
  /// Returns null otherwise — the caller must download.
  Future<File?> cachedApk({
    required String version,
    required int expectedSize,
  }) async {
    final File file = await apkFileForVersion(version);
    if (!await file.exists()) return null;
    if (expectedSize > 0 && await file.length() != expectedSize) {
      return null;
    }
    return file;
  }

  /// Asks the in-flight download (if any) to stop. [downloadApk]
  /// throws [ApkDownloadCancelled] and the partial file is deleted.
  void cancelDownload() {
    _cancelRequested = true;
    _activeClient?.close();
  }

  /// Downloads the APK at [url] into the version cache, calling
  /// [onProgress] after every chunk. Returns the downloaded file.
  ///
  /// Throws [ApkDownloadCancelled] on cancel (partial file deleted)
  /// and rethrows any other failure after deleting the partial file,
  /// so a later tap always retries from scratch.
  Future<File> downloadApk({
    required String url,
    required String version,
    required void Function(ApkDownloadProgress progress) onProgress,
    http.Client? client,
  }) async {
    _cancelRequested = false;
    final http.Client httpClient = client ?? http.Client();
    _activeClient = httpClient;
    final File file = await apkFileForVersion(version);
    final IOSink sink = file.openWrite();
    bool sinkClosed = false;
    Future<void> closeSink() async {
      if (!sinkClosed) {
        sinkClosed = true;
        await sink.close();
      }
    }

    try {
      final http.StreamedResponse response = await httpClient.send(
        http.Request('GET', Uri.parse(url)),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'Download failed (HTTP ${response.statusCode})',
          uri: Uri.parse(url),
        );
      }
      final int total = response.contentLength ?? 0;
      int received = 0;
      await for (final List<int> chunk in response.stream) {
        if (_cancelRequested) throw const ApkDownloadCancelled();
        received += chunk.length;
        sink.add(chunk);
        onProgress(ApkDownloadProgress(received, total));
      }
      await closeSink();
      if (_cancelRequested) throw const ApkDownloadCancelled();
      return file;
    } catch (e) {
      await closeSink();
      if (await file.exists()) await file.delete();
      if (_cancelRequested || e is ApkDownloadCancelled) {
        throw const ApkDownloadCancelled();
      }
      rethrow;
    } finally {
      _activeClient = null;
      if (client == null) httpClient.close();
    }
  }

  /// Whether this app may install packages from unknown sources
  /// (Android 8+). True on older Android and on non-Android
  /// platforms, where the check does not apply.
  Future<bool> canInstallUnknownSources() async {
    if (!Platform.isAndroid) return true;
    try {
      final Object? ok = await _installChannel.invokeMethod<bool>(
        'canInstallUnknownSources',
      );
      return ok == true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Opens the system Settings page where the user grants this app
  /// the "install unknown apps" permission (Android 8+). No-op
  /// elsewhere.
  Future<void> openUnknownSourcesSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _installChannel.invokeMethod<void>('openUnknownSourcesSettings');
    } on PlatformException {
      // The caller shows the failure itself.
    } on MissingPluginException {
      // The caller shows the failure itself.
    }
  }

  /// Opens the Android system installer for [apk] through the
  /// `aio.calendar/install` channel: MainActivity builds a
  /// FileProvider URI for the file and fires the install intent.
  /// Returns true when the installer was launched; throws
  /// [StateError] with a readable message when it could not be
  /// opened. Off Android the channel is absent, so this throws a
  /// [StateError] there too (the caller shows the message).
  Future<bool> installApk(File apk) async {
    try {
      final Object? launched = await _installChannel.invokeMethod<bool>(
        'installApk',
        <String, Object>{'path': apk.path},
      );
      if (launched == true) return true;
      throw StateError('Could not open the installer.');
    } on PlatformException catch (e) {
      throw StateError('Could not open the installer: ${e.message}');
    } on MissingPluginException {
      throw StateError(
        'Could not open the installer: install channel unavailable.',
      );
    }
  }
}
