import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/haptics_util.dart';
import '../../../models/photo_item.dart';
import '../../../services/external_media/media_source_adapter.dart';
import '../../../services/external_media/media_volume.dart';
import '../../../services/film_engine/film_engine.dart';
import '../../../services/llm/llm_curation_service.dart';
import '../../../services/llm/llm_models.dart';
import '../../../services/recipe_service/recipe_provider.dart';
import '../../../services/watched_folder/watched_folder_service.dart';
import '../../../widgets/cheesera_page_header.dart';
import '../../llm/presentation/batch_curation_screen.dart';
import '../../llm/presentation/local_intelligence_screen.dart';
import '../../luts/presentation/lut_library_screen.dart';
import '../../recipes/presentation/recipes_screen.dart';
import '../../triage/presentation/fast_triage_screen.dart';
import '../../watched_folder/presentation/watched_folder_screen.dart';

/// Toolkit hub screen matching `Cheesera — Tools.jpg`:
/// Fast triage, Batch curation, Watched folder, Film recipes, Custom LUTs, Local intelligence.
class ToolsScreen extends StatelessWidget {
  final List<PhotoItem> photos;
  final FilmEngine filmEngine;
  final RecipeProvider recipeProvider;
  final WatchedFolderService watchedFolderService;
  final MediaSourceAdapter mediaAdapter;
  final LlmCurationService llmService;
  final Function(List<PhotoItem>) onBatchImported;
  final ValueChanged<BatchCurationResult> onBatchCurated;
  final VoidCallback onSwitchToPhotos;

  const ToolsScreen({
    super.key,
    required this.photos,
    required this.filmEngine,
    required this.recipeProvider,
    required this.watchedFolderService,
    required this.mediaAdapter,
    required this.llmService,
    required this.onBatchImported,
    required this.onBatchCurated,
    required this.onSwitchToPhotos,
  });

  Future<void> _openFastTriage(BuildContext context) async {
    HapticsUtil.lightSnap();
    final volumes = await mediaAdapter.detectConnectedVolumes();
    final targetVol = volumes.isNotEmpty
        ? volumes.first
        : const MediaVolume(
            id: 'mock_fuji_sd',
            name: 'FUJIFILM X-T5 SDHC',
            path: 'DCIM / 100_FUJI',
            type: MediaVolumeType.sdCard,
            photoCount: 5,
          );

    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FastTriageScreen(
          volume: targetVol,
          filmEngine: filmEngine,
          recipeProvider: recipeProvider,
          mediaAdapter: mediaAdapter,
          llmService: llmService,
          onImportCompleted: onBatchImported,
        ),
      ),
    );
  }

  Future<void> _openBatchCuration(BuildContext context) async {
    HapticsUtil.lightSnap();
    final result = await Navigator.of(context).push<BatchCurationResult>(
      MaterialPageRoute(
        builder: (_) => BatchCurationScreen(
          photos: photos,
          availableRecipes: recipeProvider.recipes,
          llmService: llmService,
          filmEngine: filmEngine,
        ),
      ),
    );
    if (result != null) {
      onBatchCurated(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CheeseraPageHeader(
            title: 'Your toolkit',
            subtitle: 'Less busywork. More photography.',
            onBack: onSwitchToPhotos,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 108),
              children: [
                _ToolCard(
                  icon: Icons.sd_card_outlined,
                  title: 'Fast triage',
                  subtitle: 'Cull an SD card or camera folder.',
                  onTap: () => _openFastTriage(context),
                ),
                _ToolCard(
                  icon: Icons.memory_rounded,
                  title: 'Batch curation',
                  subtitle: 'Find the right frames with a few words.',
                  onTap: () => _openBatchCuration(context),
                ),
                _ToolCard(
                  icon: Icons.folder_open_rounded,
                  title: 'Watched folder',
                  subtitle: 'Import, tag and develop automatically.',
                  onTap: () {
                    HapticsUtil.selectionTick();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => WatchedFolderScreen(
                          watchedFolderService: watchedFolderService,
                        ),
                      ),
                    );
                  },
                ),
                _ToolCard(
                  icon: Icons.movie_creation_outlined,
                  title: 'Film recipes',
                  subtitle: 'Classic stocks and Fujifilm recipes.',
                  onTap: () {
                    HapticsUtil.selectionTick();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            RecipesScreen(recipeProvider: recipeProvider),
                      ),
                    );
                  },
                ),
                _ToolCard(
                  icon: Icons.layers_outlined,
                  title: 'Custom LUTs',
                  subtitle: 'Import your own .cube color looks.',
                  onTap: () {
                    HapticsUtil.selectionTick();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => LutLibraryScreen(filmEngine: filmEngine),
                      ),
                    );
                  },
                ),
                _ToolCard(
                  icon: Icons.developer_board_rounded,
                  title: 'Local intelligence',
                  subtitle: 'Load a model. Keep everything private.',
                  onTap: () {
                    HapticsUtil.selectionTick();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            LocalIntelligenceScreen(llmService: llmService),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  'Made for your camera roll. Built to work offline.',
                  style: AppTypography.caption.copyWith(
                    fontSize: 12,
                    color: AppColors.textSecondary,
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

class _ToolCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ToolCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.surfaceBorder.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 22, color: AppColors.amberAccent),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.body.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: AppTypography.caption.copyWith(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
