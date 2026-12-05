import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/haptics_util.dart';
import '../../../models/film_recipe.dart';
import '../../../models/photo_item.dart';
import '../../../services/film_engine/film_engine.dart';
import '../../../services/llm/image_feature_extractor.dart';
import '../../../services/llm/llm_curation_service.dart';
import '../../../services/llm/llm_models.dart';
import '../../../services/recipe_service/recipe_provider.dart';
import '../../../widgets/cheesera_cta_button.dart';
import '../../../widgets/cheesera_page_header.dart';
import '../../../widgets/grain_canvas.dart';
import '../../recipes/presentation/recipes_screen.dart';

/// Full-screen on-device Recipe Suggestion screen matching `Cheesera — Suggestion.jpg`.
class RecipeSuggestionScreen extends StatefulWidget {
  final PhotoItem photo;
  final FilmEngine filmEngine;
  final LlmCurationService llmService;
  final RecipeProvider recipeProvider;

  const RecipeSuggestionScreen({
    super.key,
    required this.photo,
    required this.filmEngine,
    required this.llmService,
    required this.recipeProvider,
  });

  @override
  State<RecipeSuggestionScreen> createState() => _RecipeSuggestionScreenState();
}

class _RecipeSuggestionScreenState extends State<RecipeSuggestionScreen> {
  RecipeSuggestionResult? _suggestion;
  late final ImageAnalysisMetadata _analysis;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _analysis = ImageFeatureExtractor.analyze(widget.photo.originalBytes);
    _runSuggestion();
  }

  Future<void> _runSuggestion() async {
    final result = await widget.llmService.suggestRecipe(
      photo: widget.photo,
      availableRecipes: widget.recipeProvider.recipes,
    );
    if (mounted) {
      setState(() {
        _suggestion = result;
        _isLoading = false;
      });
    }
  }

  Future<void> _chooseAnotherRecipe() async {
    HapticsUtil.selectionTick();
    final picked = await Navigator.of(context).push<FilmRecipe>(
      MaterialPageRoute(
        builder: (_) => RecipesScreen(
          recipeProvider: widget.recipeProvider,
          selectedRecipe: _suggestion?.suggestedRecipe,
          onSelectRecipe: (_) {},
        ),
      ),
    );
    if (picked != null && mounted) {
      Navigator.of(context).pop(picked);
    }
  }

  String _warmthLabel(double warmth) {
    if (warmth > 0.15) return 'Warm';
    if (warmth < -0.15) return 'Cool';
    return 'Neutral';
  }

  String _contrastLabel(double contrast) {
    if (contrast > 0.65) return 'High';
    if (contrast < 0.35) return 'Soft';
    return 'Medium';
  }

  @override
  Widget build(BuildContext context) {
    final suggestion = _suggestion;
    final recipe = suggestion?.suggestedRecipe ?? widget.photo.recipe;
    final matrix = widget.filmEngine.getPreviewColorMatrix(recipe);
    final isLocalGguf = suggestion?.backendUsed == LlmBackendType.onDeviceGguf;

    final fullRecipeTitle =
        '${recipe.preset.manufacturer} ${recipe.preset.name}';

    return Scaffold(
      backgroundColor: AppColors.darkroomBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CheeseraPageHeader(
              title: 'Recipe suggestion',
              subtitle: 'A second opinion, entirely on-device.',
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                children: [
                  // Preview Frame
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      height: 158,
                      width: double.infinity,
                      child: GrainCanvas(
                        amount: recipe.grainAmount,
                        size: recipe.grainSizeAmount,
                        child: ColorFiltered(
                          colorFilter: ColorFilter.matrix(matrix),
                          child: Image.memory(
                            widget.photo.originalBytes,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Recommended Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.surfaceBorder.withOpacity(0.55)),
                    ),
                    child: _isLoading
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Center(
                              child: CircularProgressIndicator(
                                  color: AppColors.amberAccent),
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'RECOMMENDED FOR THIS FRAME',
                                style: AppTypography.filmMetadata.copyWith(
                                  fontSize: 10.5,
                                  color: AppColors.amberAccent,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                fullRecipeTitle,
                                style: AppTypography.filmHeadline
                                    .copyWith(fontSize: 21),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                suggestion!.reasoning,
                                style: AppTypography.body.copyWith(
                                  fontSize: 13.5,
                                  color: AppColors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                  ),

                  const SizedBox(height: 20),

                  // 3-Row Photographic Metrics
                  _MetricRow(
                    label: 'Color temperature / warmth',
                    value:
                        '${_analysis.colorTemperatureK.round()} K \u00B7 ${_warmthLabel(_analysis.warmthScore)}',
                  ),
                  const SizedBox(height: 12),
                  _MetricRow(
                    label: 'Luminance / contrast',
                    value:
                        '${(_analysis.averageLuminance * 100).round()}% \u00B7 ${_contrastLabel(_analysis.contrastRatio)}',
                  ),
                  const SizedBox(height: 12),
                  _MetricRow(
                    label: 'Dominant tones',
                    value: _analysis.dominantTones.join(' \u00B7 '),
                  ),

                  const SizedBox(height: 20),

                  // Fallback Status
                  Text(
                    isLocalGguf
                        ? 'On-device model: ${widget.llmService.activeModelName}'
                        : 'Expert fallback active',
                    style: AppTypography.body.copyWith(
                      color: AppColors.slideTeal,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isLocalGguf
                        ? 'Recommendations generated locally on hardware with zero cloud calls.'
                        : 'No model loaded. The photographic rule engine still recommends recipes entirely on-device.',
                    style: AppTypography.caption.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: 20),

                  CheeseraCtaButton(
                    label: 'Choose another recipe',
                    isPrimary: false,
                    onPressed: _chooseAnotherRecipe,
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: CheeseraCtaButton(
                label: 'Apply ${recipe.preset.name}',
                onPressed: _isLoading
                    ? null
                    : () => Navigator.of(context).pop(recipe),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetricRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypography.body.copyWith(
              color: AppColors.textSecondary,
              fontSize: 13.5,
            ),
          ),
        ),
        Flexible(
          child: Text(
            value,
            style: AppTypography.body.copyWith(
              color: AppColors.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
