import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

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
      label: 'Quét AI',
      routeName: '/search',
    ),
    _NavItemData(
      icon: Icons.kitchen_outlined,
      activeIcon: Icons.kitchen_rounded,
      label: 'Tủ lạnh',
      routeName: '/pantry',
    ),
    _NavItemData(
      icon: Icons.chat_bubble_outline_rounded,
      activeIcon: Icons.chat_bubble_rounded,
      label: 'Chat AI',
      routeName: '/favorites',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.97),
        border: const Border(top: BorderSide(color: Color(0xFFE2ECE6))),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x16000000),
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
          width: 44,
          height: 40,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isActive
                  ? const <Color>[Color(0xFF16A34A), Color(0xFF14532D)]
                  : const <Color>[Color(0xFF22C55E), Color(0xFF16A34A)],
            ),
            borderRadius: BorderRadius.circular(15),
            border: isActive
                ? Border.all(color: const Color(0xFFBBF7D0), width: 2)
                : null,
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: const Color(
                  0xFF16A34A,
                ).withValues(alpha: isActive ? 0.42 : 0.28),
                blurRadius: isActive ? 12 : 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const Icon(
            Icons.camera_alt_rounded,
            size: 21,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
            color: isActive
                ? const Color(0xFF15803D)
                : const Color(0xFF16A34A),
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
    final Color color = isActive
        ? const Color(0xFF15803D)
        : const Color(0xFF6B7280);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFFDCFCE7) : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Icon(icon, size: 22, color: color),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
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
