import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';

import 'calendar_service.dart';
import 'widget_service.dart';

/// Unique name + task name for the daily widget refresh.
const String kWidgetRefreshTask = 'aio-widget-daily-refresh';

/// Runs in a background isolate when the daily task fires. Recomputes
/// today's widget data and pushes it to the native widgets, exactly like
/// the app-open refresh in main(). Returns false only when the update
/// itself throws, so WorkManager retries with backoff.
@pragma('vm:entry-point')
void widgetRefreshCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      CalendarService.ensureConfigured();
      await WidgetService.updateTodayWidget();
      return true;
    } catch (_) {
      return false;
    }
  });
}

/// Schedules the daily refresh. Android only — the home widgets are
/// Android AppWidgets; iOS has no WidgetKit widgets in this app, and
/// web has no home widgets at all. WorkManager persists the schedule
/// across reboots itself, and batches the run with the system's other
/// background work, so this costs one short wake a day at most.
/// Call once per app start; [ExistingPeriodicWorkPolicy.keep] leaves an
/// already-running 24-hour schedule untouched.
class WidgetRefresh {
  static Future<void> scheduleDaily() async {
    if (kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await Workmanager().initialize(widgetRefreshCallbackDispatcher);
      // First run just after the next midnight, then every 24 hours.
      final now = DateTime.now();
      final nextRun = DateTime(now.year, now.month, now.day + 1, 0, 5);
      await Workmanager().registerPeriodicTask(
        kWidgetRefreshTask,
        kWidgetRefreshTask,
        frequency: const Duration(hours: 24),
        initialDelay: nextRun.difference(now),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
        constraints: Constraints(networkType: NetworkType.notRequired),
      );
    } catch (_) {
      // Best-effort: the widgets still refresh on every app open.
    }
  }
}
