import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/services/update_service.dart';

void main() {
  group('UpdateService split-ABI version comparison', () {
    final release162 = AppReleaseInfo.fromJson({
      'versionCode': 2009,
      'buildNumber': 9,
      'versionName': '1.6.2',
      'changelogAr': 'تحسينات',
      'changelogEn': 'Improvements',
      'apkArm64Url': 'https://example.com/arm64.apk',
      'apkArmv7Url': 'https://example.com/armv7.apk',
    });

    test('normalizes split-per-abi versionCode offsets', () {
      expect(UpdateService.normalizeBuildNumber(2002), 2);
      expect(UpdateService.normalizeBuildNumber(1002), 2);
      expect(UpdateService.normalizeBuildNumber(2009), 9);
      expect(UpdateService.normalizeBuildNumber(1009), 9);
      expect(UpdateService.normalizeBuildNumber(9), 9);
    });

    test('detects v1.6.2 as newer for v1.1.0 arm64 (2002) and armv7 (1002)', () {
      expect(
        release162.isNewerThan(
          currentBuildNumber: 2002,
          currentVersionName: '1.1.0',
        ),
        isTrue,
      );
      expect(
        release162.isNewerThan(
          currentBuildNumber: 1002,
          currentVersionName: '1.1.0',
        ),
        isTrue,
      );
    });

    test('does not loop on v1.6.2 for either arm64 (2009) or armv7 (1009)', () {
      expect(
        release162.isNewerThan(
          currentBuildNumber: 2009,
          currentVersionName: '1.6.2',
        ),
        isFalse,
      );
      expect(
        release162.isNewerThan(
          currentBuildNumber: 1009,
          currentVersionName: '1.6.2',
        ),
        isFalse,
      );
    });

    test('detects future release v1.7.0 (2010 / 10) as newer for both ABIs', () {
      final release170 = AppReleaseInfo.fromJson({
        'versionCode': 2010,
        'buildNumber': 10,
        'versionName': '1.7.0',
      });
      expect(
        release170.isNewerThan(
          currentBuildNumber: 2009,
          currentVersionName: '1.6.2',
        ),
        isTrue,
      );
      expect(
        release170.isNewerThan(
          currentBuildNumber: 1009,
          currentVersionName: '1.6.2',
        ),
        isTrue,
      );
    });
  });
}
