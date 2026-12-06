import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/haptics_util.dart';
import '../../../models/film_preset.dart';
import '../../../models/film_recipe.dart';
import '../../../models/photo_item.dart';
import '../../../services/darkroom/darkroom_models.dart';
import '../../../services/darkroom/darkroom_service.dart';
import '../../../services/darkroom/shake_detector.dart';
import '../../../services/film_engine/film_engine.dart';
import '../../../services/media/photo_service.dart';
import '../../../services/recipe_service/recipe_provider.dart';
import '../../../services/settings/app_settings_service.dart';
import '../../../widgets/cheesera_cta_button.dart';
import '../../../widgets/cheesera_page_header.dart';
import '../../../widgets/grain_canvas.dart';
import '../../editor/presentation/editor_screen.dart';

/// Darkroom / Lab Screen implementing both:
/// - `Cheesera — Darkroom.jpg` (15-minute chemical jar, agitation counter, Shake & Skip toggle)
/// - `Cheesera — Developed.jpg` (Fresh from the lab / Worth the wait contact sheet grid)
class DarkroomScreen extends StatefulWidget {
  final FilmEngine filmEngine;
  final DarkroomService darkroomService;
  final PhotoService? photoService;
  final RecipeProvider? recipeProvider;
  final AppSettingsService? settingsService;
  final List<PhotoItem>? initialPhotosToQueue;
  final FilmRecipe? initialRecipe;
  final Function(List<PhotoItem>) onRevealed;
  final VoidCallback? onSwitchToPhotos;
  final VoidCallback? onOpenDisposableCamera;
  final bool embeddedInShell;

  const DarkroomScreen({
    super.key,
    required this.filmEngine,
    required this.darkroomService,
    this.photoService,
    this.recipeProvider,
    this.settingsService,
    this.initialPhotosToQueue,
    this.initialRecipe,
    required this.onRevealed,
    this.onSwitchToPhotos,
    this.onOpenDisposableCamera,
    this.embeddedInShell = false,
  });

  @override
  State<DarkroomScreen> createState() => _DarkroomScreenState();
}

class _DarkroomScreenState extends State<DarkroomScreen>
    with SingleTickerProviderStateMixin {
  late ShakeDetector _shakeDetector;
  String? _activeBatchId;
  late AnimationController _bubbleAnimController;

  @override
  void initState() {
    super.initState();
    _bubbleAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    widget.darkroomService.addListener(_onServiceUpdate);
    widget.settingsService?.addListener(_onSettingsChange);

    if (widget.initialPhotosToQueue != null &&
        widget.initialPhotosToQueue!.isNotEmpty) {
      widget.darkroomService
          .queuePhotosForDevelopment(
            photos: widget.initialPhotosToQueue!,
            recipe: widget.initialRecipe ??
                FilmRecipe.fromPreset(
                    widget.initialPhotosToQueue!.first.recipe.preset),
            durationSeconds: 900,
          )
          .then((batch) {
        if (mounted) setState(() => _activeBatchId = batch.id);
      });
    } else if (widget.darkroomService.batches.isNotEmpty) {
      _activeBatchId = widget.darkroomService.batches.first.id;
    }

    _shakeDetector = ShakeDetector(onShake: _handleShakeAgitation);
    if (widget.settingsService?.shakeToAgitateEnabled ?? true) {
      _shakeDetector.start();
    }
  }

  @override
  void dispose() {
    _shakeDetector.stop();
    widget.darkroomService.removeListener(_onServiceUpdate);
    widget.settingsService?.removeListener(_onSettingsChange);
    _bubbleAnimController.dispose();
    super.dispose();
  }

  void _onSettingsChange() {
    final enabled = widget.settingsService?.shakeToAgitateEnabled ?? true;
    if (enabled) {
      _shakeDetector.start();
    } else {
      _shakeDetector.stop();
    }
  }

  void _onServiceUpdate() {
    if (mounted) setState(() {});
  }

  void _handleShakeAgitation() {
    final targetId = _activeBatchId ??
        (widget.darkroomService.batches.isNotEmpty
            ? widget.darkroomService.batches.first.id
            : null);
    if (targetId == null) return;
    HapticsUtil.lightSnap();
    _bubbleAnimController.forward(from: 0.0);
    widget.darkroomService.shakeAgitate(targetId);
  }

  Future<void> _queueSampleRoll() async {
    HapticsUtil.lightSnap();
    final samples = widget.photoService?.getInitialSamplePhotos() ?? [];
    if (samples.isEmpty) {
      widget.onOpenDisposableCamera?.call();
      return;
    }
    final expanded = [...samples, ...samples]; // 6 negatives
    final batch = await widget.darkroomService.queuePhotosForDevelopment(
      photos: expanded,
      recipe: FilmRecipe.fromPreset(FilmPreset.portra400),
      durationSeconds: 900,
      title: 'Portra 400 Roll 02',
    );
    if (mounted) {
      setState(() => _activeBatchId = batch.id);
    }
  }

  Future<void> _handleReveal(String batchId) async {
    HapticsUtil.heavyAffirmation();
    final developed = await widget.darkroomService.revealBatch(batchId);
    widget.onRevealed(developed);
  }

  void _openFrameInEditor(PhotoItem photo, FilmRecipe batchRecipe) {
    HapticsUtil.selectionTick();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EditorScreen(
          photo: photo.copyWith(recipe: batchRecipe),
          filmEngine: widget.filmEngine,
          recipeProvider: widget.recipeProvider,
          settingsService: widget.settingsService,
        ),
      ),
    );
  }

  String _formatSpacedTime(DevelopingBatch batch) {
    final rem = batch.remainingSeconds;
    final mins = (rem ~/ 60).toString().padLeft(2, '0');
    final secs = (rem % 60).toString().padLeft(2, '0');
    return '$mins : $secs';
  }

  @override
  Widget build(BuildContext context) {
    final batches = widget.darkroomService.batches;
    final DevelopingBatch? activeBatch = batches.isNotEmpty
        ? (_activeBatchId != null
            ? batches.firstWhere((b) => b.id == _activeBatchId,
                orElse: () => batches.first)
            : batches.first)
        : null;

    final bottomPad = widget.embeddedInShell ? 104.0 : 18.0;

    final content = SafeArea(
      bottom: !widget.embeddedInShell,
      child: activeBatch == null
          ? _buildEmptyLab(bottomPad)
          : (activeBatch.isCompleted
              ? _buildDevelopedView(activeBatch, bottomPad)
              : _buildDevelopingView(activeBatch, bottomPad)),
    );

    if (widget.embeddedInShell) {
      return content;
    }

    return Scaffold(
      backgroundColor: AppColors.darkroomBackground,
      body: content,
    );
  }

  Widget _buildDevelopingView(DevelopingBatch batch, double bottomPad) {
    final rollNumber =
        widget.darkroomService.batches.length.toString().padLeft(2, '0');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheeseraPageHeader(
          title: 'Darkroom',
          subtitle: 'Good things take a little time.',
          onBack: widget.embeddedInShell ? widget.onSwitchToPhotos : null,
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(20, 4, 20, bottomPad),
            children: [
              // Main Chemical Tank Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surfaceDark,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: AppColors.surfaceBorder.withOpacity(0.55)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(
                          'ROLL $rollNumber',
                          style: AppTypography.filmMetadata.copyWith(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${batch.photos.length} NEGATIVES',
                          style: AppTypography.filmMetadata.copyWith(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // Animated Developer Jar Illustration
                    AnimatedBuilder(
                      animation: _bubbleAnimController,
                      builder: (context, _) {
                        return SizedBox(
                          width: 110,
                          height: 116,
                          child: CustomPaint(
                            painter: _DeveloperJarPainter(
                              agitatePhase: _bubbleAnimController.value,
                              progress: batch.progress,
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 16),

                    // Countdown Readout
                    Text(
                      _formatSpacedTime(batch),
                      style: AppTypography.knobValue.copyWith(
                        fontSize: 38,
                        fontWeight: FontWeight.w700,
                        color: AppColors.amberAccent,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'REMAINING OF 15:00',
                      style: AppTypography.filmMetadata.copyWith(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                        letterSpacing: 1.2,
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Progress Bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: batch.progress.clamp(0.03, 1.0),
                        minHeight: 4,
                        backgroundColor: AppColors.surfaceElevated,
                        valueColor: const AlwaysStoppedAnimation(
                            AppColors.amberAccent),
                      ),
                    ),

                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Text(
                          'Agitations',
                          style: AppTypography.body.copyWith(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          batch.agitationCount.toString().padLeft(2, '0'),
                          style: AppTypography.knobValue.copyWith(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Queue Another Roll Button
              GestureDetector(
                onTap: _queueSampleRoll,
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDark,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: AppColors.surfaceBorder.withOpacity(0.55)),
                  ),
                  child: Center(
                    child: Text(
                      'Queue another roll   +',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.amberAccent,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 22),

              Text(
                'Give it a gentle shake.',
                style: AppTypography.filmHeadline.copyWith(fontSize: 17),
              ),
              const SizedBox(height: 6),
              Text(
                'Shake your phone to agitate the chemistry, or use the button below.',
                style: AppTypography.caption.copyWith(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 16),

              CheeseraCtaButton(
                label: 'Agitate tank',
                onPressed: _handleShakeAgitation,
              ),

              const SizedBox(height: 12),

              Text(
                'Your timer keeps going, even if you close the app.',
                style: AppTypography.caption.copyWith(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),

              const SizedBox(height: 14),

              // Development / Testing Skip Toggle
              Row(
                children: [
                  Text(
                    'Development mode',
                    style: AppTypography.body.copyWith(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () {
                      HapticsUtil.heavyAffirmation();
                      widget.darkroomService.instantCompleteDev(batch.id);
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'DEV: SKIP 15M',
                          style: AppTypography.filmMetadata.copyWith(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDevelopedView(DevelopingBatch batch, double bottomPad) {
    final matrix = widget.filmEngine.getPreviewColorMatrix(batch.recipe);
    final stockCode = batch.recipe.preset.name.toUpperCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheeseraPageHeader(
          title: 'Fresh from the lab',
          subtitle: 'Your roll is ready to see the light.',
          onBack: widget.embeddedInShell ? widget.onSwitchToPhotos : null,
        ),

        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 12),
            children: [
              Text(
                'ROLL 02  /  ${batch.photos.length} DEVELOPED NEGATIVES',
                style: AppTypography.filmMetadata.copyWith(
                  fontSize: 10.5,
                  color: AppColors.slideTeal,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Worth the wait.',
                style: AppTypography.pageTitle.copyWith(fontSize: 24),
              ),
              const SizedBox(height: 16),

              // 2-Column Contact Sheet Grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 14,
                  childAspectRatio: 1.15,
                ),
                itemCount: batch.photos.length,
                itemBuilder: (context, index) {
                  final p = batch.photos[index];
                  final frameNum = (index + 1).toString().padLeft(2, '0');
                  return GestureDetector(
                    onTap: () => _openFrameInEditor(p, batch.recipe),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: GrainCanvas(
                              amount: batch.recipe.grainAmount,
                              size: batch.recipe.grainSizeAmount,
                              child: ColorFiltered(
                                colorFilter: ColorFilter.matrix(matrix),
                                child: Image.memory(
                                  p.originalBytes,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$frameNum  /  $stockCode',
                          style: AppTypography.filmMetadata.copyWith(
                            fontSize: 9.5,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 12),
              Text(
                'Open any frame to compare, adjust or export.',
                style: AppTypography.caption.copyWith(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),

        Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, bottomPad),
          child: CheeseraCtaButton(
            label:
                'Add ${batch.photos.length} photo${batch.photos.length == 1 ? '' : 's'} to library',
            onPressed: () => _handleReveal(batch.id),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyLab(double bottomPad) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheeseraPageHeader(
          title: 'Darkroom',
          subtitle: 'Good things take a little time.',
          onBack: widget.embeddedInShell ? widget.onSwitchToPhotos : null,
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, bottomPad),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDark,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                        color: AppColors.surfaceBorder.withOpacity(0.55)),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(
                        width: 86,
                        height: 92,
                        child: CustomPaint(
                          painter: _DeveloperJarPainter(
                            agitatePhase: 0.0,
                            progress: 0.0,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Your tank is empty',
                        style:
                            AppTypography.filmHeadline.copyWith(fontSize: 18),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Shoot a roll in Disposable mode, or queue sample negatives into a 15-minute chemical bath.',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      CheeseraCtaButton(
                        label: 'Queue a sample roll (15 min)',
                        onPressed: _queueSampleRoll,
                      ),
                      if (widget.onOpenDisposableCamera != null) ...[
                        const SizedBox(height: 10),
                        CheeseraCtaButton(
                          label: 'Shoot a disposable roll',
                          isPrimary: false,
                          onPressed: widget.onOpenDisposableCamera,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DeveloperJarPainter extends CustomPainter {
  final double agitatePhase;
  final double progress;

  const _DeveloperJarPainter({
    required this.agitatePhase,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Lid
    final lidPaint = Paint()
      ..color = const Color(0xFF343844)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, h * 0.02, w * 0.72, h * 0.09),
        const Radius.circular(6),
      ),
      lidPaint,
    );

    final jarRect = Rect.fromLTWH(w * 0.08, h * 0.16, w * 0.84, h * 0.80);
    final jarRRect = RRect.fromRectAndRadius(jarRect, const Radius.circular(18));

    // Clip inside jar for liquid
    canvas.save();
    canvas.clipRRect(jarRRect);

    // Liquid wave
    final waveShift = math.sin(agitatePhase * math.pi * 2) * 5.0;
    final liquidTop = h * 0.56;
    final path = Path()
      ..moveTo(0, liquidTop + waveShift)
      ..quadraticBezierTo(
          w * 0.25, liquidTop - 7 - waveShift, w * 0.5, liquidTop + waveShift)
      ..quadraticBezierTo(
          w * 0.75, liquidTop + 7 + waveShift, w, liquidTop - waveShift)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    final liquidPaint = Paint()
      ..color = const Color(0xFF5A3B1B).withOpacity(0.92)
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, liquidPaint);

    // Bubbles
    final bubbleFill = Paint()..color = AppColors.amberAccent;
    final bubbleStroke = Paint()
      ..color = AppColors.amberAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    final dy = agitatePhase * 12.0;
    canvas.drawCircle(
        Offset(w * 0.36, h * 0.74 - dy * 0.6), 4.0, bubbleStroke);
    canvas.drawCircle(Offset(w * 0.54, h * 0.68 - dy), 3.0, bubbleFill);
    canvas.drawCircle(
        Offset(w * 0.64, h * 0.78 - dy * 0.8), 6.0, bubbleStroke);

    canvas.restore();

    // Jar outer outline
    final outlinePaint = Paint()
      ..color = AppColors.amberAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    canvas.drawRRect(jarRRect, outlinePaint);
  }

  @override
  bool shouldRepaint(covariant _DeveloperJarPainter oldDelegate) {
    return oldDelegate.agitatePhase != agitatePhase ||
        oldDelegate.progress != progress;
  }
}
