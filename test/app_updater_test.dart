import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:aio_myanmar_calendar/screens/whats_new_screen.dart';
import 'package:aio_myanmar_calendar/services/app_updater.dart';
import 'package:aio_myanmar_calendar/services/update_service.dart';

/// A fake HTTP client that streams [chunks] with a small delay between
/// them, so a test can cancel mid-download. [close] makes the stream
/// fail, like a real client whose connection was closed.
class FakeStreamingClient extends http.BaseClient {
  FakeStreamingClient(
    this.chunks, {
    this.statusCode = 200,
    this.contentLength,
  });

  final List<List<int>> chunks;
  final int statusCode;
  final int? contentLength;
  bool closed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    return http.StreamedResponse(
      _stream(),
      statusCode,
      contentLength:
          contentLength ??
          chunks.fold<int>(0, (int sum, List<int> c) => sum + c.length),
      request: request,
    );
  }

  Stream<List<int>> _stream() async* {
    for (final List<int> chunk in chunks) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      if (closed) throw http.ClientException('Connection closed');
      yield chunk;
    }
  }

  @override
  void close() {
    closed = true;
    super.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    // path_provider has no real plugin in `flutter test`; point the
    // temp dir at the host temp dir so cache/download tests can run.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (MethodCall call) async {
            if (call.method == 'getTemporaryDirectory') {
              return Directory.systemTemp.path;
            }
            return null;
          },
        );
  });

  tearDown(() async {
    // Clean up any version cache files the tests created.
    final Directory dir = Directory(
      '${Directory.systemTemp.path}/aio-update',
    );
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  group('cleanReleaseNotes', () {
    test('strips bold markers and dedupes repeated lines', () {
      const String raw =
          '**Full Changelog**: https://github.com/x/compare/v1.1.0...v1.1.1\n'
          '\n'
          '**Full Changelog**: https://github.com/x/compare/v1.1.0...v1.1.1\n'
          '\n'
          '**Full Changelog**: https://github.com/x/compare/v1.1.0...v1.1.1';
      expect(
        cleanReleaseNotes(raw),
        'Full Changelog: https://github.com/x/compare/v1.1.0...v1.1.1',
      );
    });

    test('unwraps markdown links and strips headings', () {
      const String raw =
          "## What's Changed\n"
          '- Fixed [the widget](https://example.com) crash\n'
          '- `code` tick cleanup';
      expect(
        cleanReleaseNotes(raw),
        "What's Changed\nFixed the widget crash\ncode tick cleanup",
      );
    });

    test('empty or blank body yields empty string', () {
      expect(cleanReleaseNotes(''), '');
      expect(cleanReleaseNotes('\n\n  \n'), '');
    });
  });

  group('changelogForVersion', () {
    test('prefers the local entry when one exists for the version', () {
      final UpdateChangelog notes = changelogForVersion(
        '1.1.2',
        '**Full Changelog**: https://github.com/x/compare/v1.1.1...v1.1.2',
      );
      expect(notes.headline, contains('In-app updates'));
      expect(notes.points.length, 3);
      expect(notes.fullChangelogUrl, isNull);
    });

    test('leading v in the version is ignored', () {
      expect(findWhatsNewEntry('v1.1.1'), isNotNull);
      expect(findWhatsNewEntry('9.9.9'), isNull);
    });

    test('falls back to the cleaned body with the changelog URL once', () {
      const String raw =
          '**Full Changelog**: https://github.com/x/compare/v1.0.0...v9.9.9\n'
          '- First change\n'
          '- Second change\n'
          '**Full Changelog**: https://github.com/x/compare/v1.0.0...v9.9.9';
      final UpdateChangelog notes = changelogForVersion('9.9.9', raw);
      expect(notes.headline, isEmpty);
      expect(notes.points, <String>['First change', 'Second change']);
      expect(
        notes.fullChangelogUrl,
        'https://github.com/x/compare/v1.0.0...v9.9.9',
      );
    });

    test('empty body with no local entry yields no points', () {
      final UpdateChangelog notes = changelogForVersion('9.9.9', '');
      expect(notes.points, isEmpty);
      expect(notes.fullChangelogUrl, isNull);
    });
  });

  group('selectApkAsset', () {
    test('prefers the universal APK even when listed after splits', () {
      final List<Object?> assets = <Object?>[
        <String, dynamic>{
          'name': 'app-arm64-v8a-release.apk',
          'browser_download_url': 'https://example.com/arm64.apk',
        },
        <String, dynamic>{
          'name': 'app-release.apk',
          'browser_download_url': 'https://example.com/universal.apk',
        },
        <String, dynamic>{
          'name': 'app-release.aab',
          'browser_download_url': 'https://example.com/app.aab',
        },
      ];
      final Map<String, dynamic>? chosen = selectApkAsset(assets);
      expect(chosen?['name'], 'app-release.apk');
      expect(
        chosen?['browser_download_url'],
        'https://example.com/universal.apk',
      );
    });

    test('falls back to the first APK when no universal build exists', () {
      final List<Object?> assets = <Object?>[
        <String, dynamic>{'name': 'app-arm64-v8a-release.apk'},
        <String, dynamic>{'name': 'app-x86_64-release.apk'},
      ];
      expect(selectApkAsset(assets)?['name'], 'app-arm64-v8a-release.apk');
    });

    test('returns null when no APK asset exists', () {
      expect(
        selectApkAsset(<Object?>[
          <String, dynamic>{'name': 'app-release.aab'},
          'not-a-map',
        ]),
        isNull,
      );
    });
  });

  group('ApkDownloadProgress', () {
    test('fraction, percent and size label', () {
      const ApkDownloadProgress half = ApkDownloadProgress(5 * 1024 * 1024, 10 * 1024 * 1024);
      expect(half.fraction, 0.5);
      expect(half.percent, 50);
      expect(half.sizeLabel, '5.0 MB / 10.0 MB');

      const ApkDownloadProgress done = ApkDownloadProgress(63 * 1024 * 1024, 63 * 1024 * 1024);
      expect(done.percent, 100);
      expect(done.sizeLabel, '63.0 MB / 63.0 MB');
    });

    test('unknown total is indeterminate', () {
      const ApkDownloadProgress p = ApkDownloadProgress(1024, 0);
      expect(p.fraction, 0.0);
      expect(p.percent, 0);
      expect(p.sizeLabel, '1.0 KB / ...');
    });
  });

  group('AppUpdater downloads', () {
    test('writes the file and reports progress', () async {
      final AppUpdater updater = AppUpdater();
      final List<ApkDownloadProgress> seen = <ApkDownloadProgress>[];
      final File file = await updater.downloadApk(
        url: 'https://example.com/app-release.apk',
        version: '9.9.9-test-ok',
        onProgress: seen.add,
        client: FakeStreamingClient(<List<int>>[
          <int>[1, 2, 3],
          <int>[4, 5],
        ]),
      );
      expect(await file.exists(), isTrue);
      expect(await file.readAsBytes(), <int>[1, 2, 3, 4, 5]);
      expect(seen, isNotEmpty);
      expect(seen.last.receivedBytes, 5);
      expect(seen.last.totalBytes, 5);
      expect(seen.last.percent, 100);
    });

    test('cancel deletes the partial file', () async {
      final AppUpdater updater = AppUpdater();
      final Completer<void> firstChunk = Completer<void>();
      final Future<File> future = updater.downloadApk(
        url: 'https://example.com/app-release.apk',
        version: '9.9.9-test-cancel',
        onProgress: (_) {
          if (!firstChunk.isCompleted) firstChunk.complete();
        },
        client: FakeStreamingClient(<List<int>>[
          List<int>.filled(1024, 1),
          List<int>.filled(1024, 2),
          List<int>.filled(1024, 3),
          List<int>.filled(1024, 4),
          List<int>.filled(1024, 5),
        ]),
      );
      await firstChunk.future;
      updater.cancelDownload();
      await expectLater(future, throwsA(isA<ApkDownloadCancelled>()));
      final File file = await updater.apkFileForVersion(
        '9.9.9-test-cancel',
      );
      expect(await file.exists(), isFalse);
    });

    test('HTTP error deletes the partial file', () async {
      final AppUpdater updater = AppUpdater();
      await expectLater(
        updater.downloadApk(
          url: 'https://example.com/app-release.apk',
          version: '9.9.9-test-404',
          onProgress: (_) {},
          client: FakeStreamingClient(
            <List<int>>[<int>[1]],
            statusCode: 404,
          ),
        ),
        throwsA(isA<HttpException>()),
      );
      final File file = await updater.apkFileForVersion('9.9.9-test-404');
      expect(await file.exists(), isFalse);
    });

    test('cached APK is reused when the size matches', () async {
      final AppUpdater updater = AppUpdater();
      final File file = await updater.apkFileForVersion('9.9.9-test-cache');
      await file.writeAsBytes(<int>[1, 2, 3]);
      expect(
        await updater.cachedApk(
          version: '9.9.9-test-cache',
          expectedSize: 3,
        ),
        isNotNull,
      );
      // Wrong size: the cache is stale, download again.
      expect(
        await updater.cachedApk(
          version: '9.9.9-test-cache',
          expectedSize: 99,
        ),
        isNull,
      );
      expect(
        await updater.cachedApk(
          version: '9.9.9-test-missing',
          expectedSize: 3,
        ),
        isNull,
      );
    });

    test('unknown-sources check is allowed off Android', () async {
      // The test host is not Android, where the check does not apply.
      expect(await AppUpdater().canInstallUnknownSources(), isTrue);
    });
  });

  group('AppUpdater installApk', () {
    const MethodChannel installChannel =
        MethodChannel('aio.calendar/install');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(installChannel, null);
    });

    test('opens the installer through the channel with the APK path',
        () async {
      final List<MethodCall> calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(installChannel,
              (MethodCall call) async {
        calls.add(call);
        return true;
      });
      final AppUpdater updater = AppUpdater();
      final File file = await updater.apkFileForVersion(
        '9.9.9-test-install',
      );
      await file.writeAsBytes(<int>[1, 2, 3]);
      expect(await updater.installApk(file), isTrue);
      expect(calls, hasLength(1));
      expect(calls.single.method, 'installApk');
      expect(
        (calls.single.arguments as Map<Object?, Object?>)['path'],
        file.path,
      );
    });

    test('throws StateError when the channel reports a failure', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(installChannel,
              (MethodCall call) async {
        throw PlatformException(code: 'INSTALL_FAILED', message: 'nope');
      });
      final AppUpdater updater = AppUpdater();
      final File file = await updater.apkFileForVersion(
        '9.9.9-test-install',
      );
      await file.writeAsBytes(<int>[1, 2, 3]);
      await expectLater(updater.installApk(file), throwsStateError);
    });

    test('throws StateError when no install channel handler exists',
        () async {
      // No mock registered: the test host has no such plugin, so the
      // channel call fails and installApk reports it as a StateError.
      final AppUpdater updater = AppUpdater();
      final File file = await updater.apkFileForVersion(
        '9.9.9-test-install',
      );
      await file.writeAsBytes(<int>[1, 2, 3]);
      await expectLater(updater.installApk(file), throwsStateError);
    });
  });
}
