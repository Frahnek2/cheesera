import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_typography.dart';
import '../core/utils/haptics_util.dart';
import '../models/photo_item.dart';
import '../services/film_engine/film_engine.dart';
import 'grain_canvas.dart';

/// Analog negative card matching the Photos feed design:
/// edge-to-edge graded preview with dark footer strip showing stock name + format/index.
class FilmFrameCard extends StatelessWidget {
  final PhotoItem photo;
  final FilmEngine filmEngine;
  final int indexNumber;
  final VoidCallback onTap;
  final bool selectionMode;
  final bool isSelected;

  const FilmFrameCard({
    super.key,
    required this.photo,
    required this.filmEngine,
    required this.indexNumber,
    required this.onTap,
    this.selectionMode = false,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    final matrix = filmEngine.getPreviewColorMatrix(photo.recipe);
    final stockLabel =
        '${photo.recipe.preset.manufacturer} ${photo.recipe.preset.name}'
            .toUpperCase();
    final frameNumber = indexNumber.toString().padLeft(2, '0');

    return GestureDetector(
      onTap: () {
        HapticsUtil.lightSnap();
        onTap();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppColors.amberAccent
                : AppColors.surfaceBorder.withOpacity(0.55),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: photo.frameRatio == FrameRatio.ratioXPan
                      ? 2.2
                      : 1.18,
                  child: GrainCanvas(
                    amount: photo.recipe.grainAmount,
                    size: photo.recipe.grainSizeAmount,
                    child: ColorFiltered(
                      colorFilter: ColorFilter.matrix(matrix),
                      child: Image.memory(
                        photo.originalBytes,
                        fit: BoxFit.cover,
                        width: double.infinity,
                      ),
                    ),
                  ),
                ),
                if (selectionMode)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.amberAccent
                            : Colors.black.withOpacity(0.6),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? AppColors.amberAccent
                              : Colors.white70,
                          width: 1.5,
                        ),
                      ),
                      child: isSelected
                          ? const Icon(Icons.check_rounded,
                              size: 16, color: Colors.black)
                          : null,
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      stockLabel,
                      style: AppTypography.filmMetadata.copyWith(
                        color: AppColors.amberAccent,
                        fontSize: 11,
                        letterSpacing: 0.9,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${photo.frameRatio.filmFormat}  /  $frameNumber',
                    style: AppTypography.filmMetadata.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
