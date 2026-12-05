import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/haptics_util.dart';
import '../../../core/utils/sample_images_data.dart';
import '../../../models/disposable_roll.dart';
import '../../../models/film_preset.dart';
import '../../../models/film_recipe.dart';
import '../../../models/photo_item.dart';
import '../../../services/darkroom/darkroom_service.dart';
import '../../../services/film_engine/film_engine.dart';
import '../../../services/media/photo_service.dart';
import '../../../services/recipe_service/recipe_provider.dart';
import '../../../services/settings/app_settings_service.dart';
import '../../../widgets/cheesera_cta_button.dart';
import '../../../widgets/cheesera_page_header.dart';
import '../../../widgets/grain_canvas.dart';
import '../../editor/presentation/editor_screen.dart';

enum CameraFlashMode { off, on, auto }

/// Combined Camera tab implementing `Cheesera — Capture.jpg` (Standard)
/// and `Cheesera — Disposable.jpg` (Disposable 27-exposure roll).
class CameraTabScreen extends StatefulWidget {
  final FilmEngine filmEngine;
  final PhotoService photoService;
  final DarkroomService darkroomService;
  final RecipeProvider recipeProvider;
  final AppSettingsService? settingsService;
  final bool initialDisposableMode;
  final ValueChanged<PhotoItem> onCapturedToGallery;
  final VoidCallback onSwitchToPhotos;
  final VoidCallback onDevelopQueuedGoToLab;

  const CameraTabScreen({
    super.key,
    required this.filmEngine,
    required this.photoService,
    required this.darkroomService,
    required this.recipeProvider,
    this.settingsService,
    this.initialDisposableMode = false,
    required this.onCapturedToGallery,
    required this.onSwitchToPhotos,
    required this.onDevelopQueuedGoToLab,
  });

  @override
  State<CameraTabScreen> createState() => _CameraTabScreenState();
}

class _CameraTabScreenState extends State<CameraTabScreen>
    with SingleTickerProviderStateMixin {
  late bool _isDisposable;
  CameraFlashMode _flashMode = CameraFlashMode.auto;
  bool _frontCamera = false;
  FilmPreset _standardPreset = FilmPreset.portra400;

  // Disposable roll state
  late DisposableRoll _activeRoll;
  bool _isWound = false;
  bool _isFlashing = false;
  double _winderAngle = 0.0;
  Uint8List? _lastCapturedThumbnail;

  late final AnimationController _shutterController;

  @override
  void initState() {
    super.initState();
    _isDisposable = widget.initialDisposableMode;
    _activeRoll = DisposableRoll(
      id: 'roll_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Cheesera 27 Flash',
      preset: FilmPreset.gold200,
      maxExposures: 27,
      createdAt: DateTime.now(),
    );
    _shutterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
  }

  @override
  void dispose() {
    _shutterController.dispose();
    super.dispose();
  }

  Uint8List _getSimulatedSample(int index) {
    final mod = index % 3;
    if (mod == 0) return SampleImagesData.getGoldenCoast();
    if (mod == 1) return SampleImagesData.getMidnightNeon();
    return SampleImagesData.getStudioPortrait();
  }

  Future<void> _captureStandard() async {
    HapticsUtil.shutterClick();
    _shutterController
        .forward()
        .then((_) => _shutterController.reverse());

    if (_flashMode != CameraFlashMode.off) {
      setState(() => _isFlashing = true);
      Future.delayed(const Duration(milliseconds: 70), () {
        if (mounted) setState(() => _isFlashing = false);
      });
    }

    PhotoItem? photo = await widget.photoService.captureFromCamera();
    final capturedPhoto = (photo ??
            PhotoItem(
              id: 'capture_${DateTime.now().millisecondsSinceEpoch}',
              title: 'Shutter Capture',
              originalBytes: _getSimulatedSample(DateTime.now().second),
              recipe: FilmRecipe.fromPreset(_standardPreset),
              createdAt: DateTime.now(),
              frameRatio: FrameRatio.ratio3_2,
            ))
        .copyWith(recipe: FilmRecipe.fromPreset(_standardPreset));

    widget.onCapturedToGallery(capturedPhoto);

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EditorScreen(
          photo: capturedPhoto,
          filmEngine: widget.filmEngine,
          recipeProvider: widget.recipeProvider,
          settingsService: widget.settingsService,
        ),
      ),
    );
  }

  void _windFilm() {
    HapticsUtil.selectionTick();
    setState(() {
      _winderAngle += math.pi / 2;
      _isWound = true;
    });
    HapticsUtil.lightSnap();
  }

  Future<void> _captureDisposable() async {
    if (!_isWound) {
      HapticsUtil.selectionTick();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tap Advance film to arm the shutter first.'),
          backgroundColor: AppColors.surfaceElevated,
          duration: Duration(milliseconds: 1200),
        ),
      );
      return;
    }

    if (_activeRoll.isFull) {
      HapticsUtil.heavyAffirmation();
      return;
    }

    HapticsUtil.shutterClick();
    _shutterController
        .forward()
        .then((_) => _shutterController.reverse());

    if (_flashMode != CameraFlashMode.off) {
      setState(() => _isFlashing = true);
      Future.delayed(const Duration(milliseconds: 70), () {
        if (mounted) setState(() => _isFlashing = false);
      });
    }

    final captured = await widget.photoService.captureFromCamera();
    final shotBytes = captured?.originalBytes ??
        _getSimulatedSample(_activeRoll.exposures.length);

    final newPhoto = PhotoItem(
      id: 'shot_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Frame #${_activeRoll.exposures.length + 1}',
      originalBytes: shotBytes,
      recipe: FilmRecipe.fromPreset(_activeRoll.preset),
      createdAt: DateTime.now(),
      frameRatio: FrameRatio.ratio3_2,
    );

    setState(() {
      _lastCapturedThumbnail = shotBytes;
      _isWound = false;
      _activeRoll = _activeRoll.copyWith(
        exposures: [..._activeRoll.exposures, newPhoto],
      );
    });
  }

  Future<void> _developDisposableRoll() async {
    if (_activeRoll.exposures.isEmpty) {
      // Allow taking quick test shot or warn
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Wind & shoot at least 1 frame before developing.'),
          backgroundColor: AppColors.surfaceElevated,
        ),
      );
      return;
    }

    HapticsUtil.heavyAffirmation();
    await widget.darkroomService.queuePhotosForDevelopment(
      photos: _activeRoll.exposures,
      recipe: FilmRecipe.fromPreset(_activeRoll.preset),
      durationSeconds: 900,
      title: _activeRoll.title,
    );

    // Reset fresh roll
    setState(() {
      _activeRoll = DisposableRoll(
        id: 'roll_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Cheesera 27 Flash',
        preset: _activeRoll.preset,
        maxExposures: 27,
        createdAt: DateTime.now(),
      );
      _lastCapturedThumbnail = null;
      _isWound = false;
    });

    widget.onDevelopQueuedGoToLab();
  }

  void _pickStandardPreset() {
    HapticsUtil.selectionTick();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: FilmPreset.allPresets.map((p) {
            return ListTile(
              leading: Container(
                width: 10,
                height: 10,
                decoration:
                    BoxDecoration(color: p.badgeColor, shape: BoxShape.circle),
              ),
              title: Text(p.name, style: AppTypography.body),
              trailing: _standardPreset.id == p.id
                  ? const Icon(Icons.check_rounded,
                      color: AppColors.amberAccent)
                  : null,
              onTap: () {
                HapticsUtil.lightSnap();
                setState(() => _standardPreset = p);
                Navigator.of(ctx).pop();
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _cycleFlash() {
    HapticsUtil.selectionTick();
    setState(() {
      _flashMode = CameraFlashMode
          .values[(_flashMode.index + 1) % CameraFlashMode.values.length];
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CheeseraPageHeader(
            title: _isDisposable ? 'Disposable' : 'Camera',
            subtitle: _isDisposable
                ? '27 frames. Make them count.'
                : 'Real-time film. Right in your viewfinder.',
            onBack: widget.onSwitchToPhotos,
          ),

          // Standard / Disposable Segmented Toggle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: _ModeTab(
                    label: 'Standard',
                    isSelected: !_isDisposable,
                    onTap: () => setState(() => _isDisposable = false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ModeTab(
                    label: 'Disposable',
                    isSelected: _isDisposable,
                    onTap: () => setState(() => _isDisposable = true),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          Expanded(
            child: _isDisposable
                ? _buildDisposableBody()
                : _buildStandardBody(),
          ),
        ],
      ),
    );
  }

  Widget _buildStandardBody() {
    final matrix = widget.filmEngine
        .getPreviewColorMatrix(FilmRecipe.fromPreset(_standardPreset));
    final flashText =
        '${_flashMode.name[0].toUpperCase()}${_flashMode.name.substring(1)}';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 106),
      children: [
        // Live Viewfinder with Rule of Thirds Grid
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 1.08,
            child: Stack(
              fit: StackFit.expand,
              children: [
                GrainCanvas(
                  amount: _standardPreset.defaultGrain,
                  child: ColorFiltered(
                    colorFilter: ColorFilter.matrix(matrix),
                    child: Image.memory(
                      _frontCamera
                          ? SampleImagesData.getStudioPortrait()
                          : SampleImagesData.getGoldenCoast(),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                IgnorePointer(
                  child: CustomPaint(painter: _RuleOfThirdsPainter()),
                ),
                if (_isFlashing)
                  Container(color: Colors.white.withOpacity(0.85)),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // 3 Pill Controls: Flash · Auto | Portra 400 | Flip camera
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: _cycleFlash,
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDark,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppColors.surfaceBorder.withOpacity(0.5)),
                  ),
                  child: Center(
                    child: Text(
                      'Flash \u00B7 $flashText',
                      style: AppTypography.body.copyWith(fontSize: 12.5),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: _pickStandardPreset,
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.amberAccent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      _standardPreset.name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticsUtil.selectionTick();
                  setState(() => _frontCamera = !_frontCamera);
                },
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDark,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppColors.surfaceBorder.withOpacity(0.5)),
                  ),
                  child: Center(
                    child: Text(
                      'Flip camera',
                      style: AppTypography.body.copyWith(fontSize: 12.5),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 22),

        // Circular White + Amber Shutter Release
        Center(
          child: GestureDetector(
            onTap: _captureStandard,
            child: AnimatedBuilder(
              animation: _shutterController,
              builder: (ctx, child) => Transform.scale(
                scale: 1.0 - (_shutterController.value * 0.1),
                child: child,
              ),
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.textPrimary,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.amberAccent, width: 4),
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 18),

        Text(
          'Tap to capture and open in the editor.',
          style: AppTypography.caption.copyWith(
            fontSize: 12.5,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildDisposableBody() {
    final remaining = _activeRoll.remainingExposures;
    final exposed = _activeRoll.exposures.length;
    final preset = _activeRoll.preset;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 106),
      children: [
        // Recessed Camera Body Container
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceDark,
            borderRadius: BorderRadius.circular(18),
            border:
                Border.all(color: AppColors.surfaceBorder.withOpacity(0.55)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // EXP [ 21 ]   6 / 27 EXPOSED
              Row(
                children: [
                  Text(
                    'EXP   [  ${remaining.toString().padLeft(2, '0')}  ]',
                    style: AppTypography.knobValue.copyWith(
                      fontSize: 16,
                      color: AppColors.amberAccent,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '$exposed / ${_activeRoll.maxExposures} EXPOSED',
                    style: AppTypography.filmMetadata.copyWith(
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Viewfinder with Corner Brackets + Crosshair
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: 1.55,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      GrainCanvas(
                        amount: preset.defaultGrain,
                        child: ColorFiltered(
                          colorFilter: ColorFilter.matrix(preset.colorMatrix),
                          child: Image.memory(
                            _lastCapturedThumbnail ??
                                SampleImagesData.getGoldenCoast(),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      IgnorePointer(
                        child: CustomPaint(
                            painter: _DisposableViewfinderPainter()),
                      ),
                      if (_isFlashing)
                        Container(color: Colors.white.withOpacity(0.85)),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // FLASH Off | On | Auto
              Row(
                children: [
                  Text(
                    'FLASH',
                    style: AppTypography.filmMetadata.copyWith(
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  ...CameraFlashMode.values.map((m) {
                    final active = _flashMode == m;
                    final label =
                        '${m.name[0].toUpperCase()}${m.name.substring(1)}';
                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          HapticsUtil.selectionTick();
                          setState(() => _flashMode = m);
                        },
                        child: Container(
                          height: 32,
                          margin: EdgeInsets.only(
                            right: m == CameraFlashMode.auto ? 0 : 6,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.amberAccent
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: active
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: active
                                    ? Colors.black
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),

              const SizedBox(height: 16),

              // Shutter Button + Advance film ↻
              Row(
                children: [
                  GestureDetector(
                    onTap: _captureDisposable,
                    child: AnimatedBuilder(
                      animation: _shutterController,
                      builder: (ctx, child) => Transform.scale(
                        scale: 1.0 - (_shutterController.value * 0.1),
                        child: child,
                      ),
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: _isWound
                              ? AppColors.amberAccent
                              : AppColors.amberAccent.withOpacity(0.75),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.textPrimary,
                            width: 4,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: GestureDetector(
                      onTap: _windFilm,
                      behavior: HitTestBehavior.opaque,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _isWound ? 'Film wound' : 'Advance film',
                                style: AppTypography.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: _isWound
                                      ? AppColors.slideTeal
                                      : AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Transform.rotate(
                                angle: _winderAngle,
                                child: Icon(
                                  Icons.refresh_rounded,
                                  size: 16,
                                  color: _isWound
                                      ? AppColors.slideTeal
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _isWound
                                ? 'Shutter armed for next exposure.'
                                : 'Wind before the next exposure.',
                            style: AppTypography.caption.copyWith(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        Text(
          _isWound
              ? 'FLASH READY  \u00B7  SHUTTER ARMED'
              : 'FLASH READY  \u00B7  WIND TO ARM SHUTTER',
          style: AppTypography.filmMetadata.copyWith(
            fontSize: 10.5,
            color: AppColors.slideTeal,
            letterSpacing: 1.0,
          ),
        ),

        const SizedBox(height: 14),

        CheeseraCtaButton(
          label: exposed > 0
              ? 'Develop roll \u00B7 $exposed photo${exposed == 1 ? '' : 's'}'
              : 'Develop roll',
          onPressed: _developDisposableRoll,
        ),
      ],
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeTab({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticsUtil.selectionTick();
        onTap();
      },
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.amberAccent : AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? AppColors.amberAccent
                : AppColors.surfaceBorder.withOpacity(0.5),
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.black : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _RuleOfThirdsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withOpacity(0.32)
      ..strokeWidth = 0.7;

    canvas.drawLine(
        Offset(size.width / 3, 0), Offset(size.width / 3, size.height), p);
    canvas.drawLine(Offset(size.width * 2 / 3, 0),
        Offset(size.width * 2 / 3, size.height), p);
    canvas.drawLine(
        Offset(0, size.height / 3), Offset(size.width, size.height / 3), p);
    canvas.drawLine(Offset(0, size.height * 2 / 3),
        Offset(size.width, size.height * 2 / 3), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DisposableViewfinderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withOpacity(0.7)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    const pad = 16.0;
    const len = 24.0;

    // Top-left
    canvas.drawLine(const Offset(pad, pad), const Offset(pad + len, pad), p);
    canvas.drawLine(const Offset(pad, pad), const Offset(pad, pad + len), p);

    // Top-right
    canvas.drawLine(
        Offset(size.width - pad, pad), Offset(size.width - pad - len, pad), p);
    canvas.drawLine(
        Offset(size.width - pad, pad), Offset(size.width - pad, pad + len), p);

    // Bottom-left
    canvas.drawLine(Offset(pad, size.height - pad),
        Offset(pad + len, size.height - pad), p);
    canvas.drawLine(Offset(pad, size.height - pad),
        Offset(pad, size.height - pad - len), p);

    // Bottom-right
    canvas.drawLine(Offset(size.width - pad, size.height - pad),
        Offset(size.width - pad - len, size.height - pad), p);
    canvas.drawLine(Offset(size.width - pad, size.height - pad),
        Offset(size.width - pad, size.height - pad - len), p);

    // Center + crosshair
    final cx = size.width / 2;
    final cy = size.height / 2;
    canvas.drawLine(Offset(cx - 10, cy), Offset(cx + 10, cy), p);
    canvas.drawLine(Offset(cx, cy - 10), Offset(cx, cy + 10), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
