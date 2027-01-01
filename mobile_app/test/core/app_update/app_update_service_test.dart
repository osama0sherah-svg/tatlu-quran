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

  group('AppUpdateService.parsePolicy', () {
    Map<String, dynamic> policy({
      String latest = '0.4.0+3',
      String minimum = '0.3.0+1',
      String url = 'https://example.com/tatlu',
      bool force = false,
    }) => {
      'latest_version': latest,
      'minimum_supported_version': minimum,
      'download_url': url,
      'release_notes': 'تحسينات وإصلاحات.',
      'force_update': force,
    };

    test('returns an optional update when installed version is supported', () {
      final result = AppUpdateService.parsePolicy(policy(), '0.3.0+1');
      expect(result, isNotNull);
      expect(result!.isMandatory, isFalse);
      expect(result.latestVersion, '0.4.0+3');
      expect(result.releaseNotes, 'تحسينات وإصلاحات.');
    });

    test('requires update when installed version is below minimum', () {
      final result = AppUpdateService.parsePolicy(
        policy(minimum: '0.3.5+1'),
        '0.3.0+1',
      );
      expect(result, isNotNull);
      expect(result!.isMandatory, isTrue);
    });

    test('honors force_update when a newer release exists', () {
      final result = AppUpdateService.parsePolicy(
        policy(force: true),
        '0.3.0+1',
      );
      expect(result, isNotNull);
      expect(result!.isMandatory, isTrue);
    });

    test('does not prompt when already on latest release', () {
      expect(
        AppUpdateService.parsePolicy(policy(), '0.4.0+3'),
        isNull,
      );
    });

    test('rejects non-HTTPS and malformed policies', () {
      expect(
        AppUpdateService.parsePolicy(
          policy(url: 'http://example.com/tatlu'),
          '0.3.0+1',
        ),
        isNull,
      );
      expect(
        AppUpdateService.parsePolicy(
          policy(minimum: '0.5.0+1'),
          '0.3.0+1',
        ),
        isNull,
      );
      expect(
        AppUpdateService.parsePolicy(
          policy(latest: '0.4', minimum: '0.3.0+1'),
          '0.3.0+1',
        ),
        isNull,
      );
    });
  });
}
