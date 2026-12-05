import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/haptics_util.dart';
import '../../../services/film_engine/film_engine.dart';
import '../../../services/llm/llm_curation_service.dart';
import '../../../services/recipe_service/recipe_provider.dart';
import '../../../services/settings/app_settings_service.dart';
import '../../../services/watched_folder/watched_folder_service.dart';
import '../../../widgets/cheesera_page_header.dart';
import '../../llm/presentation/local_intelligence_screen.dart';
import '../../luts/presentation/lut_library_screen.dart';
import '../../recipes/presentation/recipes_screen.dart';
import '../../watched_folder/presentation/watched_folder_screen.dart';

/// Settings screen matching `Cheesera — Settings.jpg`.
class SettingsScreen extends StatefulWidget {
  final RecipeProvider recipeProvider;
  final FilmEngine filmEngine;
  final WatchedFolderService watchedFolderService;
  final LlmCurationService llmService;
  final AppSettingsService settingsService;
  final VoidCallback onRestoreSamples;
  final VoidCallback onSwitchToPhotos;

  const SettingsScreen({
    super.key,
    required this.recipeProvider,
    required this.filmEngine,
    required this.watchedFolderService,
    required this.llmService,
    required this.settingsService,
    required this.onRestoreSamples,
    required this.onSwitchToPhotos,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    widget.settingsService.addListener(_refresh);
    widget.watchedFolderService.addListener(_refresh);
    widget.recipeProvider.addListener(_refresh);
  }

  @override
  void dispose() {
    widget.settingsService.removeListener(_refresh);
    widget.watchedFolderService.removeListener(_refresh);
    widget.recipeProvider.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _showPermissionsDialog() {
    HapticsUtil.selectionTick();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Photo & camera access',
            style: AppTypography.filmHeadline.copyWith(fontSize: 17)),
        content: Text(
          'Cheesera requests camera access for Standard and Disposable capture, and photo library access to import and save negatives to "${widget.settingsService.exportAlbum}". No data ever leaves your device.',
          style: AppTypography.caption.copyWith(
            fontSize: 13,
            color: AppColors.textSecondary,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Done',
                style: TextStyle(color: AppColors.amberAccent)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lutCount = widget.filmEngine.lutManager.availableLuts.length;
    final builtInCount = widget.recipeProvider.builtInRecipes.length;
    final watchedLabel =
        widget.watchedFolderService.isMonitoring ? 'Monitoring on' : 'Paused';
    final llmLabel = widget.llmService.isModelLoaded
        ? widget.llmService.activeModelName
        : 'Expert fallback';

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CheeseraPageHeader(
            title: 'Settings',
            subtitle: 'Your own little photo lab.',
            onBack: widget.onSwitchToPhotos,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 108),
              children: [
                // YOUR LAB group
                _GroupedCard(
                  header: 'YOUR LAB',
                  children: [
                    _SettingNavRow(
                      label: 'Film recipes',
                      value: '${builtInCount > 0 ? builtInCount : 8} built-in',
                      onTap: () {
                        HapticsUtil.selectionTick();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => RecipesScreen(
                                recipeProvider: widget.recipeProvider),
                          ),
                        );
                      },
                    ),
                    _SettingNavRow(
                      label: 'Custom LUT library',
                      value: '$lutCount imported',
                      onTap: () {
                        HapticsUtil.selectionTick();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                LutLibraryScreen(filmEngine: widget.filmEngine),
                          ),
                        );
                      },
                    ),
                    _SettingNavRow(
                      label: 'Watched folder',
                      value: watchedLabel,
                      onTap: () {
                        HapticsUtil.selectionTick();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => WatchedFolderScreen(
                              watchedFolderService: widget.watchedFolderService,
                            ),
                          ),
                        );
                      },
                    ),
                    _SettingNavRow(
                      label: 'Local intelligence',
                      value: llmLabel,
                      onTap: () {
                        HapticsUtil.selectionTick();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => LocalIntelligenceScreen(
                              llmService: widget.llmService,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // THE ANALOG FEEL group
                _GroupedCard(
                  header: 'THE ANALOG FEEL',
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text('Haptic feedback',
                                style:
                                    AppTypography.body.copyWith(fontSize: 14.5)),
                          ),
                          Switch(
                            value: widget.settingsService.hapticFeedbackEnabled,
                            onChanged: (v) =>
                                widget.settingsService.setHapticFeedback(v),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text('Shake to agitate',
                                style:
                                    AppTypography.body.copyWith(fontSize: 14.5)),
                          ),
                          Switch(
                            value: widget.settingsService.shakeToAgitateEnabled,
                            onChanged: (v) =>
                                widget.settingsService.setShakeToAgitate(v),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Export & Permissions group
                _GroupedCard(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          Text('Export album',
                              style:
                                  AppTypography.body.copyWith(fontSize: 14.5)),
                          const Spacer(),
                          Text(
                            widget.settingsService.exportAlbum,
                            style: AppTypography.body.copyWith(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _SettingNavRow(
                      label: 'Photo & camera access',
                      value: 'Manage',
                      onTap: _showPermissionsDialog,
                    ),
                    _SettingNavRow(
                      label: 'Restore sample negatives',
                      value: 'Restore',
                      onTap: () {
                        HapticsUtil.heavyAffirmation();
                        widget.onRestoreSamples();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content:
                                Text('Sample negatives restored to Photos.'),
                            backgroundColor: AppColors.surfaceElevated,
                          ),
                        );
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                Text(
                  'Private by design',
                  style: AppTypography.filmHeadline.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 6),
                Text(
                  'Editing, curation and development happen on your device. No cloud account. No API keys.',
                  style: AppTypography.caption.copyWith(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'CHEESERA  /  A LITTLE DIGITAL DARKROOM',
                  style: AppTypography.filmMetadata.copyWith(
                    fontSize: 10,
                    color: AppColors.textTertiary,
                    letterSpacing: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupedCard extends StatelessWidget {
  final String? header;
  final List<Widget> children;

  const _GroupedCard({
    this.header,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.surfaceBorder.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (header != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Text(
                header!,
                style: AppTypography.filmMetadata.copyWith(
                  fontSize: 10,
                  color: AppColors.amberAccent,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ...children,
        ],
      ),
    );
  }
}

class _SettingNavRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _SettingNavRow({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: AppTypography.body.copyWith(fontSize: 14.5)),
            ),
            Text(
              value,
              style: AppTypography.body.copyWith(
                fontSize: 13.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
