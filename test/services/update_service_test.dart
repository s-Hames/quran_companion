import 'package:flutter_test/flutter_test.dart';
import 'package:quran_companion/services/update_service.dart';

void main() {
  group('UpdateService Tests', () {
    test('isNewerVersion compares semantic versions accurately', () {
      expect(UpdateService.isNewerVersion('v1.0.1', '1.0.0'), isTrue);
      expect(UpdateService.isNewerVersion('1.1.0', '1.0.9'), isTrue);
      expect(UpdateService.isNewerVersion('2.0.0', '1.9.9'), isTrue);
      expect(UpdateService.isNewerVersion('v1.0.0', '1.0.0+1'), isFalse);
      expect(UpdateService.isNewerVersion('1.0.0', '1.0.1'), isFalse);
    });

    test('parseReleaseJson extracts APK and IPA asset download URLs', () {
      final sampleRelease = {
        'tag_name': 'v1.2.0',
        'body': '- Added Surah Overview\n- Added Hadiths tab',
        'html_url': 'https://github.com/s-Hames/quran_companion/releases/tag/v1.2.0',
        'published_at': '2026-12-25T12:00:00Z',
        'assets': [
          {
            'name': 'app-release.apk',
            'browser_download_url':
                'https://github.com/s-Hames/quran_companion/releases/download/v1.2.0/app-release.apk',
          },
          {
            'name': 'QuranCompanion.ipa',
            'browser_download_url':
                'https://github.com/s-Hames/quran_companion/releases/download/v1.2.0/QuranCompanion.ipa',
          },
        ],
      };

      final release = UpdateService.parseReleaseJson(sampleRelease);
      expect(release.version, equals('1.2.0'));
      expect(release.tagName, equals('v1.2.0'));
      expect(release.apkUrl, endsWith('.apk'));
      expect(release.ipaUrl, endsWith('.ipa'));
      expect(release.releaseNotes, contains('Surah Overview'));
    });
  });
}
