import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/haptics_util.dart';
import '../../../models/film_preset.dart';
import '../../../models/film_recipe.dart';
import '../../../services/recipe_service/recipe_provider.dart';
import '../../../widgets/cheesera_cta_button.dart';
import '../../../widgets/cheesera_page_header.dart';

/// Fujifilm X-Series camera parameter editor screen matching `Cheesera — Fujifilm.jpg`.
class FujifilmRecipeScreen extends StatefulWidget {
  final FilmRecipe recipe;
  final RecipeProvider? recipeProvider;

  const FujifilmRecipeScreen({
    super.key,
    required this.recipe,
    this.recipeProvider,
  });

  @override
  State<FujifilmRecipeScreen> createState() => _FujifilmRecipeScreenState();
}

class _FujifilmRecipeScreenState extends State<FujifilmRecipeScreen> {
  late FilmRecipe _recipe;

  @override
  void initState() {
    super.initState();
    _recipe = widget.recipe;
  }

  void _cycleSimulation() {
    HapticsUtil.selectionTick();
    final all = FilmPreset.allPresets;
    final idx = all.indexWhere((p) => p.id == _recipe.preset.id);
    final next = all[(idx + 1) % all.length];
    setState(() {
      _recipe = _recipe.copyWith(preset: next);
    });
  }

  void _cycleDynamicRange() {
    HapticsUtil.selectionTick();
    const options = ['DR100', 'DR200', 'DR400', 'Auto'];
    final idx = options.indexOf(_recipe.dynamicRange);
    final next = options[(idx + 1) % options.length];
    setState(() => _recipe = _recipe.copyWith(dynamicRange: next));
  }

  void _cycleGrain() {
    HapticsUtil.selectionTick();
    final nextRough = GrainRoughness
        .values[(_recipe.grainRoughness.index + 1) % GrainRoughness.values.length];
    final nextSize = _recipe.grainRoughness == GrainRoughness.strong
        ? (GrainSize
            .values[(_recipe.grainSize.index + 1) % GrainSize.values.length])
        : _recipe.grainSize;

    final amount = nextRough == GrainRoughness.off
        ? 0.0
        : (nextRough == GrainRoughness.weak ? 0.28 : 0.55);
    setState(() {
      _recipe = _recipe.copyWith(
        grainRoughness: nextRough,
        grainSize: nextSize,
        grainAmount: amount,
        grainSizeValue: nextSize == GrainSize.large ? 1.4 : 1.0,
      );
    });
  }

  ColorChromeState _nextChrome(ColorChromeState current) {
    return ColorChromeState
        .values[(current.index + 1) % ColorChromeState.values.length];
  }

  void _openWhiteBalanceSheet() {
    HapticsUtil.selectionTick();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('White balance shift',
                      style: AppTypography.filmHeadline.copyWith(fontSize: 17)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: WhiteBalanceMode.values.map((m) {
                      final active = _recipe.whiteBalanceMode == m;
                      return GestureDetector(
                        onTap: () {
                          HapticsUtil.selectionTick();
                          setSheetState(() {});
                          setState(() =>
                              _recipe = _recipe.copyWith(whiteBalanceMode: m));
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.amberAccent
                                : AppColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            _capitalize(m.name),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: active
                                  ? Colors.black
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text('Red shift: ${_signed(_recipe.wbShiftR)}',
                          style: AppTypography.body),
                      const Spacer(),
                      IconButton(
                        onPressed: () {
                          final v = (_recipe.wbShiftR - 1).clamp(-9, 9);
                          setSheetState(() {});
                          setState(() => _recipe = _recipe.copyWith(
                              wbShiftR: v,
                              warmth: (v * 0.05 - _recipe.wbShiftB * 0.04)
                                  .clamp(-1.0, 1.0)));
                        },
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      IconButton(
                        onPressed: () {
                          final v = (_recipe.wbShiftR + 1).clamp(-9, 9);
                          setSheetState(() {});
                          setState(() => _recipe = _recipe.copyWith(
                              wbShiftR: v,
                              warmth: (v * 0.05 - _recipe.wbShiftB * 0.04)
                                  .clamp(-1.0, 1.0)));
                        },
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text('Blue shift: ${_signed(_recipe.wbShiftB)}',
                          style: AppTypography.body),
                      const Spacer(),
                      IconButton(
                        onPressed: () {
                          final v = (_recipe.wbShiftB - 1).clamp(-9, 9);
                          setSheetState(() {});
                          setState(() => _recipe = _recipe.copyWith(
                              wbShiftB: v,
                              warmth: (_recipe.wbShiftR * 0.05 - v * 0.04)
                                  .clamp(-1.0, 1.0)));
                        },
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      IconButton(
                        onPressed: () {
                          final v = (_recipe.wbShiftB + 1).clamp(-9, 9);
                          setSheetState(() {});
                          setState(() => _recipe = _recipe.copyWith(
                              wbShiftB: v,
                              warmth: (_recipe.wbShiftR * 0.05 - v * 0.04)
                                  .clamp(-1.0, 1.0)));
                        },
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _saveAndClose() async {
    HapticsUtil.heavyAffirmation();
    if (widget.recipeProvider != null) {
      final saved = _recipe.copyWith(
        id: _recipe.isCustom
            ? _recipe.id
            : 'custom_${DateTime.now().millisecondsSinceEpoch}',
        title: _recipe.isCustom
            ? _recipe.title
            : '${_recipe.preset.name} Custom',
        isCustom: true,
        author: 'User Recipe',
      );
      await widget.recipeProvider!.saveCustomRecipe(saved);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved "${saved.title}" to My recipes'),
            backgroundColor: AppColors.surfaceElevated,
          ),
        );
        Navigator.of(context).pop(saved);
      }
      return;
    }
    Navigator.of(context).pop(_recipe);
  }

  String _signed(num value) {
    final v = value == value.roundToDouble() ? value.round() : value;
    if (v > 0) return '+$v';
    return '$v';
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

  @override
  Widget build(BuildContext context) {
    final bannerText =
        '${_recipe.preset.name.toUpperCase()}  /  CUSTOM RECIPE';
    final grainLabel =
        '${_capitalize(_recipe.grainRoughness.name)} \u00B7 ${_capitalize(_recipe.grainSize.name)}';
    final wbLabel =
        '${_capitalize(_recipe.whiteBalanceMode.name)} \u00B7 R ${_signed(_recipe.wbShiftR)} / B ${_signed(_recipe.wbShiftB)}';

    return Scaffold(
      backgroundColor: AppColors.darkroomBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CheeseraPageHeader(
              title: 'Fujifilm recipe',
              subtitle: 'Camera-ready. Fuji X Weekly compatible.',
            ),

            // Stock Header Tag
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceDark,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: AppColors.surfaceBorder.withOpacity(0.5)),
                ),
                child: Text(
                  bannerText,
                  style: AppTypography.filmMetadata.copyWith(
                    fontSize: 11.5,
                    color: AppColors.amberAccent,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // 12 Fujifilm Parameter Rows
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.surfaceBorder.withOpacity(0.5)),
                    ),
                    child: Column(
                      children: [
                        _SelectRow(
                          label: 'Film simulation',
                          value: _recipe.preset.name,
                          onTap: _cycleSimulation,
                        ),
                        _SelectRow(
                          label: 'Dynamic range',
                          value: _recipe.dynamicRange,
                          onTap: _cycleDynamicRange,
                        ),
                        _StepperRow(
                          label: 'Highlight tone',
                          valueText: _signed(_recipe.highlightTone),
                          onDecrement: () {
                            HapticsUtil.selectionTick();
                            final v =
                                (_recipe.highlightTone - 0.5).clamp(-2.0, 4.0);
                            setState(() => _recipe = _recipe.copyWith(
                                  highlightTone: v,
                                  contrast: (v + _recipe.shadowTone) * 0.08,
                                ));
                          },
                          onIncrement: () {
                            HapticsUtil.selectionTick();
                            final v =
                                (_recipe.highlightTone + 0.5).clamp(-2.0, 4.0);
                            setState(() => _recipe = _recipe.copyWith(
                                  highlightTone: v,
                                  contrast: (v + _recipe.shadowTone) * 0.08,
                                ));
                          },
                        ),
                        _StepperRow(
                          label: 'Shadow tone',
                          valueText: _signed(_recipe.shadowTone),
                          onDecrement: () {
                            HapticsUtil.selectionTick();
                            final v =
                                (_recipe.shadowTone - 0.5).clamp(-2.0, 4.0);
                            setState(() => _recipe = _recipe.copyWith(
                                  shadowTone: v,
                                  contrast:
                                      (_recipe.highlightTone + v) * 0.08,
                                ));
                          },
                          onIncrement: () {
                            HapticsUtil.selectionTick();
                            final v =
                                (_recipe.shadowTone + 0.5).clamp(-2.0, 4.0);
                            setState(() => _recipe = _recipe.copyWith(
                                  shadowTone: v,
                                  contrast:
                                      (_recipe.highlightTone + v) * 0.08,
                                ));
                          },
                        ),
                        _StepperRow(
                          label: 'Color',
                          valueText: _signed(_recipe.colorSaturation),
                          onDecrement: () {
                            HapticsUtil.selectionTick();
                            setState(() => _recipe = _recipe.copyWith(
                                  colorSaturation: (_recipe.colorSaturation - 1)
                                      .clamp(-4.0, 4.0),
                                ));
                          },
                          onIncrement: () {
                            HapticsUtil.selectionTick();
                            setState(() => _recipe = _recipe.copyWith(
                                  colorSaturation: (_recipe.colorSaturation + 1)
                                      .clamp(-4.0, 4.0),
                                ));
                          },
                        ),
                        _StepperRow(
                          label: 'Sharpness',
                          valueText: _signed(_recipe.sharpness),
                          onDecrement: () {
                            HapticsUtil.selectionTick();
                            setState(() => _recipe = _recipe.copyWith(
                                  sharpness:
                                      (_recipe.sharpness - 1).clamp(-4.0, 4.0),
                                ));
                          },
                          onIncrement: () {
                            HapticsUtil.selectionTick();
                            setState(() => _recipe = _recipe.copyWith(
                                  sharpness:
                                      (_recipe.sharpness + 1).clamp(-4.0, 4.0),
                                ));
                          },
                        ),
                        _StepperRow(
                          label: 'Noise reduction',
                          valueText: _signed(_recipe.noiseReduction),
                          onDecrement: () {
                            HapticsUtil.selectionTick();
                            setState(() => _recipe = _recipe.copyWith(
                                  noiseReduction: (_recipe.noiseReduction - 1)
                                      .clamp(-4.0, 4.0),
                                ));
                          },
                          onIncrement: () {
                            HapticsUtil.selectionTick();
                            setState(() => _recipe = _recipe.copyWith(
                                  noiseReduction: (_recipe.noiseReduction + 1)
                                      .clamp(-4.0, 4.0),
                                ));
                          },
                        ),
                        _StepperRow(
                          label: 'Clarity',
                          valueText: _signed(_recipe.clarity),
                          onDecrement: () {
                            HapticsUtil.selectionTick();
                            setState(() => _recipe = _recipe.copyWith(
                                  clarity:
                                      (_recipe.clarity - 1).clamp(-5.0, 5.0),
                                ));
                          },
                          onIncrement: () {
                            HapticsUtil.selectionTick();
                            setState(() => _recipe = _recipe.copyWith(
                                  clarity:
                                      (_recipe.clarity + 1).clamp(-5.0, 5.0),
                                ));
                          },
                        ),
                        _SelectRow(
                          label: 'Grain roughness / size',
                          value: grainLabel,
                          onTap: _cycleGrain,
                        ),
                        _SelectRow(
                          label: 'Color Chrome Effect',
                          value: _capitalize(_recipe.colorChromeEffect.name),
                          onTap: () {
                            HapticsUtil.selectionTick();
                            setState(() => _recipe = _recipe.copyWith(
                                  colorChromeEffect:
                                      _nextChrome(_recipe.colorChromeEffect),
                                ));
                          },
                        ),
                        _SelectRow(
                          label: 'Color Chrome FX Blue',
                          value: _capitalize(_recipe.colorChromeFxBlue.name),
                          onTap: () {
                            HapticsUtil.selectionTick();
                            setState(() => _recipe = _recipe.copyWith(
                                  colorChromeFxBlue:
                                      _nextChrome(_recipe.colorChromeFxBlue),
                                ));
                          },
                        ),
                        _SelectRow(
                          label: 'White balance shift',
                          value: wbLabel,
                          onTap: _openWhiteBalanceSheet,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  Text(
                    'Highlight & shadow: -2 to +4 \u00B7 Color: -4 to +4',
                    style: AppTypography.caption
                        .copyWith(fontSize: 12, color: AppColors.textTertiary),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Grain: Off / Weak / Strong \u00B7 Small / Large',
                    style: AppTypography.caption
                        .copyWith(fontSize: 12, color: AppColors.textTertiary),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: CheeseraCtaButton(
                label: 'Save recipe',
                onPressed: _saveAndClose,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _SelectRow({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AppTypography.body.copyWith(fontSize: 13.5),
              ),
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

class _StepperRow extends StatelessWidget {
  final String label;
  final String valueText;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  const _StepperRow({
    required this.label,
    required this.valueText,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.body.copyWith(fontSize: 13.5),
            ),
          ),
          Text(
            valueText,
            style: AppTypography.body.copyWith(
              fontSize: 13.5,
              color: AppColors.textSecondary,
              fontFamily: 'Courier',
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: onDecrement,
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                '\u2212',
                style: TextStyle(
                  fontSize: 15,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Text(
            '/',
            style: TextStyle(fontSize: 13, color: AppColors.textTertiary),
          ),
          GestureDetector(
            onTap: onIncrement,
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                '+',
                style: TextStyle(
                  fontSize: 15,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
