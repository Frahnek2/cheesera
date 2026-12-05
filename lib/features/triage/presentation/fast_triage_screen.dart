import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/haptics_util.dart';
import '../../../core/utils/sample_images_data.dart';
import '../../../models/film_preset.dart';
import '../../../models/film_recipe.dart';
import '../../../models/photo_item.dart';
import '../../../services/external_media/media_source_adapter.dart';
import '../../../services/external_media/media_volume.dart';
import '../../../services/film_engine/film_engine.dart';
import '../../../services/llm/default_llm_curation_service.dart';
import '../../../services/llm/llm_curation_service.dart';
import '../../../services/llm/llm_models.dart';
import '../../../services/recipe_service/recipe_provider.dart';
import '../../../widgets/cheesera_cta_button.dart';
import '../../../widgets/cheesera_page_header.dart';
import '../../../widgets/grain_canvas.dart';
import '../../llm/presentation/batch_curation_screen.dart';

enum TriageDecision { unreviewed, keep, reject, flag }

class TriageItem {
  final String id;
  final String filename;
  final Uint8List bytes;
  TriageDecision decision;
  FilmRecipe recipe;

  TriageItem({
    required this.id,
    required this.filename,
    required this.bytes,
    this.decision = TriageDecision.unreviewed,
    required this.recipe,
  });
}

/// Fast-Triage & Culling screen matching `Cheesera — Triage.jpg`.
class FastTriageScreen extends StatefulWidget {
  final MediaVolume volume;
  final FilmEngine filmEngine;
  final RecipeProvider recipeProvider;
  final MediaSourceAdapter mediaAdapter;
  final LlmCurationService? llmService;
  final Function(List<PhotoItem> imported) onImportCompleted;

  const FastTriageScreen({
    super.key,
    required this.volume,
    required this.filmEngine,
    required this.recipeProvider,
    required this.mediaAdapter,
    this.llmService,
    required this.onImportCompleted,
  });

  @override
  State<FastTriageScreen> createState() => _FastTriageScreenState();
}

class _FastTriageScreenState extends State<FastTriageScreen> {
  final List<TriageItem> _items = [];
  int _currentIndex = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadVolumePhotos();
  }

  Future<void> _loadVolumePhotos() async {
    setState(() => _isLoading = true);

    final defaultRecipe =
        widget.recipeProvider.getRecipeById(FilmPreset.portra400.id);
    final files = await widget.mediaAdapter.scanVolumePhotos(widget.volume);

    if (files.isNotEmpty) {
      for (final f in files) {
        try {
          final bytes = await f.readAsBytes();
          final name =
              f.uri.pathSegments.isNotEmpty ? f.uri.pathSegments.last : f.path;
          _items.add(TriageItem(
            id: 'triage_${f.path.hashCode}',
            filename: name,
            bytes: bytes,
            recipe: defaultRecipe,
          ));
        } catch (_) {}
      }
    }

    if (_items.isEmpty) {
      final samples = [
        SampleImagesData.getGoldenCoast(),
        SampleImagesData.getMidnightNeon(),
        SampleImagesData.getStudioPortrait(),
        SampleImagesData.getGoldenCoast(),
        SampleImagesData.getMidnightNeon(),
      ];

      for (int i = 0; i < samples.length; i++) {
        _items.add(TriageItem(
          id: 'mock_triage_$i',
          filename: 'DSCF0${248 + i}.JPG',
          bytes: samples[i],
          recipe: defaultRecipe,
        ));
      }
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  int get keepCount =>
      _items.where((i) => i.decision == TriageDecision.keep).length;
  int get rejectCount =>
      _items.where((i) => i.decision == TriageDecision.reject).length;
  int get flagCount =>
      _items.where((i) => i.decision == TriageDecision.flag).length;

  void _applyDecision(TriageDecision decision) {
    if (_items.isEmpty) return;

    setState(() {
      _items[_currentIndex].decision = decision;
      if (_currentIndex < _items.length - 1) {
        _currentIndex++;
      }
    });
    HapticsUtil.selectionTick();
  }

  void _applyRecipeToCurrent(FilmPreset preset) {
    if (_items.isEmpty) return;
    HapticsUtil.selectionTick();
    final recipe = FilmRecipe.fromPreset(preset);
    setState(() {
      _items[_currentIndex].recipe = recipe;
    });
  }

  void _applyRecipeToAllKeeps(FilmPreset preset) {
    HapticsUtil.lightSnap();
    final recipe = FilmRecipe.fromPreset(preset);
    setState(() {
      for (final item in _items) {
        if (item.decision == TriageDecision.keep) {
          item.recipe = recipe;
        }
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Applied ${preset.name} to all keeps'),
        backgroundColor: AppColors.surfaceElevated,
        duration: const Duration(milliseconds: 1400),
      ),
    );
  }

  Future<void> _openAiBatchCuration() async {
    HapticsUtil.selectionTick();
    final service = widget.llmService ?? DefaultLlmCurationService();

    final currentPhotos = _items
        .map((i) => PhotoItem(
              id: i.id,
              title: i.filename,
              originalBytes: i.bytes,
              recipe: i.recipe,
              createdAt: DateTime.now(),
            ))
        .toList();

    final result = await Navigator.of(context).push<BatchCurationResult>(
      MaterialPageRoute(
        builder: (_) => BatchCurationScreen(
          photos: currentPhotos,
          availableRecipes: widget.recipeProvider.recipes,
          llmService: service,
          filmEngine: widget.filmEngine,
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        final topPickIds = result.selectedTopPicks.map((p) => p.id).toSet();
        for (final item in _items) {
          if (topPickIds.contains(item.id)) {
            item.decision = TriageDecision.keep;
            final picked = result.selectedTopPicks
                .firstWhere((p) => p.id == item.id);
            item.recipe = picked.recipe;
          } else {
            item.decision = TriageDecision.reject;
          }
        }
      });
    }
  }

  void _finalizeIngest() {
    final keeps =
        _items.where((i) => i.decision == TriageDecision.keep).toList();
    if (keeps.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mark at least 1 photo as Keep before importing.'),
          backgroundColor: AppColors.surfaceElevated,
        ),
      );
      return;
    }

    HapticsUtil.heavyAffirmation();
    final List<PhotoItem> imported = keeps.map((k) {
      return PhotoItem(
        id: 'sd_ingest_${DateTime.now().millisecondsSinceEpoch}_${k.id}',
        title: k.filename,
        originalBytes: k.bytes,
        recipe: k.recipe,
        createdAt: DateTime.now(),
        frameRatio: FrameRatio.ratio3_2,
      );
    }).toList();

    widget.onImportCompleted(imported);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final currentItem = _items.isNotEmpty ? _items[_currentIndex] : null;
    final matrix = currentItem != null
        ? widget.filmEngine.getPreviewColorMatrix(currentItem.recipe)
        : null;

    return Scaffold(
      backgroundColor: AppColors.darkroomBackground,
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.amberAccent))
            : currentItem == null
                ? const Center(child: Text('No photos found on storage media.'))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const CheeseraPageHeader(
                        title: 'Fast triage',
                        subtitle: 'Keep the frames that feel like something.',
                      ),

                      // Filename & Index Bar
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 6),
                        child: Row(
                          children: [
                            Text(
                              currentItem.filename.toUpperCase(),
                              style: AppTypography.filmMetadata.copyWith(
                                color: AppColors.textPrimary,
                                fontSize: 12.5,
                              ),
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: _currentIndex > 0
                                  ? () {
                                      HapticsUtil.selectionTick();
                                      setState(() => _currentIndex--);
                                    }
                                  : null,
                              child: const Icon(Icons.chevron_left_rounded,
                                  size: 18, color: AppColors.textSecondary),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(
                                '${(_currentIndex + 1).toString().padLeft(3, '0')} / ${_items.length}',
                                style: AppTypography.filmMetadata.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: _currentIndex < _items.length - 1
                                  ? () {
                                      HapticsUtil.selectionTick();
                                      setState(() => _currentIndex++);
                                    }
                                  : null,
                              child: const Icon(Icons.chevron_right_rounded,
                                  size: 18, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),

                      // Main Culling Image Preview
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: GestureDetector(
                            onHorizontalDragEnd: (details) {
                              final vx = details.primaryVelocity ?? 0;
                              if (vx < -200 &&
                                  _currentIndex < _items.length - 1) {
                                HapticsUtil.selectionTick();
                                setState(() => _currentIndex++);
                              } else if (vx > 200 && _currentIndex > 0) {
                                HapticsUtil.selectionTick();
                                setState(() => _currentIndex--);
                              }
                            },
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  GrainCanvas(
                                    amount: currentItem.recipe.grainAmount,
                                    size: currentItem.recipe.grainSizeAmount,
                                    child: ColorFiltered(
                                      colorFilter: ColorFilter.matrix(matrix!),
                                      child: Image.memory(
                                        currentItem.bytes,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                  if (currentItem.decision !=
                                      TriageDecision.unreviewed)
                                    Positioned(
                                      top: 12,
                                      right: 12,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.75),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: currentItem.decision ==
                                                    TriageDecision.keep
                                                ? AppColors.slideTeal
                                                : (currentItem.decision ==
                                                        TriageDecision.reject
                                                    ? AppColors.filmRed
                                                    : AppColors.amberAccent),
                                          ),
                                        ),
                                        child: Text(
                                          currentItem.decision.name
                                              .toUpperCase(),
                                          style: AppTypography.filmMetadata
                                              .copyWith(
                                            fontSize: 10,
                                            color: currentItem.decision ==
                                                    TriageDecision.keep
                                                ? AppColors.slideTeal
                                                : (currentItem.decision ==
                                                        TriageDecision.reject
                                                    ? AppColors.filmRed
                                                    : AppColors.amberAccent),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Tally Line: 12 KEEP   5 FLAG   3 REJECT
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          children: [
                            Text(
                              '$keepCount  KEEP',
                              style: AppTypography.filmMetadata.copyWith(
                                  fontSize: 11, color: AppColors.slideTeal),
                            ),
                            const SizedBox(width: 16),
                            Text(
                              '$flagCount  FLAG',
                              style: AppTypography.filmMetadata.copyWith(
                                  fontSize: 11, color: AppColors.amberAccent),
                            ),
                            const SizedBox(width: 16),
                            Text(
                              '$rejectCount  REJECT',
                              style: AppTypography.filmMetadata.copyWith(
                                  fontSize: 11, color: AppColors.filmRed),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Reject | Flag | Keep Buttons
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          children: [
                            Expanded(
                              child: _DecisionButton(
                                icon: Icons.close_rounded,
                                label: 'Reject',
                                borderColor: AppColors.filmRed,
                                onTap: () =>
                                    _applyDecision(TriageDecision.reject),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _DecisionButton(
                                icon: Icons.star_border_rounded,
                                label: 'Flag',
                                borderColor: AppColors.amberAccent,
                                onTap: () =>
                                    _applyDecision(TriageDecision.flag),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _DecisionButton(
                                icon: Icons.check_rounded,
                                label: 'Keep',
                                borderColor: AppColors.slideTeal,
                                onTap: () =>
                                    _applyDecision(TriageDecision.keep),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Horizontal Quick Recipe Strip
                      SizedBox(
                        height: 40,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: FilmPreset.allPresets.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, idx) {
                            final p = FilmPreset.allPresets[idx];
                            final selected =
                                currentItem.recipe.preset.id == p.id;
                            return GestureDetector(
                              onTap: () => _applyRecipeToCurrent(p),
                              onLongPress: () => _applyRecipeToAllKeeps(p),
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.amberAccent
                                      : AppColors.surfaceDark,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: selected
                                        ? AppColors.amberAccent
                                        : AppColors.surfaceBorder
                                            .withOpacity(0.5),
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    p.id == 'trix_400' ? 'Tri-X' : p.name,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: selected
                                          ? Colors.black
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 10),

                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          'Long-press a recipe to apply it to every keep.',
                          style: AppTypography.caption.copyWith(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: CheeseraCtaButton(
                          label: 'Curate this batch with AI',
                          isPrimary: false,
                          onPressed: _openAiBatchCuration,
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                        child: CheeseraCtaButton(
                          label: keepCount > 0
                              ? 'Import $keepCount keep${keepCount == 1 ? '' : 's'}'
                              : 'Import keeps',
                          onPressed: keepCount > 0 ? _finalizeIngest : null,
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

class _DecisionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color borderColor;
  final VoidCallback onTap;

  const _DecisionButton({
    required this.icon,
    required this.label,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor.withOpacity(0.85), width: 1.1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: AppColors.textPrimary),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
