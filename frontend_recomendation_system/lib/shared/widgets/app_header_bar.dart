import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/theme/app_theme.dart';

class AppHeaderBar extends StatelessWidget implements PreferredSizeWidget {
  const AppHeaderBar({
    super.key,
    required this.title,
    required this.subtitle,
    this.leadingIcon = Icons.restaurant_menu_rounded,
    this.showBrandLogo = false,
    this.showBackButton = false,
    this.showSettingsAction = true,
    this.showHistoryAction = false,
    this.onBackPressed,
    this.onHistoryPressed,
    this.onSettingsPressed,
  });

  final String title;
  final String subtitle;
  final IconData leadingIcon;
  final bool showBrandLogo;
  final bool showBackButton;
  final bool showSettingsAction;
  final bool showHistoryAction;
  final VoidCallback? onBackPressed;
  final VoidCallback? onHistoryPressed;
  final VoidCallback? onSettingsPressed;

  @override
  Size get preferredSize => const Size.fromHeight(102);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Color(0x2B261E18),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
        child: SizedBox(
          width: double.infinity,
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: Image.asset(
                  AppAssets.feastBanner,
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -0.15),
                  cacheWidth: 1080,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, _, _) => const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: <Color>[AppColors.primary, AppColors.primaryDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                ),
              ),
              // Lớp phủ espresso-lá dứa ấm áp giúp ảnh mâm cơm rõ nét và chữ kem dịu mắt
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        Color(0x661B140E),
                        Color(0x5C1E2B21),
                        Color(0xC918261C),
                      ],
                      stops: <double>[0.0, 0.45, 1.0],
                    ),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                  child: Row(
                    children: <Widget>[
                      if (showBackButton)
                        _HeaderIconButton(
                          tooltip: 'Quay lại',
                          icon: Icons.arrow_back_ios_new_rounded,
                          iconSize: 17,
                          onPressed:
                              onBackPressed ??
                              () {
                                if (context.canPop()) {
                                  context.pop();
                                } else {
                                  context.go('/home');
                                }
                              },
                        )
                      else if (showBrandLogo)
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.border,
                              width: 1.8,
                            ),
                            boxShadow: const <BoxShadow>[
                              BoxShadow(
                                color: Color(0x38261E18),
                                blurRadius: 10,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: Transform.scale(
                              scale: 1.24,
                              child: Image.asset(
                                AppAssets.appLogo,
                                fit: BoxFit.cover,
                                cacheWidth: 160,
                                errorBuilder: (_, _, _) => Icon(
                                  leadingIcon,
                                  size: 20,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0x401B140E),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: const Color(0x47FFFDF9),
                              width: 0.9,
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              leadingIcon,
                              size: 20,
                              color: AppColors.surface.withValues(alpha: 0.96),
                            ),
                          ),
                        ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.display(
                                color: AppColors.surface,
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                                height: 1.15,
                                shadows: const <Shadow>[
                                  Shadow(
                                    color: Color(0x731B140E),
                                    blurRadius: 6,
                                    offset: Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.caption(
                                color: const Color(0xEBFAF6EF),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (showHistoryAction) ...<Widget>[
                        const SizedBox(width: 6),
                        _HeaderIconButton(
                          tooltip: 'Lịch sử quét',
                          icon: Icons.history_rounded,
                          onPressed:
                              onHistoryPressed ??
                              () => context.push('/history-recognize'),
                        ),
                      ],
                      if (showSettingsAction) ...<Widget>[
                        const SizedBox(width: 6),
                        _HeaderIconButton(
                          tooltip: 'Cài đặt',
                          icon: Icons.settings_outlined,
                          onPressed:
                              onSettingsPressed ??
                              () => context.push('/settings'),
                        ),
                      ],
                    ],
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

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.iconSize = 20,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: const Color(0x401B140E),
        foregroundColor: AppColors.surface,
        minimumSize: const Size(40, 40),
        side: const BorderSide(color: Color(0x47FFFDF9), width: 0.9),
      ),
      icon: Icon(icon, size: iconSize),
    );
  }
}
