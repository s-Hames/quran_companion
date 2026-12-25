import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../services/update_service.dart';

Future<void> showUpdateAvailableDialog(
  BuildContext context,
  UpdateCheckResult result,
  UpdateService updateService,
) async {
  final release = result.latestRelease;
  if (release == null) return;

  final isIOS = !kIsWeb && Platform.isIOS;
  final isAndroid = !kIsWeb && Platform.isAndroid;
  final downloadLabel = isIOS
      ? (release.ipaUrl != null ? 'Download IPA (SideStore)' : 'Open Release')
      : isAndroid
          ? (release.apkUrl != null ? 'Download APK' : 'Open Release')
          : 'Open Release';

  await showDialog<void>(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.system_update_rounded, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text('Update Available (${release.tagName})'),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Installed: v${result.currentVersion}  →  Latest: ${release.tagName}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondaryOf(context),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "What's New:",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
              ),
              const SizedBox(height: 6),
              Text(
                release.releaseNotes,
                style: const TextStyle(fontSize: 13, height: 1.45),
              ),
              if (isIOS && release.ipaUrl != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Tip: After downloading the .ipa in Safari, share/open it with SideStore to update.',
                  style: TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: AppColors.textSecondaryOf(context),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Later'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await updateService.launchDownload(release, openReleasePage: true);
            },
            child: const Text('Release Notes'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.download_rounded, size: 18),
            label: Text(downloadLabel),
            onPressed: () async {
              Navigator.pop(ctx);
              final ok = await updateService.launchDownload(release);
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Could not open download link.')),
                );
              }
            },
          ),
        ],
      );
    },
  );
}
