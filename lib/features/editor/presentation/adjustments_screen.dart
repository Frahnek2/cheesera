import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/haptics_util.dart';
import '../../../models/film_recipe.dart';
import '../../../models/photo_item.dart';
import '../../../services/film_engine/film_engine.dart';
import '../../../services/recipe_service/recipe_provider.dart';
import '../../../widgets/cheesera_cta_button.dart';
import '../../../widgets/cheesera_page_header.dart';
import '../../../widgets/grain_canvas.dart';
import '../../../widgets/tactile_slider.dart';
import 'fujifilm_recipe_screen.dart';

/// Full-screen Film Adjustments screen matching `Cheesera — Adjustments.jpg`:
/// Live preview banner, recipe header with Reset, 6 fine-tuning sliders,
/// link to Fujifilm camera parameters, and Apply CTA.
class AdjustmentsScreen extends StatefulWidget {
  final PhotoItem photo;
  final FilmRecipe initialRecipe;
  final FilmEngine filmEngine;
  final RecipeProvider? recipeProvider;

  const AdjustmentsScreen({
    super.key,
    required this.photo,
    required this.initialRecipe,
    required this.filmEngine,
    this.recipeProvider,
  });

  @override
  State<AdjustmentsScreen> createState() => _AdjustmentsScreenState();
}

class _AdjustmentsScreenState extends State<AdjustmentsScreen> {
  late FilmRecipe _recipe;

  @override
  void initState() {
    super.initState();
    _recipe = widget.initialRecipe;
  }

  Future<void> _openFujifilmParameters() async {
    HapticsUtil.selectionTick();
    final updated = await Navigator.of(context).push<FilmRecipe>(
      MaterialPageRoute(
        builder: (_) => FujifilmRecipeScreen(
          recipe: _recipe,
          recipeProvider: widget.recipeProvider,
        ),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _recipe = updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final matrix = widget.filmEngine.getPreviewColorMatrix(_recipe);
    final stockFullTitle =
        '${_recipe.preset.manufacturer} ${_recipe.preset.name}';

    return Scaffold(
      backgroundColor: AppColors.darkroomBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CheeseraPageHeader(
              title: 'Film adjustments',
              subtitle: 'Make this frame your own.',
            ),

            // Landscape live preview card
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 122,
                  width: double.infinity,
                  child: GrainCanvas(
                    amount: _recipe.grainAmount,
                    size: _recipe.grainSizeAmount,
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
            ),

            const SizedBox(height: 16),

            // Recipe Title & Reset
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      stockFullTitle,
                      style: AppTypography.filmHeadline.copyWith(fontSize: 17),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      HapticsUtil.lightSnap();
                      setState(() => _recipe = _recipe.reset());
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 4),
                      child: Text(
                        'Reset',
                        style: AppTypography.body.copyWith(
                          color: AppColors.amberAccent,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 6),

            // 6 Continuous Chemistry Sliders
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  TactileSlider(
                    label: 'Exposure',
                    value: _recipe.exposure,
                    min: -2.0,
                    max: 2.0,
                    divisions: 40,
                    valueFormatter: (v) =>
                        '${v >= 0 ? '+' : ''}${v.toStringAsFixed(1)}',
                    onChanged: (v) =>
                        setState(() => _recipe = _recipe.copyWith(exposure: v)),
                  ),
                  TactileSlider(
                    label: 'Contrast',
                    value: _recipe.contrast * 100,
                    min: -100,
                    max: 100,
                    divisions: 100,
                    valueFormatter: (v) =>
                        '${v >= 0 ? '+' : ''}${v.round()}',
                    onChanged: (v) => setState(
                        () => _recipe = _recipe.copyWith(contrast: v / 100.0)),
                  ),
                  TactileSlider(
                    label: 'Saturation',
                    value: _recipe.colorSaturation * 25,
                    min: -100,
                    max: 100,
                    divisions: 100,
                    valueFormatter: (v) =>
                        '${v >= 0 ? '+' : ''}${v.round()}',
                    onChanged: (v) => setState(() =>
                        _recipe = _recipe.copyWith(colorSaturation: v / 25.0)),
                  ),
                  TactileSlider(
                    label: 'Temperature',
                    value: _recipe.warmth * 100,
                    min: -100,
                    max: 100,
                    divisions: 100,
                    valueFormatter: (v) =>
                        '${v >= 0 ? '+' : ''}${v.round()}',
                    onChanged: (v) => setState(
                        () => _recipe = _recipe.copyWith(warmth: v / 100.0)),
                  ),
                  TactileSlider(
                    label: 'Grain',
                    value: _recipe.grainAmount * 100,
                    min: 0,
                    max: 100,
                    divisions: 100,
                    valueFormatter: (v) => '${v.round()}',
                    onChanged: (v) => setState(() =>
                        _recipe = _recipe.copyWith(grainAmount: v / 100.0)),
                  ),
                  TactileSlider(
                    label: 'Vignette',
                    value: _recipe.vignette * 100,
                    min: 0,
                    max: 100,
                    divisions: 100,
                    valueFormatter: (v) => '${v.round()}',
                    onChanged: (v) => setState(() =>
                        _recipe = _recipe.copyWith(vignette: v / 100.0)),
                  ),

                  const SizedBox(height: 12),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: CheeseraCtaButton(
                      label: 'Fujifilm camera parameters',
                      isPrimary: false,
                      trailingIcon: Icons.chevron_right_rounded,
                      onPressed: _openFujifilmParameters,
                    ),
                  ),

                  const SizedBox(height: 14),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      'Center detents return each adjustment to zero.',
                      style: AppTypography.caption.copyWith(
                        fontSize: 12,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: CheeseraCtaButton(
                label: 'Apply adjustments',
                onPressed: () => Navigator.of(context).pop(_recipe),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
