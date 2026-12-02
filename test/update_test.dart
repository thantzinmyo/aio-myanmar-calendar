import 'package:flutter_test/flutter_test.dart';

import 'package:aio_myanmar_calendar/services/update_service.dart';

void main() {
  group('compareVersions', () {
    test("'1.0.0' < '1.0.1'", () {
      expect(compareVersions('1.0.0', '1.0.1'), -1);
    });

    test("'1.2.0' < '1.10.0' (numeric, not lexicographic)", () {
      expect(compareVersions('1.2.0', '1.10.0'), -1);
      expect(compareVersions('1.10.0', '1.2.0'), 1);
    });

    test('build suffix after + is ignored', () {
      expect(compareVersions('1.0.0+1', '1.0.0+99'), 0);
      expect(compareVersions('1.0.0+1', '1.0.0'), 0);
      expect(compareVersions('1.0.0', '1.0.0+5'), 0);
    });

    test('equal versions compare as 0', () {
      expect(compareVersions('1.0.0', '1.0.0'), 0);
      expect(compareVersions('2.3.4', '2.3.4'), 0);
    });

    test('unequal segment counts: missing segments count as 0', () {
      expect(compareVersions('1.2', '1.2.0'), 0);
      expect(compareVersions('1.2', '1.2.1'), -1);
      expect(compareVersions('1.0', '1.0.0.1'), -1);
    });

    test('leading v is ignored', () {
      expect(compareVersions('v1.0.0', '1.0.0'), 0);
    });
  });

  group('isUpdateAvailable', () {
    test('true when latest is newer', () {
      expect(isUpdateAvailable('1.0.0', '1.0.1'), isTrue);
      expect(isUpdateAvailable('1.2.0', '1.10.0'), isTrue);
    });

    test('false when latest is equal or older', () {
      expect(isUpdateAvailable('1.0.1', '1.0.1'), isFalse);
      expect(isUpdateAvailable('1.0.1', '1.0.0'), isFalse);
      expect(isUpdateAvailable('2.0.0', '1.9.9'), isFalse);
    });

    test('false when latest is empty', () {
      expect(isUpdateAvailable('1.0.0', ''), isFalse);
    });
  });
}
