// Update dialog + in-app download/install flow, shared by the manual
// Settings check and the automatic startup check.
//
// The dialog content is identical on both paths (the app's own local
// changelog entry wins; otherwise the GitHub body is cleaned up).
// Only the trigger differs: Settings updates its status line and
// always shows the dialog, while the startup check stays silent
// unless an update was found and not already dismissed.

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../screens/whats_new_screen.dart';
import '../services/app_updater.dart';
import '../services/settings_service.dart';
import '../services/update_service.dart';
import 'glass_card.dart';

/// Shows the "update available" dialog for [info].
///
/// Returns true when the user taps Download, false when they tap
/// Later, and null when the dialog is dismissed another way (back
/// button / tap outside). The caller starts the download only on
/// true; a false/null result means "dismissed without downloading".
Future<bool?> showUpdateAvailableDialog({
  required BuildContext context,
  required AppUpdateInfo info,
  required bool isMyanmar,
}) {
  // Clean changelog: the app's own local entry for this version
  // wins; otherwise the GitHub body is shown cleaned up (never
  // raw markdown — the v1.1.1 notes repeated the changelog link
  // three times).
  final UpdateChangelog changelog = changelogForVersion(
    info.latestVersion,
    info.releaseNotes,
  );
  return showDialog<bool>(
    context: context,
    builder: (_) => GlassAlertDialog(
      title: Text(
        isMyanmar
            ? 'Update အသစ် ${info.latestVersion}'
            : 'Update ${info.latestVersion} available',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (changelog.headline.isNotEmpty) ...[
              Text(
                changelog.headline,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
            ],
            for (final String point in changelog.points) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  '),
                  Expanded(child: Text(point)),
                ],
              ),
              const SizedBox(height: 4),
            ],
            if (changelog.points.isEmpty)
              Text(
                info.releaseUrl.isEmpty
                    ? (isMyanmar ? 'အသေးစိတ် မပါပါ' : 'No details available')
                    : info.releaseUrl,
              ),
            if (changelog.fullChangelogUrl != null) ...[
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => launchUrl(
                  Uri.parse(changelog.fullChangelogUrl!),
                  mode: LaunchMode.externalApplication,
                ),
                child: Text(
                  isMyanmar ? 'Full Changelog ကြည့်ရန်' : 'View full changelog',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(isMyanmar ? 'နောက်မှ' : 'Later'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(isMyanmar ? 'Download' : 'Download'),
        ),
      ],
    ),
  );
}

/// Downloads the update inside the app and installs it.
///
/// A cached APK for the same version (with a matching size) is
/// reused instead of downloading again. While downloading, a
/// progress dialog shows percent + MB with a Cancel button; the
/// system installer opens by itself when the download finishes.
Future<void> downloadAndInstallUpdate({
  required BuildContext context,
  required AppUpdateInfo info,
  required AppSettings settings,
}) async {
  final bool my = settings.isMyanmar;
  final AppUpdater updater = AppUpdater();

  // No APK asset (e.g. a custom update endpoint): fall back to the
  // release page in the browser, as before.
  if (info.apkUrl.isEmpty) {
    if (info.releaseUrl.isNotEmpty) {
      await launchUrl(
        Uri.parse(info.releaseUrl),
        mode: LaunchMode.externalApplication,
      );
    }
    return;
  }

  final File? cached = await updater.cachedApk(
    version: info.latestVersion,
    expectedSize: info.apkSize,
  );
  if (!context.mounted) return;
  if (cached != null) {
    await _installWithPermissionCheck(context, updater, cached, my);
    return;
  }

  final DownloadOutcome? outcome = await showDialog<DownloadOutcome>(
    context: context,
    barrierDismissible: false,
    builder: (_) => UpdateDownloadDialog(
      updater: updater,
      info: info,
      isMyanmar: my,
    ),
  );
  if (!context.mounted || outcome == null) return;
  if (outcome.cancelled) {
    _showSnack(context, my ? 'Download ရပ်လိုက်ပါပြီ' : 'Download cancelled');
    return;
  }
  if (outcome.file == null) {
    _showSnack(
      context,
      my
          ? 'Download မရပါ${outcome.error == null ? '' : ': ${outcome.error}'}'
          : 'Download failed${outcome.error == null ? '' : ': ${outcome.error}'}',
    );
    return;
  }
  await _installWithPermissionCheck(context, updater, outcome.file!, my);
}

/// Installs [apk], asking for the Android "install unknown apps"
/// permission first when it is not granted yet.
Future<void> _installWithPermissionCheck(
  BuildContext context,
  AppUpdater updater,
  File apk,
  bool my,
) async {
  if (await updater.canInstallUnknownSources()) {
    if (!context.mounted) return;
    await _openInstaller(context, updater, apk, my);
    return;
  }
  if (!context.mounted) return;
  final bool? go = await showDialog<bool>(
    context: context,
    builder: (_) => GlassAlertDialog(
      title: Text(
        my ? 'Install ခွင့်ပြုပေးပါ' : 'Allow installing the update',
      ),
      content: Text(
        my
            ? 'Update ကို app ထဲကနေ Install လုပ်ဖို့ ဒီ app ကို "မသိတဲ့ app တွေ Install ခွင့်" ပေးရပါမယ်။ တစ်ခါပဲ လိုတာပါ — Settings ဖွင့်ပေးမယ်၊ အဲဒီမှာ ဒီ app အတွက် ခွင့်ပြုပေးလိုက်ပါ။'
            : 'To install the update from inside the app, allow this app to "install unknown apps". This is a one-time permission — Settings will open; enable it for this app there.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(my ? 'နောက်မှ' : 'Later'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(my ? 'Settings ဖွင့်မယ်' : 'Open Settings'),
        ),
      ],
    ),
  );
  if (go != true || !context.mounted) return;
  await updater.openUnknownSourcesSettings();
  // The user comes back from system Settings; retry the install
  // automatically when the app is in the foreground again.
  final bool resumed = await _waitForResume();
  if (!resumed || !context.mounted) return;
  if (await updater.canInstallUnknownSources()) {
    if (!context.mounted) return;
    await _openInstaller(context, updater, apk, my);
  } else if (context.mounted) {
    _showSnack(
      context,
      my
          ? 'Install ခွင့် မရသေးပါ — Settings ထဲမှာ ဒီ app အတွက် ခွင့်ပေးမှ Install လုပ်လို့ရမယ်'
          : 'Install permission is not granted yet — enable it in Settings first',
    );
  }
}

/// Opens the system installer for [apk] and reports failures.
Future<void> _openInstaller(
  BuildContext context,
  AppUpdater updater,
  File apk,
  bool my,
) async {
  try {
    await updater.installApk(apk);
  } on StateError catch (e) {
    if (context.mounted) {
      _showSnack(
        context,
        my
            ? 'Installer ဖွင့်၍ မရပါ: ${e.message}'
            : 'Could not open the installer: ${e.message}',
      );
    }
  }
}

/// Waits until the app comes back to the foreground (e.g. after the
/// user returns from system Settings). False after 5 minutes.
Future<bool> _waitForResume() {
  final Completer<bool> completer = Completer<bool>();
  late final _ResumeObserver observer;
  observer = _ResumeObserver(() {
    WidgetsBinding.instance.removeObserver(observer);
    if (!completer.isCompleted) completer.complete(true);
  });
  WidgetsBinding.instance.addObserver(observer);
  Future<void>.delayed(const Duration(minutes: 5), () {
    if (!completer.isCompleted) {
      WidgetsBinding.instance.removeObserver(observer);
      completer.complete(false);
    }
  });
  return completer.future;
}

void _showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));
}

/// What the in-app download dialog finished with.
class DownloadOutcome {
  const DownloadOutcome({this.file, this.error, this.cancelled = false});

  /// The downloaded APK (null unless the download finished).
  final File? file;

  /// The failure, when the download failed (null on cancel/success).
  final Object? error;

  /// True when the user cancelled the download.
  final bool cancelled;
}

/// Progress dialog for an in-app update download.
///
/// The download starts after the first frame and the dialog closes
/// itself with a [DownloadOutcome] when it finishes, fails, or is
/// cancelled — so the caller never has to pop the dialog from the
/// outside (which can pop the wrong route when the download finishes
/// before the dialog appears). Non-dismissible while downloading;
/// Cancel aborts the download and deletes the partial file.
class UpdateDownloadDialog extends StatefulWidget {
  const UpdateDownloadDialog({
    super.key,
    required this.updater,
    required this.info,
    required this.isMyanmar,
  });

  final AppUpdater updater;
  final AppUpdateInfo info;
  final bool isMyanmar;

  @override
  State<UpdateDownloadDialog> createState() => _UpdateDownloadDialogState();
}

class _UpdateDownloadDialogState extends State<UpdateDownloadDialog> {
  ApkDownloadProgress _progress = const ApkDownloadProgress(0, 0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    try {
      final File file = await widget.updater.downloadApk(
        url: widget.info.apkUrl,
        version: widget.info.latestVersion,
        onProgress: (ApkDownloadProgress p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (!mounted) return;
      Navigator.of(context).pop(DownloadOutcome(file: file));
    } on ApkDownloadCancelled {
      if (!mounted) return;
      Navigator.of(context).pop(const DownloadOutcome(cancelled: true));
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop(DownloadOutcome(error: e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool my = widget.isMyanmar;
    final ApkDownloadProgress p = _progress;
    return PopScope(
      canPop: false,
      child: GlassAlertDialog(
        title: Text(my ? 'Download လုပ်နေပါတယ်' : 'Downloading update'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LinearProgressIndicator(
              value: p.totalBytes > 0 ? p.fraction : null,
            ),
            const SizedBox(height: 12),
            Text('${p.percent}% • ${p.sizeLabel}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: widget.updater.cancelDownload,
            child: Text(my ? 'ရပ်မယ်' : 'Cancel'),
          ),
        ],
      ),
    );
  }
}

/// Calls [onResume] once when the app returns to the foreground.
class _ResumeObserver extends WidgetsBindingObserver {
  _ResumeObserver(this.onResume);

  final VoidCallback onResume;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) onResume();
  }
}
