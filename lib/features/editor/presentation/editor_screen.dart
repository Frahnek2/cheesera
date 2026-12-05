import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/haptics_util.dart';
import '../../../models/film_preset.dart';
import '../../../models/film_recipe.dart';
import '../../../models/photo_item.dart';
import '../../../services/film_engine/film_engine.dart';
import '../../../services/llm/default_llm_curation_service.dart';
import '../../../services/llm/llm_curation_service.dart';
import '../../../services/recipe_service/recipe_provider.dart';
import '../../../services/settings/app_settings_service.dart';
import '../../../widgets/before_after_slider.dart';
import '../../../widgets/cheesera_cta_button.dart';
import '../../../widgets/cheesera_page_header.dart';
import '../../../widgets/grain_canvas.dart';
import '../../llm/presentation/recipe_suggestion_screen.dart';
import 'adjustments_screen.dart';
import 'export_screen.dart';

/// Interactive photo editor screen matching `Cheesera — Editor.jpg`.
class EditorScreen extends StatefulWidget {
  final PhotoItem photo;
  final FilmEngine filmEngine;
  final RecipeProvider? recipeProvider;
  final LlmCurationService? llmService;
  final AppSettingsService? settingsService;

  const EditorScreen({
    super.key,
    required this.photo,
    required this.filmEngine,
    this.recipeProvider,
    this.llmService,
    this.settingsService,
  });

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late FilmRecipe _currentRecipe;
  late FrameRatio _currentRatio;

  @override
  void initState() {
    super.initState();
    _currentRecipe = widget.photo.recipe;
    _currentRatio = widget.photo.frameRatio;
  }

  void _onPresetSelected(FilmPreset preset) {
    HapticsUtil.lightSnap();
    setState(() {
      _currentRecipe = FilmRecipe.fromPreset(preset);
    });
  }

  Future<void> _openAdjustments() async {
    HapticsUtil.selectionTick();
    final updated = await Navigator.of(context).push<FilmRecipe>(
      MaterialPageRoute(
        builder: (_) => AdjustmentsScreen(
          photo: widget.photo,
          initialRecipe: _currentRecipe,
          filmEngine: widget.filmEngine,
          recipeProvider: widget.recipeProvider,
        ),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _currentRecipe = updated);
    }
  }

  Future<void> _openSuggestRecipe() async {
    HapticsUtil.selectionTick();
    final provider = widget.recipeProvider ?? RecipeProvider();
    final service = widget.llmService ?? DefaultLlmCurationService();

    final selected = await Navigator.of(context).push<FilmRecipe>(
      MaterialPageRoute(
        builder: (_) => RecipeSuggestionScreen(
          photo: widget.photo,
          filmEngine: widget.filmEngine,
          llmService: service,
          recipeProvider: provider,
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() => _currentRecipe = selected);
    }
  }

  void _openExport() {
    HapticsUtil.lightSnap();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ExportScreen(
          photo: widget.photo,
          recipe: _currentRecipe,
          frameRatio: _currentRatio,
          filmEngine: widget.filmEngine,
          settingsService: widget.settingsService,
        ),
      ),
    );
  }

  void _saveAndExit() {
    final updatedPhoto = widget.photo.copyWith(
      recipe: _currentRecipe,
      frameRatio: _currentRatio,
    );
    Navigator.of(context).pop(updatedPhoto);
  }

  @override
  Widget build(BuildContext context) {
    final previewMatrix = widget.filmEngine.getPreviewColorMatrix(_currentRecipe);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _saveAndExit();
      },
      child: Scaffold(
        backgroundColor: AppColors.darkroomBackground,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CheeseraPageHeader(
                title: 'Photo editor',
                subtitle: 'Find your light.',
                onBack: _saveAndExit,
              ),

              // Main Interactive Before / After Viewport
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: AspectRatio(
                        aspectRatio: _currentRatio.aspectRatio,
                        child: BeforeAfterSlider(
                          afterLabel: _currentRecipe.preset.name.toUpperCase(),
                          beforeChild: Image.memory(
                            widget.photo.originalBytes,
                            fit: BoxFit.cover,
                          ),
                          afterChild: GrainCanvas(
                            amount: _currentRecipe.grainAmount,
                            size: _currentRecipe.grainSizeAmount,
                            child: ColorFiltered(
                              colorFilter: ColorFilter.matrix(previewMatrix),
                              child: Image.memory(
                                widget.photo.originalBytes,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Aspect Ratio Selector Row: 3:2 35mm | 4:5 | 1:1 | 65:24 X-Pan
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: FrameRatio.values.map((ratio) {
                    final active = _currentRatio == ratio;
                    return Expanded(
                      flex: ratio == FrameRatio.ratio3_2 ||
                              ratio == FrameRatio.ratioXPan
                          ? 3
                          : 2,
                      child: GestureDetector(
                        onTap: () {
                          HapticsUtil.selectionTick();
                          setState(() => _currentRatio = ratio);
                        },
                        child: Container(
                          margin: EdgeInsets.only(
                            right: ratio == FrameRatio.ratioXPan ? 0 : 8,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.amberAccent
                                : AppColors.surfaceDark,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: active
                                  ? AppColors.amberAccent
                                  : AppColors.surfaceBorder.withOpacity(0.5),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              ratio.pillLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: active
                                    ? Colors.black
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 16),

              // FILM STOCK Horizontal Selector
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'FILM STOCK',
                  style: AppTypography.filmMetadata.copyWith(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 46,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: FilmPreset.allPresets.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, idx) {
                    final preset = FilmPreset.allPresets[idx];
                    final isSelected = _currentRecipe.preset.id == preset.id;
                    return GestureDetector(
                      onTap: () => _onPresetSelected(preset),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.amberAccent
                              : AppColors.surfaceDark,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.amberAccent
                                : AppColors.surfaceBorder.withOpacity(0.5),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            preset.name,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: isSelected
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

              const SizedBox(height: 12),

              // Adjust recipe & Suggest a recipe
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: _SecondaryHalfButton(
                        label: 'Adjust recipe',
                        onTap: _openAdjustments,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SecondaryHalfButton(
                        label: 'Suggest a recipe',
                        onTap: _openSuggestRecipe,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Drag the divider to compare your original.',
                  style: AppTypography.caption.copyWith(
                    fontSize: 12,
                    color: AppColors.textTertiary,
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                child: CheeseraCtaButton(
                  label: 'Export',
                  onPressed: _openExport,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SecondaryHalfButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _SecondaryHalfButton({
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(12),
          border:
              Border.all(color: AppColors.surfaceBorder.withOpacity(0.55)),
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
