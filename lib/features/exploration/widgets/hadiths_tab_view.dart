import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/models/related_hadith.dart';

class HadithsTabView extends StatelessWidget {
  final String surahName;
  final List<RelatedHadith>? hadiths;
  final bool isLoading;
  final String? errorMessage;
  final double textScale;
  final VoidCallback onFetchHadiths;

  const HadithsTabView({
    super.key,
    required this.surahName,
    required this.hadiths,
    required this.isLoading,
    required this.errorMessage,
    required this.textScale,
    required this.onFetchHadiths,
  });

  Future<void> _openReferenceUrl(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open browser link.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open browser link.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (isLoading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                color: isDark ? AppColors.darkPrimary : AppColors.primary,
              ),
              const SizedBox(height: 16),
              Text(
                'Finding authentic Hadiths related to Surah $surahName...',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 42, color: AppColors.error),
              const SizedBox(height: 12),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondaryOf(context)),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
                onPressed: onFetchHadiths,
              ),
            ],
          ),
        ),
      );
    }

    if (hadiths == null) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCardBg : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.border,
                ),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: (isDark ? AppColors.darkPrimary : AppColors.primary)
                          .withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.format_quote_rounded,
                      size: 32,
                      color: isDark ? AppColors.darkPrimary : AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Related Authentic Hadiths',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Fetch Hadiths from authentic collections that connect directly to the meaning and lessons of Surah $surahName.\n\nFetched on demand and not stored in your device or cloud.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: AppColors.textSecondaryOf(context),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: const Text('Fetch Hadiths'),
                      onPressed: onFetchHadiths,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 90),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${hadiths!.length} Related Hadiths',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.darkPrimary : AppColors.primaryDark,
                        ),
                  ),
                  Text(
                    'Fetched on the spot • Not saved to storage',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondaryOf(context),
                    ),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Refresh'),
              onPressed: onFetchHadiths,
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...hadiths!.map((h) {
          return Card(
            margin: const EdgeInsets.only(bottom: 14),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    h.title,
                    style: TextStyle(
                      fontSize: 15 * textScale.clamp(1.0, 1.2),
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.darkPrimary : AppColors.primaryDark,
                    ),
                  ),
                  if (h.narrator.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      h.narrator,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontStyle: FontStyle.italic,
                        color: AppColors.textSecondaryOf(context),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Text(
                    '"${h.hadithText}"',
                    style: TextStyle(
                      fontSize: 14.5 * textScale,
                      height: 1.55,
                      color: AppColors.textPrimaryOf(context),
                    ),
                  ),
                  if (h.relevance.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurfaceVariant
                            : AppColors.primaryContainer.withAlpha(90),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        h.relevance,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: AppColors.textSecondaryOf(context),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Chip(
                        avatar: Icon(
                          Icons.verified_outlined,
                          size: 16,
                          color: isDark ? AppColors.darkPrimary : AppColors.primary,
                        ),
                        label: Text(
                          h.reference,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.open_in_new_rounded, size: 15),
                        label: const Text('Sunnah.com'),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        ),
                        onPressed: () => _openReferenceUrl(context, h.referenceUrl),
                      ),
                      IconButton(
                        tooltip: 'Copy reference',
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: '${h.reference}\n${h.referenceUrl}'),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Copied ${h.reference} link')),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
