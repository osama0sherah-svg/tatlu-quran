import 'package:flutter_test/flutter_test.dart';
import 'package:tatlu_quran/core/app_update/app_update_service.dart';

void main() {
  group('AppUpdateService.compareVersions', () {
    test('compares major, minor and patch numerically', () {
      expect(AppUpdateService.compareVersions('1.0.0', '0.99.9'), greaterThan(0));
      expect(AppUpdateService.compareVersions('0.10.0', '0.9.9'), greaterThan(0));
      expect(AppUpdateService.compareVersions('0.3.1', '0.3.2'), lessThan(0));
    });

    test('uses Flutter build number when core versions match', () {
      expect(AppUpdateService.compareVersions('0.3.1+3', '0.3.1+2'), greaterThan(0));
      expect(AppUpdateService.compareVersions('0.3.1+2', '0.3.1+2'), 0);
      expect(AppUpdateService.compareVersions('0.3.1', '0.3.1+1'), lessThan(0));
    });

    test('rejects malformed versions', () {
      expect(
        () => AppUpdateService.compareVersions('0.3', '0.3.1'),
        throwsFormatException,
      );
    });
  });
}
