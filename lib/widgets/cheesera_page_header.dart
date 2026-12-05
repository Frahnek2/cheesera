import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_typography.dart';
import '../core/utils/haptics_util.dart';

/// Shared editorial page header matching the Cheesera design system:
/// `< CHEESERA` breadcrumb (tappable back link), bold 30px title, and muted subtitle.
class CheeseraPageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? breadcrumb;
  final VoidCallback? onBack;
  final bool showBackButton;
  final Widget? trailing;

  const CheeseraPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.breadcrumb = 'CHEESERA',
    this.onBack,
    this.showBackButton = true,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    final handleBack = onBack ?? (canPop ? () => Navigator.of(context).pop() : null);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showBackButton && breadcrumb != null && handleBack != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticsUtil.selectionTick();
                handleBack();
              },
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8, right: 16),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.chevron_left_rounded,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      breadcrumb!.toUpperCase(),
                      style: AppTypography.filmMetadata.copyWith(
                        fontSize: 11,
                        letterSpacing: 1.0,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (breadcrumb != null && showBackButton)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.chevron_left_rounded,
                    size: 16,
                    color: AppColors.textTertiary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    breadcrumb!.toUpperCase(),
                    style: AppTypography.filmMetadata.copyWith(
                      fontSize: 11,
                      letterSpacing: 1.0,
                      color: AppColors.textTertiary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.pageTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: AppTypography.filmSubhead.copyWith(
              fontSize: 14,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
