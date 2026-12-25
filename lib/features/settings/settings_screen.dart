import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/profile.dart';
import '../../providers/app_providers.dart';
import '../../services/appwrite_service.dart';
import '../../services/gemini_service.dart';
import '../../shared/widgets/responsive_layout.dart';
import '../../shared/widgets/update_dialog.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _apiKeyController = TextEditingController();
  bool _isTestingKey = false;
  String? _testKeyResult;

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  void _showEditProfileDialog(Profile profile) {
    final controller = TextEditingController(text: profile.name);
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Edit Your Name'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Display Name',
              hintText: 'e.g. Hamid',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final newName = controller.text.trim();
                if (newName.isNotEmpty) {
                  await ref.read(profilesListProvider.notifier).updateName(profile.id, newName);
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  void _showApiKeyDialog() {
    final settingsService = ref.read(settingsServiceProvider);
    final currentKey = settingsService.getGeminiApiKey();
    _apiKeyController.text = currentKey;
    _testKeyResult = null;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Configure Gemini API Key'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Get your personal Gemini API key from Google AI Studio (https://aistudio.google.com).',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondaryOf(context)),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _apiKeyController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Gemini API Key',
                        hintText: 'AIzaSy...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          icon: const Icon(Icons.network_check_rounded, size: 16),
                          label: const Text('Test Connection'),
                          onPressed: _isTestingKey
                              ? null
                              : () async {
                                  final tempKey = _apiKeyController.text.trim();
                                  if (tempKey.isEmpty) {
                                    setDialogState(() {
                                      _testKeyResult = 'Please enter an API key first.';
                                    });
                                    return;
                                  }
                                  setDialogState(() {
                                    _isTestingKey = true;
                                    _testKeyResult = null;
                                  });
                                  await settingsService.setCustomApiKey(tempKey);
                                  try {
                                    final gemini = ref.read(geminiServiceProvider);
                                    await gemini.generateExplanation(
                                      surahNumber: 1,
                                      surahName: 'Al-Fatihah',
                                      startVerse: 1,
                                      endVerse: 2,
                                    );
                                    setDialogState(() {
                                      _isTestingKey = false;
                                      _testKeyResult = 'Success: Connected to Gemini API!';
                                    });
                                  } catch (e) {
                                    setDialogState(() {
                                      _isTestingKey = false;
                                      _testKeyResult = 'Test error: $e';
                                    });
                                  }
                                },
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_isTestingKey) ...[
                      const Row(
                        children: [
                          SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                          SizedBox(width: 8),
                          Text('Testing key connection...', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                    ] else if (_testKeyResult != null) ...[
                      Text(
                        _testKeyResult!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _testKeyResult!.startsWith('Success') ? AppColors.success : AppColors.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                if (currentKey.isNotEmpty)
                  TextButton(
                    onPressed: () async {
                      await settingsService.clearCustomApiKey();
                      setDialogState(() {
                        _apiKeyController.clear();
                        _testKeyResult = 'Key cleared. App in demo mode.';
                      });
                      setState(() {});
                    },
                    child: const Text('Clear Key', style: TextStyle(color: AppColors.error)),
                  ),
                ElevatedButton(
                  onPressed: () async {
                    final key = _apiKeyController.text.trim();
                    if (key.isNotEmpty) {
                      await settingsService.setCustomApiKey(key);
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                    setState(() {});
                    if (key.isNotEmpty && mounted) {
                      // Fetch live models for the newly saved key
                      ref.read(geminiModelsProvider.notifier).fetchModels();
                    }
                  },
                  child: const Text('Save Key'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildActivePill(bool isDark) {
    final color = isDark ? AppColors.darkPrimary : AppColors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        'ACTIVE',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
          color: color,
        ),
      ),
    );
  }

  Widget _buildHealthPill(ModelHealthResult? health) {
    if (health == null || health.status == ModelAvailability.unknown) {
      return const SizedBox.shrink();
    }

    Color color;
    switch (health.status) {
      case ModelAvailability.checking:
        color = Colors.blueGrey;
        break;
      case ModelAvailability.available:
        color = AppColors.success;
        break;
      case ModelAvailability.highDemand:
      case ModelAvailability.rateLimited:
        color = const Color(0xFFD46B08);
        break;
      case ModelAvailability.unavailable:
        color = AppColors.error;
        break;
      case ModelAvailability.unknown:
        return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (health.status == ModelAvailability.checking)
            SizedBox(
              width: 10,
              height: 10,
              child: CircularProgressIndicator(strokeWidth: 1.5, color: color),
            )
          else
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          const SizedBox(width: 5),
          Text(
            health.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showModelPickerSheet() async {
    // Always fetch an up-to-date list of models from Gemini API when opened
    ref.read(geminiModelsProvider.notifier).fetchModels();
    final initialModel = ref.read(geminiModelProvider);
    ref.read(modelHealthProvider.notifier).checkModel(initialModel);
    String searchQuery = '';
    bool isCheckingAll = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.72,
              minChildSize: 0.45,
              maxChildSize: 0.92,
              expand: false,
              builder: (context, scrollController) {
                return Consumer(
                  builder: (context, ref, _) {
                    final modelsAsync = ref.watch(geminiModelsProvider);
                    final currentModel = ref.watch(geminiModelProvider);
                    final healthMap = ref.watch(modelHealthProvider);
                    final isDark = Theme.of(context).brightness == Brightness.dark;

                    return Column(
                      children: [
                        const SizedBox(height: 10),
                        Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Select Gemini Model',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              if (modelsAsync.hasValue && (modelsAsync.value?.isNotEmpty ?? false))
                                TextButton.icon(
                                  icon: isCheckingAll
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : const Icon(Icons.network_check_rounded, size: 16),
                                  label: Text(isCheckingAll ? 'Checking...' : 'Check Status'),
                                  onPressed: isCheckingAll
                                      ? null
                                      : () async {
                                          final all = modelsAsync.value ?? [];
                                          final list = (searchQuery.isEmpty
                                                  ? all
                                                  : all.where((m) =>
                                                      m.id.toLowerCase().contains(searchQuery) ||
                                                      m.displayName.toLowerCase().contains(searchQuery)))
                                              .take(8)
                                              .map((m) => m.id)
                                              .toList();
                                          setSheetState(() => isCheckingAll = true);
                                          await ref.read(modelHealthProvider.notifier).checkModels(list);
                                          if (sheetCtx.mounted) {
                                            setSheetState(() => isCheckingAll = false);
                                          }
                                        },
                                ),
                              IconButton(
                                tooltip: 'Refresh models',
                                icon: const Icon(Icons.refresh_rounded),
                                onPressed: modelsAsync.isLoading
                                    ? null
                                    : () => ref.read(geminiModelsProvider.notifier).fetchModels(),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () => Navigator.pop(sheetCtx),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          child: TextField(
                            decoration: InputDecoration(
                              hintText: 'Search models (e.g. flash, pro)...',
                              prefixIcon: const Icon(Icons.search_rounded, size: 20),
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onChanged: (val) {
                              setSheetState(() => searchQuery = val.trim().toLowerCase());
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: modelsAsync.when(
                            loading: () => const Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircularProgressIndicator(),
                                  SizedBox(height: 12),
                                  Text('Fetching latest Gemini models...'),
                                ],
                              ),
                            ),
                            error: (err, _) => Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.error_outline_rounded, size: 40, color: AppColors.error),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Could not fetch models:\n${err.toString().replaceAll('Exception:', '').trim()}',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                    const SizedBox(height: 16),
                                    ElevatedButton.icon(
                                      icon: const Icon(Icons.refresh_rounded, size: 18),
                                      label: const Text('Retry'),
                                      onPressed: () => ref.read(geminiModelsProvider.notifier).fetchModels(),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            data: (models) {
                              final filtered = searchQuery.isEmpty
                                  ? models
                                  : models.where((m) {
                                      return m.id.toLowerCase().contains(searchQuery) ||
                                          m.displayName.toLowerCase().contains(searchQuery);
                                    }).toList();

                              if (filtered.isEmpty) {
                                return Center(
                                  child: Text(
                                    models.isEmpty
                                        ? 'No compatible Gemini models found for this API key.'
                                        : 'No models match "$searchQuery".',
                                    style: TextStyle(color: AppColors.textSecondaryOf(context)),
                                  ),
                                );
                              }

                              return ListView.separated(
                                controller: scrollController,
                                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  final m = filtered[index];
                                  final isSelected = m.id == currentModel;
                                  final health = healthMap[m.id];
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () async {
                                      await ref.read(geminiModelProvider.notifier).setModel(m.id);
                                      ref.read(modelHealthProvider.notifier).checkModel(m.id);
                                      if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                                      if (mounted) {
                                        ScaffoldMessenger.of(this.context).showSnackBar(
                                          SnackBar(
                                            content: Text('Active model switched to ${m.displayName}'),
                                            backgroundColor: AppColors.success,
                                          ),
                                        );
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: isSelected
                                              ? (isDark ? AppColors.darkPrimary : AppColors.primary)
                                              : Theme.of(context).dividerColor.withValues(alpha: 0.3),
                                          width: isSelected ? 1.5 : 1,
                                        ),
                                        color: isSelected
                                            ? (isDark ? AppColors.darkPrimaryContainer : AppColors.primaryContainer)
                                                .withValues(alpha: 0.35)
                                            : null,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Wrap(
                                                  spacing: 6,
                                                  runSpacing: 4,
                                                  crossAxisAlignment: WrapCrossAlignment.center,
                                                  children: [
                                                    Text(
                                                      m.displayName,
                                                      style: const TextStyle(
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                    if (isSelected) _buildActivePill(isDark),
                                                    _buildHealthPill(health),
                                                  ],
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  m.id,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontFamily: 'monospace',
                                                    color: AppColors.textSecondaryOf(context),
                                                  ),
                                                ),
                                                if (m.description.isNotEmpty) ...[
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    m.description,
                                                    maxLines: 2,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: AppColors.textSecondaryOf(context),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'Test model availability',
                                            icon: Icon(
                                              Icons.network_check_rounded,
                                              size: 20,
                                              color: AppColors.textSecondaryOf(context),
                                            ),
                                            onPressed: health?.status == ModelAvailability.checking
                                                ? null
                                                : () => ref.read(modelHealthProvider.notifier).checkModel(m.id),
                                          ),
                                          if (isSelected)
                                            Icon(
                                              Icons.check_circle_rounded,
                                              color: isDark ? AppColors.darkPrimary : AppColors.primary,
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _exportReadingHistory() async {
    final activeProfile = ref.read(activeProfileProvider);
    final readingRepo = ref.read(readingRepositoryProvider);
    final sessions = await readingRepo.getAllSessionsForProfile(activeProfile.id);

    if (sessions.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No reading history to export.')),
        );
      }
      return;
    }

    final buffer = StringBuffer();
    buffer.writeln('=== Quran Companion Reading History ===');
    buffer.writeln('Reader: ${activeProfile.name}');
    buffer.writeln('Exported: ${DateTime.now().toString()}');
    buffer.writeln('Total Sessions: ${sessions.length}');
    buffer.writeln('---------------------------------------');

    for (final s in sessions) {
      buffer.writeln('\n${s.passageReference}');
      buffer.writeln('Date: ${s.readAt}');
      if (s.notes != null && s.notes!.isNotEmpty) {
        buffer.writeln('Note: ${s.notes}');
      }
    }

    await Clipboard.setData(ClipboardData(text: buffer.toString()));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reading history copied to clipboard!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _clearCachedExplanations() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Cached Explanations?'),
        content: const Text('This will delete saved offline AI responses. Reading sessions, bookmarks, and notes will be preserved.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear Cache'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final readingRepo = ref.read(readingRepositoryProvider);
      await readingRepo.clearAllCachedExplanations();
      ref.read(sessionRefreshProvider.notifier).trigger();
    ref.read(profilesListProvider.notifier).loadProfiles();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cached explanations cleared.')),
        );
      }
    }
  }

  Future<void> _performManualSync() async {
    final appwrite = ref.read(appwriteServiceProvider);
    final readingRepo = ref.read(readingRepositoryProvider);
    final profileRepo = ref.read(profileRepositoryProvider);
    final bookmarkRepo = ref.read(bookmarkRepositoryProvider);
    final settingsService = ref.read(settingsServiceProvider);

    await appwrite.performFullSync(
      readingRepo: readingRepo,
      profileRepo: profileRepo,
      bookmarkRepo: bookmarkRepo,
      settingsService: settingsService,
    );

    ref.read(sessionRefreshProvider.notifier).trigger();
    ref.read(profilesListProvider.notifier).loadProfiles();

    if (mounted) {
      final msg = appwrite.syncMessageNotifier.value ?? 'Sync completed!';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: appwrite.syncStateNotifier.value == SyncState.error
              ? AppColors.secondary
              : AppColors.success,
        ),
      );
    }
  }

  Future<void> _signInGoogle() async {
    final appwrite = ref.read(appwriteServiceProvider);
    try {
      await appwrite.signInWithGoogle();
      await _performManualSync();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sign-in cancelled or failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeProfile = ref.watch(activeProfileProvider);
    final themeMode = ref.watch(themeModeProvider);
    final textScale = ref.watch(textScaleProvider);
    final geminiService = ref.watch(geminiServiceProvider);
    final isConfigured = geminiService.isConfigured;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings & Preferences'),
      ),
      body: Center(
        child: ResponsiveContainer(
          maxWidth: 680,
          child: ListView(
            padding: ResponsiveLayout.defaultPadding(context),
            children: [
              // Section 1: Your Personal Profile
              _sectionHeader('Your Profile'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: isDark ? AppColors.darkPrimaryContainer : AppColors.primaryContainer,
                        child: Text(
                          activeProfile.name.isNotEmpty ? activeProfile.name[0] : 'R',
                          style: TextStyle(
                            color: isDark ? AppColors.darkOnPrimaryContainer : AppColors.primaryDark,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activeProfile.name,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Personal device reader',
                              style: TextStyle(color: AppColors.textSecondaryOf(context), fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.edit_rounded, size: 16),
                        label: const Text('Edit Name'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          minimumSize: Size.zero,
                        ),
                        onPressed: () => _showEditProfileDialog(activeProfile),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Section 2: Appearance & Dark Mode
              _sectionHeader('Appearance'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Choose your preferred appearance mode for day and night Quran study.',
                        style: TextStyle(color: AppColors.textSecondaryOf(context), fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _themeOption(
                            mode: ThemeMode.system,
                            currentMode: themeMode,
                            icon: Icons.brightness_auto_rounded,
                            label: 'System',
                          ),
                          const SizedBox(width: 10),
                          _themeOption(
                            mode: ThemeMode.light,
                            currentMode: themeMode,
                            icon: Icons.light_mode_rounded,
                            label: 'Light',
                          ),
                          const SizedBox(width: 10),
                          _themeOption(
                            mode: ThemeMode.dark,
                            currentMode: themeMode,
                            icon: Icons.dark_mode_rounded,
                            label: 'Dark',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Section 3: Reading Accessibility (Text Size)
              _sectionHeader('Reading Text Size'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Adjust font size for comfortable reading of explanations, translations, and notes.',
                        style: TextStyle(color: AppColors.textSecondaryOf(context), fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _textSizeChip('Standard', 1.0, textScale),
                          _textSizeChip('Comfortable', 1.15, textScale),
                          _textSizeChip('Large', 1.30, textScale),
                          _textSizeChip('Extra Large', 1.45, textScale),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isDark ? AppColors.darkBorder : AppColors.border,
                          ),
                        ),
                        child: Text(
                          'Preview: "All praise is due to Allah, Lord of the worlds."',
                          style: TextStyle(
                            fontSize: 14 * textScale,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Section 4: Gemini API Configuration
              _sectionHeader('Gemini AI Configuration'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isConfigured
                                  ? (isDark ? AppColors.darkPrimaryContainer : AppColors.primaryContainer)
                                  : (isDark ? const Color(0xFF2C2210) : const Color(0xFFFFF7E6)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              isConfigured ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                              color: isConfigured
                                  ? (isDark ? AppColors.darkPrimary : AppColors.success)
                                  : (isDark ? const Color(0xFFFFB24D) : const Color(0xFFD46B08)),
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isConfigured ? 'Gemini API Configured' : 'Demo / Sample Mode',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isConfigured
                                        ? (isDark ? AppColors.darkPrimary : AppColors.primaryDark)
                                        : (isDark ? const Color(0xFFFFB24D) : const Color(0xFFD46B08)),
                                  ),
                                ),
                                Text(
                                  isConfigured
                                      ? 'Active key detected. Live vision & study features ready.'
                                      : 'No API key provided. Using built-in sample guides.',
                                  style: TextStyle(fontSize: 12, color: AppColors.textSecondaryOf(context)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.key_rounded, size: 18),
                          label: Text(isConfigured ? 'Change / Manage API Key' : 'Enter Gemini API Key'),
                          onPressed: _showApiKeyDialog,
                        ),
                      ),
                      if (isConfigured) ...[
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 12),
                        Consumer(
                          builder: (context, ref, _) {
                            final currentModel = ref.watch(geminiModelProvider);
                            final health = ref.watch(modelHealthProvider)[currentModel];
                            return Row(
                              children: [
                                Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 20,
                                  color: isDark ? AppColors.darkPrimary : AppColors.primaryDark,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            'Model',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textSecondaryOf(context),
                                            ),
                                          ),
                                          _buildActivePill(isDark),
                                          _buildHealthPill(health),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        currentModel,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Check active model status',
                                  icon: const Icon(Icons.network_check_rounded, size: 20),
                                  onPressed: health?.status == ModelAvailability.checking
                                      ? null
                                      : () => ref.read(modelHealthProvider.notifier).checkModel(currentModel),
                                ),
                                OutlinedButton(
                                  onPressed: _showModelPickerSheet,
                                  child: const Text('Change'),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Section 5: Cloud Sync & Backup (Appwrite)
              _sectionHeader('Cloud Sync & Backup'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Consumer(
                    builder: (context, ref, _) {
                      final appwriteService = ref.watch(appwriteServiceProvider);
                      return ValueListenableBuilder(
                        valueListenable: appwriteService.userNotifier,
                        builder: (context, user, _) {
                          final isSignedIn = user != null;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: isSignedIn
                                          ? (isDark ? AppColors.darkPrimaryContainer : AppColors.primaryContainer)
                                          : (isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      isSignedIn ? Icons.cloud_done_rounded : Icons.cloud_outlined,
                                      color: isSignedIn
                                          ? (isDark ? AppColors.darkPrimary : AppColors.primaryDark)
                                          : AppColors.textSecondaryOf(context),
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          isSignedIn
                                              ? (user.name.isNotEmpty ? user.name : 'Account Connected')
                                              : 'Cloud Backup & Sync',
                                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          isSignedIn
                                              ? user.email
                                              : 'Sign in with Google to sync across family devices.',
                                          style: TextStyle(
                                            color: AppColors.textSecondaryOf(context),
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isSignedIn)
                                    ValueListenableBuilder<SyncState>(
                                      valueListenable: appwriteService.syncStateNotifier,
                                      builder: (context, syncState, _) {
                                        if (syncState == SyncState.syncing) {
                                          return const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(strokeWidth: 2),
                                          );
                                        }
                                        return IconButton(
                                          icon: const Icon(Icons.sync_rounded),
                                          tooltip: 'Sync Now',
                                          onPressed: _performManualSync,
                                        );
                                      },
                                    ),
                                ],
                              ),
                              if (isSignedIn) ...[
                                const SizedBox(height: 14),
                                ValueListenableBuilder<String?>(
                                  valueListenable: appwriteService.syncMessageNotifier,
                                  builder: (context, syncMsg, _) {
                                    if (syncMsg == null || syncMsg.isEmpty) {
                                      return const SizedBox.shrink();
                                    }
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.info_outline_rounded, size: 14, color: AppColors.accentGold),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              syncMsg,
                                              style: TextStyle(fontSize: 12, color: AppColors.textSecondaryOf(context)),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ] else
                                const SizedBox(height: 16),
                              if (!isSignedIn)
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    icon: const Icon(Icons.login_rounded, size: 18),
                                    label: const Text('Sign in with Google'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: isDark ? AppColors.darkPrimary : AppColors.primary,
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: _signInGoogle,
                                  ),
                                )
                              else ...[
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    icon: const Icon(Icons.cloud_sync_rounded, size: 18),
                                    label: const Text('Sync with Cloud Now'),
                                    onPressed: _performManualSync,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    icon: const Icon(Icons.logout_rounded, size: 16),
                                    label: const Text('Sign Out'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.error,
                                    ),
                                    onPressed: () async {
                                      final settingsService = ref.read(settingsServiceProvider);
                                      await appwriteService.signOut(settingsService: settingsService);
                                      ref.read(sessionRefreshProvider.notifier).trigger();
                                      ref.read(profilesListProvider.notifier).loadProfiles();
                                    },
                                  ),
                                ),
                              ],
                            ],
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Section 6: Data & Storage Management
              _sectionHeader('Data & Storage'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.file_download_rounded, color: isDark ? AppColors.darkPrimary : AppColors.primary),
                      title: const Text('Export Reading History'),
                      subtitle: Text('Copy reading log and notes as text', style: TextStyle(color: AppColors.textSecondaryOf(context))),
                      onTap: _exportReadingHistory,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.cleaning_services_rounded, color: isDark ? AppColors.darkSecondary : AppColors.secondary),
                      title: const Text('Clear Cached Explanations'),
                      subtitle: Text('Free up local storage space', style: TextStyle(color: AppColors.textSecondaryOf(context))),
                      onTap: _clearCachedExplanations,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Section 6: Privacy & Personal Use
              _sectionHeader('Privacy & Data Handling'),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCardBg : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.lock_outline_rounded, color: isDark ? AppColors.darkPrimary : AppColors.primary, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Private Personal Application',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '• Your reading history, calendars, bookmarks, and personal notes are stored strictly locally on this device in SQLite.\n'
                      '• No accounts, passwords, analytics, or trackers are used.\n'
                      '• When you upload a page or request an explanation, only that specific image or passage text is sent to Google\'s Gemini API for processing.\n'
                      '• AI explanations are educational study aids and not formal Islamic rulings (fatwas).',
                      style: TextStyle(fontSize: 13, height: 1.5, color: AppColors.textSecondaryOf(context)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Section 7: App Updates (GitHub Releases)
              _sectionHeader('App Updates'),
              Consumer(
                builder: (context, ref, _) {
                  final updateAsync = ref.watch(updateCheckProvider);
                  final result = updateAsync.valueOrNull;
                  final hasUpdate = result?.hasUpdate ?? false;
                  final isChecking = updateAsync.isLoading;

                  return Card(
                    child: ListTile(
                      leading: Icon(
                        hasUpdate ? Icons.system_update_rounded : Icons.verified_outlined,
                        color: hasUpdate
                            ? AppColors.success
                            : (isDark ? AppColors.darkPrimary : AppColors.primary),
                      ),
                      title: Row(
                        children: [
                          const Text('Check for Updates'),
                          if (hasUpdate) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                result?.latestRelease?.tagName ?? 'NEW',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.success,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      subtitle: Text(
                        isChecking
                            ? 'Checking GitHub Releases...'
                            : hasUpdate
                                ? 'Update available: v${result!.currentVersion} → ${result.latestRelease!.tagName}'
                                : result != null
                                    ? 'Up to date (v${result.currentVersion})'
                                    : 'Tap to check GitHub Releases for APK / IPA updates',
                        style: TextStyle(color: AppColors.textSecondaryOf(context), fontSize: 12),
                      ),
                      trailing: isChecking
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.chevron_right_rounded),
                      onTap: isChecking
                          ? null
                          : () async {
                              final checked = await ref
                                  .read(updateCheckProvider.notifier)
                                  .checkForUpdates(silent: false);
                              if (!context.mounted) return;
                              if (checked == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Could not check for updates. Check your internet connection.'),
                                  ),
                                );
                              } else if (checked.hasUpdate && checked.latestRelease != null) {
                                await showUpdateAvailableDialog(
                                  context,
                                  checked,
                                  ref.read(updateServiceProvider),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('You are on the latest version (v${checked.currentVersion}).'),
                                    backgroundColor: AppColors.success,
                                  ),
                                );
                              }
                            },
                    ),
                  );
                },
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _themeOption({
    required ThemeMode mode,
    required ThemeMode currentMode,
    required IconData icon,
    required String label,
  }) {
    final isSelected = mode == currentMode;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Expanded(
      child: InkWell(
        onTap: () {
          ref.read(themeModeProvider.notifier).setThemeMode(mode);
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? AppColors.darkPrimaryContainer : AppColors.primaryContainer)
                : (isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? (isDark ? AppColors.darkPrimary : AppColors.primary)
                  : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: isSelected
                    ? (isDark ? AppColors.darkOnPrimaryContainer : AppColors.primaryDark)
                    : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                size: 22,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected
                      ? (isDark ? AppColors.darkOnPrimaryContainer : AppColors.primaryDark)
                      : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
          color: isDark ? AppColors.darkPrimary : AppColors.primaryDark,
        ),
      ),
    );
  }

  Widget _textSizeChip(String label, double scale, double currentScale) {
    final isSelected = (currentScale - scale).abs() < 0.05;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ChoiceChip(
      selected: isSelected,
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selectedColor: isDark ? AppColors.darkPrimaryContainer : AppColors.primary,
      labelStyle: TextStyle(
        color: isSelected
            ? (isDark ? AppColors.darkOnPrimaryContainer : Colors.white)
            : AppColors.textPrimaryOf(context),
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
      ),
      backgroundColor: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
      side: BorderSide(
        color: isSelected
            ? (isDark ? AppColors.darkPrimary : AppColors.primary)
            : (isDark ? AppColors.darkBorder : AppColors.border),
      ),
      onSelected: (_) {
        ref.read(textScaleProvider.notifier).setScale(scale);
      },
    );
  }
}
