import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/haptics_util.dart';
import '../../../core/utils/sample_images_data.dart';
import '../../../models/film_preset.dart';
import '../../../models/film_recipe.dart';
import '../../../services/film_engine/film_engine.dart';
import '../../../services/film_engine/lut_manager.dart';
import '../../../widgets/cheesera_cta_button.dart';
import '../../../widgets/cheesera_page_header.dart';
import '../../../widgets/grain_canvas.dart';

/// Custom 3D .cube LUT Library screen matching `Cheesera — LUTs.jpg`.
class LutLibraryScreen extends StatefulWidget {
  final FilmEngine filmEngine;

  const LutLibraryScreen({
    super.key,
    required this.filmEngine,
  });

  @override
  State<LutLibraryScreen> createState() => _LutLibraryScreenState();
}

class _LutLibraryScreenState extends State<LutLibraryScreen> {
  @override
  void initState() {
    super.initState();
    final luts = widget.filmEngine.lutManager.availableLuts;
    if (widget.filmEngine.lutManager.activeLutId == null && luts.isNotEmpty) {
      widget.filmEngine.lutManager.activeLutId = luts.first.id;
    }
  }

  Future<void> _importCubeLut() async {
    HapticsUtil.selectionTick();
    final meta = await widget.filmEngine.lutManager.pickAndImportCustomLut();
    if (meta != null && mounted) {
      HapticsUtil.heavyAffirmation();
      setState(() {
        widget.filmEngine.lutManager.activeLutId = meta.id;
      });
    }
  }

  void _applyLut(LutMetadata meta) {
    HapticsUtil.lightSnap();
    setState(() {
      widget.filmEngine.lutManager.activeLutId = meta.id;
    });
  }

  void _disableLut() {
    HapticsUtil.selectionTick();
    setState(() {
      widget.filmEngine.lutManager.activeLutId = null;
    });
  }

  void _removeLut(LutMetadata meta) {
    HapticsUtil.lightSnap();
    setState(() {
      widget.filmEngine.lutManager.removeLut(meta.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final luts = widget.filmEngine.lutManager.availableLuts;
    final activeId = widget.filmEngine.lutManager.activeLutId;

    LutMetadata? activeMeta;
    final List<LutMetadata> inactiveList = [];
    for (final lut in luts) {
      if (lut.id == activeId && activeMeta == null) {
        activeMeta = lut;
      } else {
        inactiveList.add(lut);
      }
    }

    final previewPreset = activeMeta == null
        ? FilmPreset.portra400
        : (activeMeta.id.contains('chrome')
            ? FilmPreset.classicChrome
            : (activeMeta.id.contains('eterna')
                ? FilmPreset.cinestill800T
                : FilmPreset.gold200));

    final previewMatrix = widget.filmEngine
        .getPreviewColorMatrix(FilmRecipe.fromPreset(previewPreset));

    return Scaffold(
      backgroundColor: AppColors.darkroomBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CheeseraPageHeader(
              title: 'LUT library',
              subtitle: 'Bring your own color science.',
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                children: [
                  // Preview Frame
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      height: 160,
                      width: double.infinity,
                      child: GrainCanvas(
                        amount: 0.22,
                        child: ColorFiltered(
                          colorFilter: ColorFilter.matrix(previewMatrix),
                          child: Image.memory(
                            SampleImagesData.getGoldenCoast(),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Active LUT Card
                  if (activeMeta != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceDark,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: AppColors.surfaceBorder.withOpacity(0.55)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ACTIVE LUT',
                            style: AppTypography.filmMetadata.copyWith(
                              fontSize: 10,
                              color: AppColors.amberAccent,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            activeMeta.title,
                            style: AppTypography.filmHeadline
                                .copyWith(fontSize: 17),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Text(
                                '${activeMeta.size} \u00D7 ${activeMeta.size} \u00D7 ${activeMeta.size} \u00B7 Validated',
                                style: AppTypography.caption.copyWith(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: _disableLut,
                                child: Text(
                                  'Disable',
                                  style: AppTypography.body.copyWith(
                                    color: AppColors.amberAccent,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                  // Available / Ready LUTs
                  ...inactiveList.map((lut) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceDark,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: AppColors.surfaceBorder.withOpacity(0.5)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lut.title,
                                  style: AppTypography.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${lut.size} \u00D7 ${lut.size} \u00D7 ${lut.size} \u00B7 Ready',
                                  style: AppTypography.caption.copyWith(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              GestureDetector(
                                onTap: () => _applyLut(lut),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Apply',
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.textSecondary,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    const Icon(Icons.chevron_right_rounded,
                                        size: 16,
                                        color: AppColors.textTertiary),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              GestureDetector(
                                onTap: () => _removeLut(lut),
                                child: Text(
                                  'Remove',
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),

                  const SizedBox(height: 12),

                  Text(
                    'Your favorite color science, offline.',
                    style: AppTypography.filmHeadline.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Standard Adobe .cube LUTs: 17\u00B3, 33\u00B3 and 65\u00B3. Imports are validated and cached for fast previews and full-resolution export.',
                    style: AppTypography.caption.copyWith(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: CheeseraCtaButton(
                label: 'Import .cube LUT',
                onPressed: _importCubeLut,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
