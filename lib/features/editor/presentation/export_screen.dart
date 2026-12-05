import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/haptics_util.dart';
import '../../../models/film_recipe.dart';
import '../../../models/photo_item.dart';
import '../../../services/film_engine/film_engine.dart';
import '../../../services/settings/app_settings_service.dart';
import '../../../services/storage/export_service.dart';
import '../../../widgets/cheesera_cta_button.dart';
import '../../../widgets/cheesera_page_header.dart';
import '../../../widgets/grain_canvas.dart';

/// Full-screen Export screen matching `Cheesera — Export.jpg`.
class ExportScreen extends StatefulWidget {
  final PhotoItem photo;
  final FilmRecipe recipe;
  final FrameRatio frameRatio;
  final FilmEngine filmEngine;
  final AppSettingsService? settingsService;

  const ExportScreen({
    super.key,
    required this.photo,
    required this.recipe,
    required this.frameRatio,
    required this.filmEngine,
    this.settingsService,
  });

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  bool _isRendering = false;
  String? _statusMessage;
  Uint8List? _renderedCache;

  Future<Uint8List> _renderIfNeeded() async {
    if (_renderedCache != null) return _renderedCache!;
    final bytes = await widget.filmEngine.renderFullResolution(
      sourceBytes: widget.photo.originalBytes,
      recipe: widget.recipe,
      frameRatio: widget.frameRatio,
    );
    _renderedCache = bytes;
    return bytes;
  }

  Future<void> _saveToCameraRoll() async {
    HapticsUtil.shutterClick();
    setState(() {
      _isRendering = true;
      _statusMessage = null;
    });

    try {
      final bytes = await _renderIfNeeded();
      final result = await ExportService.exportToCameraRoll(bytes);
      HapticsUtil.heavyAffirmation();
      if (mounted) {
        setState(() {
          _isRendering = false;
          _statusMessage = result.message;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: AppColors.surfaceElevated,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isRendering = false;
          _statusMessage = 'Export failed: $e';
        });
      }
    }
  }

  Future<void> _sharePhoto() async {
    HapticsUtil.selectionTick();
    setState(() => _isRendering = true);
    try {
      final bytes = await _renderIfNeeded();
      if (mounted) setState(() => _isRendering = false);
      await ExportService.sharePhoto(bytes);
    } catch (_) {
      if (mounted) setState(() => _isRendering = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final matrix = widget.filmEngine.getPreviewColorMatrix(widget.recipe);
    final album = widget.settingsService?.exportAlbum ?? 'Cheesera';
    final simName =
        '${widget.recipe.preset.manufacturer} ${widget.recipe.preset.name}';
    final framingLabel =
        '${widget.frameRatio.label} \u00B7 ${widget.frameRatio.filmFormat.toLowerCase()}';

    return Scaffold(
      backgroundColor: AppColors.darkroomBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CheeseraPageHeader(
              title: 'Export photo',
              subtitle: 'From your darkroom to your camera roll.',
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                children: [
                  // Preview Frame
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      height: 196,
                      width: double.infinity,
                      child: GrainCanvas(
                        amount: widget.recipe.grainAmount,
                        size: widget.recipe.grainSizeAmount,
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

                  // 4-row Metadata Card
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.surfaceBorder.withOpacity(0.5)),
                    ),
                    child: Column(
                      children: [
                        _MetaRow(label: 'Film simulation', value: simName),
                        const SizedBox(height: 16),
                        const _MetaRow(
                            label: 'Image size', value: 'Full resolution'),
                        const SizedBox(height: 16),
                        _MetaRow(
                          label: 'Framing',
                          value: widget.frameRatio == FrameRatio.ratio3_2
                              ? '3:2 \u00B7 35mm'
                              : framingLabel,
                        ),
                        const SizedBox(height: 16),
                        _MetaRow(
                            label: 'Destination', value: 'Photos / $album'),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  Text(
                    'The full film treatment',
                    style: AppTypography.filmHeadline.copyWith(fontSize: 16.5),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Color grading, silver-halide grain and optical vignette are rendered into your final image.',
                    style: AppTypography.caption.copyWith(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),

                  if (_statusMessage != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.slideTeal.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: AppColors.slideTeal.withOpacity(0.5)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_outline_rounded,
                              size: 18, color: AppColors.slideTeal),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _statusMessage!,
                              style: AppTypography.caption
                                  .copyWith(color: AppColors.slideTeal),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  CheeseraCtaButton(
                    label: 'Share photo',
                    isPrimary: false,
                    onPressed: _isRendering ? null : _sharePhoto,
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: CheeseraCtaButton(
                label: _isRendering
                    ? 'Rendering full resolution...'
                    : 'Save to camera roll',
                isLoading: _isRendering,
                onPressed: _saveToCameraRoll,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetaRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: AppTypography.body.copyWith(
            color: AppColors.textSecondary,
            fontSize: 13.5,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: AppTypography.body.copyWith(
            color: AppColors.textPrimary,
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
