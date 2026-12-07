// In-app update check: compares the running version against a JSON
// endpoint (or the GitHub Releases API as a fallback).
//
// [checkForUpdate] returns null only when the check succeeded and
// there is no newer version; it THROWS when the check itself fails
// (network / HTTP / parse error), so callers can tell "no update"
// apart from "could not check". The automatic startup check catches
// and stays silent; the manual Settings check reports the failure.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// No remote check URL is configured yet: the update-check endpoint
/// (or release feed) URL is set after the repository is created.
/// Pass an explicit [updateCheckUrl] to [checkForUpdate] meanwhile.
const String kDefaultUpdateCheckUrl = '';

/// GitHub repository used by the GitHub Releases fallback, in
/// "owner/repo" form.
const String kFallbackRepo = 'thantzinmyo/aio-myanmar-calendar';

/// The version this build reports when checking for updates.
/// Bump together with pubspec.yaml on every release.
const String kAppVersion = '1.4.1';

/// The build number this build reports when checking for updates.
/// Bump together with pubspec.yaml on every release.
const int kAppBuildNumber = 11;

/// SharedPreferences key holding the version whose auto-shown update
/// dialog the user dismissed without downloading. The automatic
/// check does not show the dialog again for this version (a newer
/// version still shows); the manual Settings check ignores it.
const String kAutoUpdateDismissedVersionKey =
    'auto_update_dismissed_version';

/// Whether the automatic (startup) update check may show the update
/// dialog for [latestVersion].
///
/// True when nothing was dismissed yet, or when [latestVersion] is
/// newer than the dismissed version — so a dismissed version is
/// never shown again, but any newer version is. Pure, unit-tested.
bool shouldShowAutoUpdate(String? dismissedVersion, String latestVersion) {
  final String dismissed = (dismissedVersion ?? '').trim();
  if (dismissed.isEmpty) return true;
  return compareVersions(dismissed, latestVersion) < 0;
}

/// The version recorded as dismissed by
/// [recordDismissedAutoUpdateVersion], or null when none was recorded.
String? readDismissedAutoUpdateVersion(SharedPreferences prefs) {
  return prefs.getString(kAutoUpdateDismissedVersionKey);
}

/// Records [version] as dismissed (see [shouldShowAutoUpdate]).
Future<void> recordDismissedAutoUpdateVersion(
  SharedPreferences prefs,
  String version,
) async {
  await prefs.setString(kAutoUpdateDismissedVersionKey, version);
}

/// Status line for the manual Settings update check. Pure.
///
/// [failed] is true when the check itself could not complete
/// (network / HTTP / parse error); [info] is the update when one
/// was found, null when the check succeeded and there is none.
String updateCheckStatusText({
  required bool failed,
  required AppUpdateInfo? info,
  required bool isMyanmar,
}) {
  if (failed) return isMyanmar ? 'စစ်ဆေး၍ မရပါ' : 'Check failed';
  if (info == null) {
    return isMyanmar
        ? 'နောက်ဆုံး version ဖြစ်ပါတယ်'
        : "You're on the latest version";
  }
  return isMyanmar
      ? 'Update အသစ်: ${info.latestVersion}'
      : 'Update available: ${info.latestVersion}';
}

/// Information about an available app update.
class AppUpdateInfo {
  final String latestVersion;
  final int latestBuildNumber;
  final String releaseNotes;
  final String apkUrl;

  /// Size in bytes of the APK asset, when the release lists it
  /// (0 = unknown). Used to verify a cached download before reuse.
  final int apkSize;
  final String releaseUrl;
  final bool forceUpdate;

  const AppUpdateInfo({
    required this.latestVersion,
    required this.latestBuildNumber,
    this.releaseNotes = '',
    this.apkUrl = '',
    this.apkSize = 0,
    this.releaseUrl = '',
    this.forceUpdate = false,
  });

  factory AppUpdateInfo.fromJson(Map<String, dynamic> json) {
    return AppUpdateInfo(
      latestVersion:
          json['latestVersion'] as String? ??
          json['latest_version'] as String? ??
          '',
      latestBuildNumber: json['latestBuildNumber'] is int
          ? json['latestBuildNumber'] as int
          : int.tryParse(
                  '${json['latestBuildNumber'] ?? json['latest_build_number'] ?? 0}',
                ) ??
                0,
      releaseNotes:
          json['releaseNotes'] as String? ??
          json['release_notes'] as String? ??
          '',
      apkUrl: json['apkUrl'] as String? ?? json['apk_url'] as String? ?? '',
      apkSize: json['apkSize'] is int
          ? json['apkSize'] as int
          : int.tryParse(
                  '${json['apkSize'] ?? json['apk_size'] ?? 0}',
                ) ??
                0,
      releaseUrl:
          json['releaseUrl'] as String? ?? json['release_url'] as String? ?? '',
      forceUpdate: json['forceUpdate'] == true || json['force_update'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'latestVersion': latestVersion,
      'latestBuildNumber': latestBuildNumber,
      'releaseNotes': releaseNotes,
      'apkUrl': apkUrl,
      'apkSize': apkSize,
      'releaseUrl': releaseUrl,
      'forceUpdate': forceUpdate,
    };
  }
}

/// Pick the APK asset to download from a GitHub release's asset list.
///
/// Prefers the universal build (`app-release.apk`, works on every
/// device) and falls back to the first `.apk` asset only when the
/// universal one is missing. Returns null when no `.apk` asset exists.
/// Pure, so it is unit-tested directly.
Map<String, dynamic>? selectApkAsset(List<Object?> assets) {
  Map<String, dynamic>? firstApk;
  for (final Object? asset in assets) {
    if (asset is! Map<String, dynamic>) continue;
    final String name = '${asset['name'] ?? ''}';
    if (!name.toLowerCase().endsWith('.apk')) continue;
    firstApk ??= asset;
    if (name == 'app-release.apk') return asset;
  }
  return firstApk;
}

/// Clean a GitHub release body for display in the update dialog.
///
/// GitHub bodies are raw markdown and have bitten us before: the
/// v1.1.1 notes carried the "**Full Changelog**" line three times
/// because the release job ran more than once. This strips markdown
/// bold/heading markers, unwraps `[text](url)` links to plain text,
/// drops empty lines, and drops duplicate lines (keeping the first
/// occurrence) — so a repeated changelog line shows once at most.
/// Never throws; an empty or blank body yields ''.
String cleanReleaseNotes(String raw) {
  final List<String> kept = <String>[];
  final Set<String> seen = <String>{};
  for (final String line in raw.split('\n')) {
    var text = line.trim();
    if (text.isEmpty) continue;
    // Headings ("## What's Changed") become plain text.
    while (text.startsWith('#')) {
      text = text.substring(1).trimLeft();
    }
    // Bold markers, inline code ticks and list bullets are dropped;
    // the words stay.
    text = text.replaceAll('**', '').replaceAll('`', '');
    if (text.startsWith('- ') || text.startsWith('* ')) {
      text = text.substring(2);
    }
    // [label](url) -> label. A bare URL stays as-is.
    text = text.replaceAllMapped(
      RegExp(r'\[([^\]]*)\]\([^)]*\)'),
      (Match m) => m.group(1) ?? '',
    );
    text = text.trim();
    if (text.isEmpty) continue;
    if (!seen.add(text)) continue;
    kept.add(text);
  }
  return kept.join('\n');
}

/// Compare two semantic version strings.
///
/// Returns -1 when [a] < [b], 0 when equal, 1 when [a] > [b].
/// A build suffix after '+' (e.g. "1.0.0+1") is ignored, a leading
/// "v"/"V" is ignored, missing segments count as 0, and non-numeric
/// segments count as 0, so "1.2" == "1.2.0" and "1.2.0" < "1.10.0".
int compareVersions(String a, String b) {
  List<int> parse(String version) {
    String cleaned = version.trim();
    if (cleaned.startsWith('v') || cleaned.startsWith('V')) {
      cleaned = cleaned.substring(1);
    }
    // Ignore the build suffix after '+'.
    final int plus = cleaned.indexOf('+');
    if (plus >= 0) cleaned = cleaned.substring(0, plus);
    // Ignore any pre-release suffix after '-' for the numeric compare;
    // the numeric segments decide the ordering.
    final int dash = cleaned.indexOf('-');
    if (dash >= 0) cleaned = cleaned.substring(0, dash);
    if (cleaned.isEmpty) return <int>[];
    return cleaned
        .split('.')
        .map((String part) => int.tryParse(part.trim()) ?? 0)
        .toList();
  }

  final List<int> aParts = parse(a);
  final List<int> bParts = parse(b);
  final int length = aParts.length > bParts.length
      ? aParts.length
      : bParts.length;
  for (int i = 0; i < length; i++) {
    final int aValue = i < aParts.length ? aParts[i] : 0;
    final int bValue = i < bParts.length ? bParts[i] : 0;
    if (aValue < bValue) return -1;
    if (aValue > bValue) return 1;
  }
  return 0;
}

/// True when [latest] is a newer version than [current].
bool isUpdateAvailable(String current, String latest) {
  if (latest.trim().isEmpty) return false;
  return compareVersions(current, latest) < 0;
}

int _parseBuildNumber(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) {
    // A tag like "v1.2.3+5" carries the build number after '+'.
    final int plus = value.indexOf('+');
    if (plus >= 0) return int.tryParse(value.substring(plus + 1)) ?? 0;
    return int.tryParse(value.trim()) ?? 0;
  }
  return 0;
}

String _stripVersionPrefix(String tag) {
  String cleaned = tag.trim();
  if (cleaned.startsWith('v') || cleaned.startsWith('V')) {
    cleaned = cleaned.substring(1);
  }
  return cleaned;
}

/// Fetch update information and return it only when an update is
/// actually available (or forced).
///
/// Returns null when the check succeeded and there is no update.
/// THROWS when the check itself fails (network error, non-2xx HTTP
/// status, unparsable response) — callers that must stay silent
/// (the automatic startup check) catch and ignore it; the manual
/// Settings check reports it as "check failed".
///
/// When [updateCheckUrl] is given (or [kDefaultUpdateCheckUrl] is
/// non-empty) that JSON endpoint is used. It is expected to return
/// keys: `latest_version`, `latest_build_number`, `min_build_number`,
/// `force_update`, `release_notes`, `apk_url`, `release_url`.
/// Otherwise the GitHub Releases API for [kFallbackRepo] is used and
/// `tag_name`, `body`, `html_url` and the `.apk` asset are parsed.
Future<AppUpdateInfo?> checkForUpdate({
  required String currentVersion,
  required int currentBuildNumber,
  String? updateCheckUrl,
}) async {
  // Web has no APK to install: the in-app update check is Android
  // only and is skipped entirely here (the Settings row is hidden
  // on web too — see settings_screen.dart).
  if (kIsWeb) return null;
  final String url = (updateCheckUrl ?? kDefaultUpdateCheckUrl).trim();
  if (url.isNotEmpty) {
    return await _checkCustomUrl(
      url,
      currentVersion: currentVersion,
      currentBuildNumber: currentBuildNumber,
    );
  }
  return await _checkGitHubReleases(
    currentVersion: currentVersion,
    currentBuildNumber: currentBuildNumber,
  );
}

Future<AppUpdateInfo?> _checkCustomUrl(
  String url, {
  required String currentVersion,
  required int currentBuildNumber,
}) async {
  final http.Response response = await http
      .get(
        Uri.parse(url),
        headers: <String, String>{'Accept': 'application/json'},
      )
      .timeout(const Duration(seconds: 10));
  if (response.statusCode < 200 || response.statusCode >= 300) {
    throw StateError(
      'Update check failed (HTTP ${response.statusCode})',
    );
  }
  final Object? decoded = jsonDecode(response.body);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Update check response is not a JSON object');
  }

  final String latestVersion =
      '${decoded['latest_version'] ?? decoded['latestVersion'] ?? ''}';
  if (latestVersion.isEmpty) {
    throw const FormatException('Update check response has no version');
  }

  final int latestBuild = _parseBuildNumber(
    decoded['latest_build_number'] ?? decoded['latestBuildNumber'],
  );
  final int minBuild = _parseBuildNumber(
    decoded['min_build_number'] ?? decoded['minBuildNumber'],
  );
  bool forceUpdate =
      decoded['force_update'] == true || decoded['forceUpdate'] == true;
  if (minBuild > 0 && currentBuildNumber < minBuild) {
    forceUpdate = true;
  }

  final bool available =
      isUpdateAvailable(currentVersion, latestVersion) ||
      (latestBuild > 0 && latestBuild > currentBuildNumber) ||
      forceUpdate;
  if (!available) return null;

  return AppUpdateInfo(
    latestVersion: _stripVersionPrefix(latestVersion),
    latestBuildNumber: latestBuild,
    releaseNotes:
        '${decoded['release_notes'] ?? decoded['releaseNotes'] ?? ''}',
    apkUrl: '${decoded['apk_url'] ?? decoded['apkUrl'] ?? ''}',
    apkSize: decoded['apk_size'] is int
        ? decoded['apk_size'] as int
        : int.tryParse('${decoded['apk_size'] ?? decoded['apkSize'] ?? 0}') ??
              0,
    releaseUrl: '${decoded['release_url'] ?? decoded['releaseUrl'] ?? ''}',
    forceUpdate: forceUpdate,
  );
}

Future<AppUpdateInfo?> _checkGitHubReleases({
  required String currentVersion,
  required int currentBuildNumber,
}) async {
  final Uri uri = Uri.parse(
    'https://api.github.com/repos/$kFallbackRepo/releases/latest',
  );
  final http.Response response = await http
      .get(
        uri,
        headers: <String, String>{
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'aio-myanmar-calendar',
        },
      )
      .timeout(const Duration(seconds: 10));
  if (response.statusCode < 200 || response.statusCode >= 300) {
    throw StateError(
      'Update check failed (HTTP ${response.statusCode})',
    );
  }
  final Object? decoded = jsonDecode(response.body);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Update check response is not a JSON object');
  }

  final String tag = '${decoded['tag_name'] ?? ''}';
  if (tag.isEmpty) {
    throw const FormatException('Release has no tag');
  }
  final String latestVersion = _stripVersionPrefix(tag);
  final int latestBuild = _parseBuildNumber(tag);

  String apkUrl = '';
  int apkSize = 0;
  final Object? assets = decoded['assets'];
  if (assets is List) {
    final Map<String, dynamic>? chosen = selectApkAsset(assets);
    if (chosen != null) {
      apkUrl = '${chosen['browser_download_url'] ?? ''}';
      final Object? size = chosen['size'];
      apkSize = size is int
          ? size
          : int.tryParse('$size') ?? 0;
    }
  }

  final bool available =
      isUpdateAvailable(currentVersion, latestVersion) ||
      (latestBuild > 0 && latestBuild > currentBuildNumber);
  if (!available) return null;

  return AppUpdateInfo(
    latestVersion: latestVersion,
    latestBuildNumber: latestBuild,
    releaseNotes: '${decoded['body'] ?? ''}',
    apkUrl: apkUrl,
    apkSize: apkSize,
    releaseUrl: '${decoded['html_url'] ?? ''}',
    forceUpdate: false,
  );
}
