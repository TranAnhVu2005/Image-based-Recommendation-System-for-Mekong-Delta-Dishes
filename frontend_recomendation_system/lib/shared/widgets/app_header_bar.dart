import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/theme/app_theme.dart';

/// Header chuẩn phong cách "Ấm áp Miền Tây": nền trắng ngà sạch sẽ, viền linen mảnh,
/// chữ serif Lora đậm nét và vùng chạm tối thiểu 44×44pt.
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
  Size get preferredSize => const Size.fromHeight(88);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.98),
          border: const Border(
            bottom: BorderSide(color: AppColors.border, width: 0.9),
          ),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x0A3D2B1F),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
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
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: AppColors.border,
                        width: 1.0,
                      ),
                      boxShadow: AppDecorations.softShadow,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Transform.scale(
                        scale: 1.32,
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
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: AppColors.primaryBorder,
                        width: 0.9,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        leadingIcon,
                        size: 20,
                        color: AppColors.primary,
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
                          color: AppColors.primaryDark,
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption(
                          color: AppColors.inkSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                if (showHistoryAction) ...<Widget>[
                  const SizedBox(width: 8),
                  _HeaderIconButton(
                    tooltip: 'Lịch sử quét',
                    icon: Icons.history_rounded,
                    onPressed:
                        onHistoryPressed ??
                        () => context.push('/history-recognize'),
                  ),
                ],
                if (showSettingsAction) ...<Widget>[
                  const SizedBox(width: 8),
                  _HeaderIconButton(
                    tooltip: 'Cài đặt',
                    icon: Icons.settings_outlined,
                    onPressed:
                        onSettingsPressed ?? () => context.push('/settings'),
                  ),
                ],
              ],
            ),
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
        backgroundColor: AppColors.surfaceMuted,
        foregroundColor: AppColors.ink,
        minimumSize: const Size(44, 44),
        side: const BorderSide(color: AppColors.border, width: 0.9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
        ),
      ),
      icon: Icon(icon, size: iconSize),
    );
  }
}
