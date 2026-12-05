import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_typography.dart';
import '../core/utils/haptics_util.dart';

/// Interactive Before / After split-screen slider widget matching the Photo Editor screen.
class BeforeAfterSlider extends StatefulWidget {
  final Widget beforeChild; // Original unfiltered
  final Widget afterChild; // Processed film simulation
  final String afterLabel;
  final double initialSplit;
  final bool showHoldRawPill;

  const BeforeAfterSlider({
    super.key,
    required this.beforeChild,
    required this.afterChild,
    this.afterLabel = 'FILM SIM',
    this.initialSplit = 0.5,
    this.showHoldRawPill = true,
  });

  @override
  State<BeforeAfterSlider> createState() => _BeforeAfterSliderState();
}

class _BeforeAfterSliderState extends State<BeforeAfterSlider> {
  late double _splitPosition;
  bool _isHoldingOriginal = false;

  @override
  void initState() {
    super.initState();
    _splitPosition = widget.initialSplit;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final splitX = width * (_isHoldingOriginal ? 1.0 : _splitPosition);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (details) {
            setState(() {
              final newPos =
                  (_splitPosition + (details.delta.dx / width)).clamp(0.04, 0.96);
              if ((newPos - 0.5).abs() < 0.025 &&
                  (_splitPosition - 0.5).abs() >= 0.025) {
                HapticsUtil.lightSnap();
              }
              _splitPosition = newPos;
            });
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Layer 1: Full After (Film Sim)
              widget.afterChild,

              // Layer 2: Clipped Before (Original)
              ClipRect(
                clipper: _HorizontalSplitClipper(splitX),
                child: widget.beforeChild,
              ),

              // Layer 3: Vertical Divider Hairline
              if (!_isHoldingOriginal)
                Positioned(
                  left: splitX - 0.75,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 1.5,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),

              // Top-left label: BEFORE
              Positioned(
                top: 12,
                left: 14,
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 120),
                    opacity: _splitPosition > 0.14 || _isHoldingOriginal ? 1.0 : 0.0,
                    child: Text(
                      'BEFORE',
                      style: AppTypography.filmMetadata.copyWith(
                        fontSize: 10,
                        color: Colors.white.withOpacity(0.92),
                        letterSpacing: 1.1,
                        shadows: const [
                          Shadow(color: Colors.black54, blurRadius: 4),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Top-right label: FILM STOCK
              Positioned(
                top: 12,
                right: 14,
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 120),
                    opacity: (!_isHoldingOriginal && _splitPosition < 0.86) ? 1.0 : 0.0,
                    child: Text(
                      widget.afterLabel.toUpperCase(),
                      style: AppTypography.filmMetadata.copyWith(
                        fontSize: 10,
                        color: AppColors.amberAccent,
                        letterSpacing: 1.1,
                        shadows: const [
                          Shadow(color: Colors.black54, blurRadius: 4),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Bottom-left tactile HOLD: RAW pill
              if (widget.showHoldRawPill)
                Positioned(
                  left: 12,
                  bottom: 12,
                  child: Listener(
                    onPointerDown: (_) {
                      HapticsUtil.lightSnap();
                      setState(() => _isHoldingOriginal = true);
                    },
                    onPointerUp: (_) {
                      HapticsUtil.selectionTick();
                      setState(() => _isHoldingOriginal = false);
                    },
                    onPointerCancel: (_) {
                      setState(() => _isHoldingOriginal = false);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 100),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _isHoldingOriginal
                            ? AppColors.amberAccent
                            : Colors.black.withOpacity(0.72),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: _isHoldingOriginal
                              ? AppColors.amberAccent
                              : Colors.white.withOpacity(0.18),
                        ),
                      ),
                      child: Text(
                        _isHoldingOriginal ? 'RAW ACTIVE' : 'HOLD: RAW',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _isHoldingOriginal
                              ? Colors.black
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _HorizontalSplitClipper extends CustomClipper<Rect> {
  final double splitX;
  _HorizontalSplitClipper(this.splitX);

  @override
  Rect getClip(Size size) {
    return Rect.fromLTWH(0, 0, splitX, size.height);
  }

  @override
  bool shouldReclip(covariant _HorizontalSplitClipper oldClipper) {
    return oldClipper.splitX != splitX;
  }
}
