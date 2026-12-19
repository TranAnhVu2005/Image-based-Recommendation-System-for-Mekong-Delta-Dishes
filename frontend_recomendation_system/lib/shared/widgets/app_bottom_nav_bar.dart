import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:fe/core/theme/app_theme.dart';

/// Thanh điều hướng đáy 5 tab của Bếp Quê, với nút Camera "Quét ảnh" nổi bật ở chính giữa.
class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({
    super.key,
    required this.currentIndex,
    this.onTapIndex,
  });

  final int? currentIndex;
  final ValueChanged<int>? onTapIndex;

  static const int scanCenterIndex = 2;

  static const List<_NavItemData> _items = <_NavItemData>[
    _NavItemData(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Trang chủ',
      routeName: '/home',
    ),
    _NavItemData(
      icon: Icons.menu_book_outlined,
      activeIcon: Icons.menu_book_rounded,
      label: 'Công thức',
      routeName: '/recipe',
    ),
    _NavItemData(
      icon: Icons.camera_alt_outlined,
      activeIcon: Icons.camera_alt_rounded,
      label: 'Quét ảnh',
      routeName: '/scan',
    ),
    _NavItemData(
      icon: Icons.countertops_outlined,
      activeIcon: Icons.countertops_rounded,
      label: 'Tủ bếp',
      routeName: '/pantry',
    ),
    _NavItemData(
      icon: Icons.chat_bubble_outline_rounded,
      activeIcon: Icons.chat_bubble_rounded,
      label: 'Chatbox',
      routeName: '/chat',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.98),
        border: const Border(
          top: BorderSide(color: AppColors.border, width: 0.9),
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x143D2B1F),
            blurRadius: 18,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: List<Widget>.generate(_items.length, (int index) {
              final _NavItemData item = _items[index];
              final bool isActive = currentIndex == index;
              final bool isCenterScan = index == scanCenterIndex;

              return Expanded(
                child: InkWell(
                  onTap: () {
                    if (onTapIndex != null) {
                      onTapIndex!(index);
                    } else if (!isActive) {
                      context.go(item.routeName);
                    }
                  },
                  child: isCenterScan
                      ? _CenterScanNavItem(
                          label: item.label,
                          isActive: isActive,
                        )
                      : _NavItem(
                          icon: isActive ? item.activeIcon : item.icon,
                          label: item.label,
                          isActive: isActive,
                        ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _CenterScanNavItem extends StatelessWidget {
  const _CenterScanNavItem({required this.label, required this.isActive});

  final String label;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 46,
          height: 40,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isActive
                  ? const <Color>[AppColors.primary, AppColors.primaryDark]
                  : const <Color>[Color(0xFF396F4C), AppColors.primary],
            ),
            borderRadius: BorderRadius.circular(15),
            border: isActive
                ? Border.all(color: AppColors.accentBorder, width: 1.8)
                : null,
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.primary.withValues(
                  alpha: isActive ? 0.34 : 0.22,
                ),
                blurRadius: isActive ? 12 : 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const Icon(
            Icons.camera_alt_rounded,
            size: 20,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.caption(
            fontSize: 11,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
            color: isActive ? AppColors.primaryDark : AppColors.primary,
          ),
        ),
      ],
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
  });

  final IconData icon;
  final String label;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final Color color = isActive ? AppColors.primary : AppColors.inkMuted;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: isActive ? AppColors.primarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Icon(icon, size: 22, color: color),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.caption(
            fontSize: 11,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _NavItemData {
  const _NavItemData({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.routeName,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final String routeName;
}
