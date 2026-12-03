import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aio_myanmar_calendar/services/settings_service.dart';
import 'package:aio_myanmar_calendar/services/update_service.dart';
import 'package:aio_myanmar_calendar/widgets/update_dialog.dart';

void main() {
  group('shouldShowAutoUpdate', () {
    test('shows when nothing was dismissed', () {
      expect(shouldShowAutoUpdate(null, '1.1.5'), isTrue);
      expect(shouldShowAutoUpdate('', '1.1.5'), isTrue);
      expect(shouldShowAutoUpdate('   ', '1.1.5'), isTrue);
    });

    test('does not show again for the dismissed version', () {
      expect(shouldShowAutoUpdate('1.1.5', '1.1.5'), isFalse);
    });

    test('shows again for a newer version', () {
      expect(shouldShowAutoUpdate('1.1.5', '1.1.6'), isTrue);
      expect(shouldShowAutoUpdate('1.1.5', '1.2.0'), isTrue);
    });

    test('does not show when the dismissed version is newer', () {
      expect(shouldShowAutoUpdate('1.1.6', '1.1.5'), isFalse);
    });
  });

  group('dismissed-version record round-trip', () {
    test('record then read back gates the dialog', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs =
          await SharedPreferences.getInstance();
      expect(readDismissedAutoUpdateVersion(prefs), isNull);
      await recordDismissedAutoUpdateVersion(prefs, '1.1.5');
      expect(readDismissedAutoUpdateVersion(prefs), '1.1.5');
      expect(
        shouldShowAutoUpdate(
          readDismissedAutoUpdateVersion(prefs),
          '1.1.5',
        ),
        isFalse,
      );
      expect(
        shouldShowAutoUpdate(
          readDismissedAutoUpdateVersion(prefs),
          '1.1.6',
        ),
        isTrue,
      );
    });
  });

  group('updateCheckStatusText', () {
    test('no update: latest-version line in both languages', () {
      expect(
        updateCheckStatusText(failed: false, info: null, isMyanmar: true),
        'နောက်ဆုံး version ဖြစ်ပါတယ်',
      );
      expect(
        updateCheckStatusText(failed: false, info: null, isMyanmar: false),
        "You're on the latest version",
      );
    });

    test('check failed: failure line in both languages', () {
      expect(
        updateCheckStatusText(failed: true, info: null, isMyanmar: true),
        'စစ်ဆေး၍ မရပါ',
      );
      expect(
        updateCheckStatusText(failed: true, info: null, isMyanmar: false),
        'Check failed',
      );
    });

    test('update found: version line in both languages', () {
      const AppUpdateInfo info = AppUpdateInfo(
        latestVersion: '1.1.5',
        latestBuildNumber: 7,
      );
      expect(
        updateCheckStatusText(failed: false, info: info, isMyanmar: true),
        'Update အသစ်: 1.1.5',
      );
      expect(
        updateCheckStatusText(failed: false, info: info, isMyanmar: false),
        'Update available: 1.1.5',
      );
    });
  });

  group('showUpdateAvailableDialog', () {
    testWidgets('Download returns true, Later returns false', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'onboarded': true,
        'theme_id': 'soft_glass',
      });
      final AppSettings settings = AppSettings();
      await settings.load();
      bool? result;
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettings>.value(
          value: settings,
          child: MaterialApp(
            home: Builder(
              builder: (BuildContext context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    result = await showUpdateAvailableDialog(
                      context: context,
                      info: const AppUpdateInfo(
                        latestVersion: '1.1.5',
                        latestBuildNumber: 7,
                      ),
                      isMyanmar: false,
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Update 1.1.5 available'), findsOneWidget);
      await tester.tap(find.text('Download'));
      await tester.pumpAndSettle();
      expect(result, isTrue);

      // Later dismisses with false.
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();
      expect(result, isFalse);
    });
  });
}
