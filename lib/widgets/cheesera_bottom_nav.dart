import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/haptics_util.dart';

/// Floating capsule bottom navigation bar matching the 5-tab layout:
/// Photos | Lab | Camera | Tools | Settings
class CheeseraBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final int activeDarkroomCount;

  const CheeseraBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.activeDarkroomCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.navPillBackground.withOpacity(0.96),
        borderRadius: BorderRadius.circular(36),
        border: Border.all(color: AppColors.surfaceBorder.withOpacity(0.8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.65),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          _NavItem(
            index: 0,
            label: 'Photos',
            icon: Icons.filter_rounded,
            activeIcon: Icons.diamond_rounded,
            isSelected: currentIndex == 0,
            onTap: () => _handleTap(0),
          ),
          _NavItem(
            index: 1,
            label: 'Lab',
            icon: Icons.timer_outlined,
            activeIcon: Icons.timer_rounded,
            isSelected: currentIndex == 1,
            badgeCount: activeDarkroomCount,
            onTap: () => _handleTap(1),
          ),
          _NavItem(
            index: 2,
            label: 'Camera',
            icon: Icons.camera_alt_outlined,
            activeIcon: Icons.camera_alt_rounded,
            isSelected: currentIndex == 2,
            onTap: () => _handleTap(2),
          ),
          _NavItem(
            index: 3,
            label: 'Tools',
            icon: Icons.tune_rounded,
            activeIcon: Icons.tune_rounded,
            isSelected: currentIndex == 3,
            onTap: () => _handleTap(3),
          ),
          _NavItem(
            index: 4,
            label: 'Settings',
            icon: Icons.settings_outlined,
            activeIcon: Icons.settings_rounded,
            isSelected: currentIndex == 4,
            onTap: () => _handleTap(4),
          ),
        ],
      ),
    );
  }

  void _handleTap(int index) {
    if (index != currentIndex) {
      HapticsUtil.selectionTick();
      onTap(index);
    }
  }
}

class _NavItem extends StatelessWidget {
  final int index;
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool isSelected;
  final int badgeCount;
  final VoidCallback onTap;

  const _NavItem({
    required this.index,
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.isSelected,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.navPillActive : Colors.transparent,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isSelected ? activeIcon : icon,
                    size: 22,
                    color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              if (badgeCount > 0)
                Positioned(
                  top: 0,
                  right: 16,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.amberAccent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
