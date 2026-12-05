import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/haptics_util.dart';

/// Full-width primary (amber) or secondary (dark surface) rounded CTA button.
class CheeseraCtaButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isPrimary;
  final bool isLoading;
  final IconData? trailingIcon;

  const CheeseraCtaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isPrimary = true,
    this.isLoading = false,
    this.trailingIcon,
  });

  @override
  State<CheeseraCtaButton> createState() => _CheeseraCtaButtonState();
}

class _CheeseraCtaButtonState extends State<CheeseraCtaButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.isLoading;
    final bgColor = !enabled
        ? AppColors.surfaceElevated
        : (widget.isPrimary ? AppColors.amberAccent : AppColors.surfaceElevated);
    final fgColor = !enabled
        ? AppColors.textDisabled
        : (widget.isPrimary ? Colors.black : AppColors.textPrimary);

    return GestureDetector(
      onTapDown: enabled
          ? (_) {
              setState(() => _pressed = true);
              HapticsUtil.selectionTick();
            }
          : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _pressed = false);
              HapticsUtil.lightSnap();
              widget.onPressed?.call();
            }
          : null,
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Container(
          width: double.infinity,
          height: 52,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            border: widget.isPrimary
                ? null
                : Border.all(color: AppColors.surfaceBorder.withOpacity(0.7)),
          ),
          child: Center(
            child: widget.isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor: AlwaysStoppedAnimation(fgColor),
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.label,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: fgColor,
                          letterSpacing: -0.1,
                        ),
                      ),
                      if (widget.trailingIcon != null) ...[
                        const SizedBox(width: 6),
                        Icon(widget.trailingIcon, size: 18, color: fgColor),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
