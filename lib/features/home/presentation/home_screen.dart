import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/haptics_util.dart';
import '../../../models/film_preset.dart';
import '../../../models/film_recipe.dart';
import '../../../models/photo_item.dart';
import '../../../services/darkroom/darkroom_service.dart';
import '../../../services/external_media/media_source_adapter.dart';
import '../../../services/external_media/media_volume.dart';
import '../../../services/film_engine/film_engine.dart';
import '../../../services/llm/llm_curation_service.dart';
import '../../../services/media/photo_service.dart';
import '../../../services/recipe_service/recipe_provider.dart';
import '../../../services/settings/app_settings_service.dart';
import '../../../widgets/film_frame_card.dart';
import '../../editor/presentation/editor_screen.dart';
import '../../import_media/presentation/import_photos_screen.dart';
import '../../recipes/presentation/recipes_screen.dart';
import '../../triage/presentation/fast_triage_screen.dart';

/// Main Photos tab matching `Cheesera — Photos.jpg`.
class HomeScreen extends StatefulWidget {
  final List<PhotoItem> photos;
  final FilmEngine filmEngine;
  final PhotoService photoService;
  final RecipeProvider recipeProvider;
  final DarkroomService darkroomService;
  final MediaSourceAdapter mediaAdapter;
  final LlmCurationService llmService;
  final AppSettingsService? settingsService;
  final ValueChanged<PhotoItem> onPhotoUpdated;
  final ValueChanged<PhotoItem> onSinglePhotoAdded;
  final ValueChanged<List<PhotoItem>> onBatchPhotosAdded;
  final VoidCallback onRestoreSamples;
  final VoidCallback onSwitchToLabTab;
  final VoidCallback onSwitchToCameraTab;

  const HomeScreen({
    super.key,
    required this.photos,
    required this.filmEngine,
    required this.photoService,
    required this.recipeProvider,
    required this.darkroomService,
    required this.mediaAdapter,
    required this.llmService,
    this.settingsService,
    required this.onPhotoUpdated,
    required this.onSinglePhotoAdded,
    required this.onBatchPhotosAdded,
    required this.onRestoreSamples,
    required this.onSwitchToLabTab,
    required this.onSwitchToCameraTab,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedPresetId = FilmPreset.portra400.id;
  bool _selectionMode = false;
  final Set<String> _selectedIds = {};

  String _shortTag(FilmPreset p) {
    switch (p.id) {
      case 'portra_400':
        return 'WARM \u00B7 SOFT';
      case 'classic_chrome':
        return 'MUTED \u00B7 COOL';
      case 'trix_400':
        return 'B&W';
      case 'cinestill_800t':
        return 'TUNGSTEN \u00B7 NEON';
      case 'ektachrome_e100':
        return 'CRISP \u00B7 SLIDE';
      case 'ilford_hp5':
        return 'B&W \u00B7 GRAIN';
      case 'gold_200':
        return 'WARM \u00B7 RETRO';
      default:
        return 'VELVET';
    }
  }

  Future<void> _openEditor(PhotoItem photo) async {
    final updated = await Navigator.of(context).push<PhotoItem>(
      MaterialPageRoute(
        builder: (_) => EditorScreen(
          photo: photo,
          filmEngine: widget.filmEngine,
          recipeProvider: widget.recipeProvider,
          llmService: widget.llmService,
          settingsService: widget.settingsService,
        ),
      ),
    );
    if (updated != null) {
      widget.onPhotoUpdated(updated);
    }
  }

  void _openBrowseAllRecipes() {
    HapticsUtil.selectionTick();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RecipesScreen(
          recipeProvider: widget.recipeProvider,
        ),
      ),
    );
  }

  void _openImportPhotos() {
    HapticsUtil.lightSnap();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ImportPhotosScreen(
          photoService: widget.photoService,
          mediaAdapter: widget.mediaAdapter,
          filmEngine: widget.filmEngine,
          recipeProvider: widget.recipeProvider,
          llmService: widget.llmService,
          onSinglePhotoImported: (photo) {
            widget.onSinglePhotoAdded(photo);
            _openEditor(photo);
          },
          onBatchImported: (batch) {
            widget.onBatchPhotosAdded(batch);
          },
        ),
      ),
    );
  }

  Future<void> _openSdCardTriage() async {
    HapticsUtil.lightSnap();
    final volumes = await widget.mediaAdapter.detectConnectedVolumes();
    final targetVol = volumes.isNotEmpty
        ? volumes.first
        : const MediaVolume(
            id: 'mock_fuji_sd',
            name: 'FUJIFILM X-T5 SDHC',
            path: 'DCIM / 100_FUJI',
            type: MediaVolumeType.sdCard,
            photoCount: 5,
          );

    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FastTriageScreen(
          volume: targetVol,
          filmEngine: widget.filmEngine,
          recipeProvider: widget.recipeProvider,
          mediaAdapter: widget.mediaAdapter,
          llmService: widget.llmService,
          onImportCompleted: (imported) {
            widget.onBatchPhotosAdded(imported);
          },
        ),
      ),
    );
  }

  Future<void> _sendSelectedToDarkroom() async {
    final selected =
        widget.photos.where((p) => _selectedIds.contains(p.id)).toList();
    if (selected.isEmpty) return;
    HapticsUtil.heavyAffirmation();
    await widget.darkroomService.queuePhotosForDevelopment(
      photos: selected,
      recipe: selected.first.recipe,
    );
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
    widget.onSwitchToLabTab();
  }

  @override
  Widget build(BuildContext context) {
    final quickPresets = [
      FilmPreset.portra400,
      FilmPreset.classicChrome,
      FilmPreset.triX400,
      FilmPreset.cinestill800T,
      FilmPreset.gold200,
      FilmPreset.ektachromeE100,
    ];

    final activeBatch = widget.darkroomService.activeBatches.isNotEmpty
        ? widget.darkroomService.activeBatches.first
        : null;
    final completedBatch = widget.darkroomService.completedBatches.isNotEmpty
        ? widget.darkroomService.completedBatches.first
        : null;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 110),
        children: [
          // Brand Header
          Text('cheesera', style: AppTypography.brandLogo),
          const SizedBox(height: 4),
          Text(
            'Your everyday, on film.',
            style: AppTypography.filmSubhead.copyWith(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),

          const SizedBox(height: 22),

          // Film recipes section header
          Row(
            children: [
              Text(
                'Film recipes',
                style: AppTypography.filmHeadline.copyWith(fontSize: 17.5),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _openBrowseAllRecipes,
                child: Text(
                  'Browse all',
                  style: AppTypography.body.copyWith(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Quick Film Recipe Strip
          SizedBox(
            height: 68,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: quickPresets.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, idx) {
                final preset = quickPresets[idx];
                final selected = preset.id == _selectedPresetId;
                final titleColor = selected
                    ? AppColors.amberAccent
                    : (preset.id == 'classic_chrome'
                        ? AppColors.classicChromeOlive
                        : AppColors.textPrimary);

                return GestureDetector(
                  onTap: () {
                    HapticsUtil.selectionTick();
                    setState(() => _selectedPresetId = preset.id);
                    if (widget.photos.isNotEmpty) {
                      final updated = widget.photos.first.copyWith(
                        recipe: FilmRecipe.fromPreset(preset),
                      );
                      widget.onPhotoUpdated(updated);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDark,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? AppColors.amberAccent
                            : AppColors.surfaceBorder.withOpacity(0.55),
                        width: 1.1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          preset.name,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _shortTag(preset),
                          style: AppTypography.filmMetadata.copyWith(
                            fontSize: 9.5,
                            color: AppColors.textSecondary,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 22),

          // Your negatives section header
          Row(
            children: [
              Text(
                'Your negatives',
                style: AppTypography.filmHeadline.copyWith(fontSize: 17.5),
              ),
              const Spacer(),
              if (_selectionMode && _selectedIds.isNotEmpty)
                GestureDetector(
                  onTap: _sendSelectedToDarkroom,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Text(
                      'Develop (${_selectedIds.length})',
                      style: AppTypography.body.copyWith(
                        fontSize: 13.5,
                        color: AppColors.amberAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              GestureDetector(
                onTap: () {
                  HapticsUtil.selectionTick();
                  setState(() {
                    _selectionMode = !_selectionMode;
                    _selectedIds.clear();
                  });
                },
                child: Text(
                  _selectionMode ? 'Done' : 'Select',
                  style: AppTypography.body.copyWith(
                    fontSize: 13.5,
                    color: _selectionMode
                        ? AppColors.amberAccent
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          if (widget.photos.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.surfaceDark,
                borderRadius: BorderRadius.circular(16),
                border:
                    Border.all(color: AppColors.surfaceBorder.withOpacity(0.5)),
              ),
              child: Column(
                children: [
                  const Icon(Icons.photo_library_outlined,
                      size: 36, color: AppColors.textSecondary),
                  const SizedBox(height: 12),
                  Text('No negatives yet',
                      style:
                          AppTypography.filmHeadline.copyWith(fontSize: 16)),
                  const SizedBox(height: 6),
                  Text(
                    'Import from your camera roll, triage an SD card, or restore sample frames.',
                    style: AppTypography.caption,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: widget.onRestoreSamples,
                    child: Text(
                      'Restore sample negatives',
                      style: AppTypography.body.copyWith(
                        color: AppColors.amberAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            ...List.generate(widget.photos.length, (i) {
              final photo = widget.photos[i];
              return FilmFrameCard(
                photo: photo,
                filmEngine: widget.filmEngine,
                indexNumber: i + 1,
                selectionMode: _selectionMode,
                isSelected: _selectedIds.contains(photo.id),
                onTap: () {
                  if (_selectionMode) {
                    setState(() {
                      if (_selectedIds.contains(photo.id)) {
                        _selectedIds.remove(photo.id);
                      } else {
                        _selectedIds.add(photo.id);
                      }
                    });
                  } else {
                    _openEditor(photo);
                  }
                },
              );
            }),

          // Import photos & SD card Action Row
          Row(
            children: [
              Expanded(
                flex: 3,
                child: GestureDetector(
                  onTap: _openImportPhotos,
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppColors.amberAccent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Center(
                      child: Text(
                        'Import photos',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: _openSdCardTriage,
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDark,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: AppColors.surfaceBorder.withOpacity(0.55)),
                    ),
                    child: const Center(
                      child: Text(
                        'SD card',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Lab Status / Teaser Card
          GestureDetector(
            onTap: () {
              HapticsUtil.selectionTick();
              widget.onSwitchToLabTab();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.surfaceDark,
                borderRadius: BorderRadius.circular(14),
                border:
                    Border.all(color: AppColors.surfaceBorder.withOpacity(0.5)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: activeBatch != null
                          ? AppColors.amberAccent
                          : AppColors.slideTeal,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          activeBatch != null
                              ? 'Developing in the lab (${activeBatch.formattedRemainingTime})'
                              : (completedBatch != null
                                  ? 'Your developed roll is ready!'
                                  : 'A little patience. A little magic.'),
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          activeBatch != null
                              ? 'Shake to agitate or tap to check progress.'
                              : (completedBatch != null
                                  ? 'Tap to reveal ${completedBatch.photos.length} negatives.'
                                  : 'Shoot a roll, then develop it in the lab.'),
                          style: AppTypography.caption.copyWith(
                            fontSize: 12,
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
          ),
        ],
      ),
    );
  }
}
