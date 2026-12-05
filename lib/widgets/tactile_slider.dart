import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_typography.dart';
import '../core/utils/haptics_util.dart';

/// Minimalist tactile slider with thin amber track, white notch marker, and amber numerical readout.
class TactileSlider extends StatefulWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;
  final String Function(double)? valueFormatter;
  final double zeroDetent;

  const TactileSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    this.divisions = 40,
    required this.onChanged,
    this.valueFormatter,
    this.zeroDetent = 0.0,
  });

  @override
  State<TactileSlider> createState() => _TactileSliderState();
}

class _TactileSliderState extends State<TactileSlider> {
  double _lastDetentNotified = 0.0;

  void _handleChange(double newVal) {
    if ((_lastDetentNotified - widget.zeroDetent).abs() > 0.05 &&
        (newVal - widget.zeroDetent).abs() <= 0.05) {
      HapticsUtil.lightSnap();
      _lastDetentNotified = newVal;
    } else {
      HapticsUtil.selectionTick();
      _lastDetentNotified = newVal;
    }
    widget.onChanged(newVal);
  }

  @override
  Widget build(BuildContext context) {
    final formatted = widget.valueFormatter != null
        ? widget.valueFormatter!(widget.value)
        : (widget.value >= 0
            ? '+${widget.value.toStringAsFixed(1)}'
            : widget.value.toStringAsFixed(1));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.label,
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                ),
              ),
              Text(
                formatted,
                style: AppTypography.knobValue.copyWith(
                  fontSize: 13,
                  color: AppColors.amberAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: AppColors.amberAccent,
              inactiveTrackColor: AppColors.surfaceBorder,
              trackHeight: 2.5,
              thumbColor: Colors.white,
              thumbShape: const _BarThumbShape(),
              overlayColor: AppColors.amberAccent.withOpacity(0.15),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 12.0),
              trackShape: const RectangularSliderTrackShape(),
            ),
            child: Slider(
              value: widget.value.clamp(widget.min, widget.max),
              min: widget.min,
              max: widget.max,
              divisions: widget.divisions,
              onChanged: _handleChange,
            ),
          ),
        ],
      ),
    );
  }
}

class _BarThumbShape extends SliderComponentShape {
  const _BarThumbShape();

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(10, 12);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: 10, height: 6),
      const Radius.circular(2),
    );
    canvas.drawRRect(rect, Paint()..color = Colors.white);
  }
}
