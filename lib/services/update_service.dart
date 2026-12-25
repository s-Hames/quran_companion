import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class AppReleaseInfo {
  final String version;
  final String tagName;
  final String releaseNotes;
  final String htmlUrl;
  final String? apkUrl;
  final String? ipaUrl;
  final DateTime? publishedAt;

  const AppReleaseInfo({
    required this.version,
    required this.tagName,
    required this.releaseNotes,
    required this.htmlUrl,
    this.apkUrl,
    this.ipaUrl,
    this.publishedAt,
  });

  String? get platformDownloadUrl {
    if (!kIsWeb && Platform.isAndroid) return apkUrl ?? htmlUrl;
    if (!kIsWeb && Platform.isIOS) return ipaUrl ?? htmlUrl;
    return htmlUrl;
  }
}

class UpdateCheckResult {
  final String currentVersion;
  final bool hasUpdate;
  final AppReleaseInfo? latestRelease;

  const UpdateCheckResult({
    required this.currentVersion,
    required this.hasUpdate,
    this.latestRelease,
  });
}

class UpdateService {
  static const String githubOwner = 's-Hames';
  static const String githubRepo = 'quran_companion';

  static String _normalizeVersion(String raw) {
    var v = raw.trim();
    if (v.startsWith('v') || v.startsWith('V')) {
      v = v.substring(1);
    }
    final plusIdx = v.indexOf('+');
    if (plusIdx != -1) {
      v = v.substring(0, plusIdx);
    }
    final dashIdx = v.indexOf('-');
    if (dashIdx != -1) {
      v = v.substring(0, dashIdx);
    }
    return v.trim();
  }

  /// Compares semantic versions (e.g. "1.2.0" vs "1.1.9").
  static bool isNewerVersion(String latestRaw, String currentRaw) {
    final latestParts = _normalizeVersion(latestRaw)
        .split('.')
        .map((p) => int.tryParse(p) ?? 0)
        .toList();
    final currentParts = _normalizeVersion(currentRaw)
        .split('.')
        .map((p) => int.tryParse(p) ?? 0)
        .toList();

    final maxLen =
        latestParts.length > currentParts.length ? latestParts.length : currentParts.length;

    for (int i = 0; i < maxLen; i++) {
      final l = i < latestParts.length ? latestParts[i] : 0;
      final c = i < currentParts.length ? currentParts[i] : 0;
      if (l > c) return true;
      if (l < c) return false;
    }
    return false;
  }

  @visibleForTesting
  static AppReleaseInfo parseReleaseJson(Map<String, dynamic> json) {
    final tagName = (json['tag_name'] as String? ?? '').trim();
    final version = _normalizeVersion(tagName);
    final body = (json['body'] as String? ?? '').trim();
    final htmlUrl = (json['html_url'] as String? ??
            'https://github.com/$githubOwner/$githubRepo/releases/latest')
        .trim();
    final publishedAt = DateTime.tryParse(json['published_at'] as String? ?? '');

    String? apkUrl;
    String? ipaUrl;
    final assets = json['assets'] as List<dynamic>? ?? const [];
    for (final asset in assets) {
      if (asset is! Map<String, dynamic>) continue;
      final name = (asset['name'] as String? ?? '').toLowerCase();
      final url = (asset['browser_download_url'] as String? ?? '').trim();
      if (url.isEmpty) continue;
      if (name.endsWith('.apk') && apkUrl == null) {
        apkUrl = url;
      } else if (name.endsWith('.ipa') && ipaUrl == null) {
        ipaUrl = url;
      }
    }

    return AppReleaseInfo(
      version: version,
      tagName: tagName.isNotEmpty ? tagName : 'v$version',
      releaseNotes: body.isNotEmpty ? body : 'Bug fixes and improvements.',
      htmlUrl: htmlUrl,
      apkUrl: apkUrl,
      ipaUrl: ipaUrl,
      publishedAt: publishedAt,
    );
  }

  Future<String> getCurrentVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return info.version;
    } catch (_) {
      return '1.0.0';
    }
  }

  Future<UpdateCheckResult> checkForUpdates() async {
    final currentVersion = await getCurrentVersion();

    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 12);

    try {
      final uri = Uri.https(
        'api.github.com',
        '/repos/$githubOwner/$githubRepo/releases/latest',
      );
      final request = await client.getUrl(uri).timeout(const Duration(seconds: 12));
      request.headers.set('Accept', 'application/vnd.github+json');
      request.headers.set('User-Agent', 'QuranCompanionApp');

      final response = await request.close().timeout(const Duration(seconds: 12));
      final body = await response.transform(utf8.decoder).join();

      if (response.statusCode == 404) {
        // No releases published yet
        return UpdateCheckResult(
          currentVersion: currentVersion,
          hasUpdate: false,
        );
      }

      if (response.statusCode != 200) {
        throw Exception('GitHub API returned HTTP ${response.statusCode}');
      }

      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final release = parseReleaseJson(decoded);
      final hasUpdate =
          release.version.isNotEmpty && isNewerVersion(release.version, currentVersion);

      return UpdateCheckResult(
        currentVersion: currentVersion,
        hasUpdate: hasUpdate,
        latestRelease: release,
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<bool> launchDownload(AppReleaseInfo release, {bool openReleasePage = false}) async {
    final target = openReleasePage ? release.htmlUrl : (release.platformDownloadUrl ?? release.htmlUrl);
    final uri = Uri.tryParse(target);
    if (uri == null) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
