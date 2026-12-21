import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/theme/app_theme.dart';
import 'package:fe/shared/widgets/app_gradient_widgets.dart';

/// Header chuẩn phong cách "Ấm áp Miền Tây": nền trắng ngà sạch sẽ, viền linen mảnh,
/// chữ serif Lora đậm nét và vùng chạm tối thiểu 44×44pt.
class AppHeaderBar extends StatelessWidget implements PreferredSizeWidget {
  const AppHeaderBar({
    super.key,
    required this.title,
    this.leadingIcon = Icons.restaurant_menu_rounded,
    this.showBrandLogo = false,
    this.showBackButton = false,
    this.showHistoryAction = false,
    this.accountInitial,
    this.onBackPressed,
    this.onHistoryPressed,
    this.onAccountPressed,
  });

  final String title;
  final IconData leadingIcon;
  final bool showBrandLogo;
  final bool showBackButton;
  final bool showHistoryAction;
  final String? accountInitial;
  final VoidCallback? onBackPressed;
  final VoidCallback? onHistoryPressed;
  final VoidCallback? onAccountPressed;

  @override
  Size get preferredSize => const Size.fromHeight(72);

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
                    padding: const EdgeInsets.all(1.5),
                    decoration: BoxDecoration(
                      gradient: AppGradients.brand,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppDecorations.softShadow,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12.5),
                      child: ColoredBox(
                        color: AppColors.surface,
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
                  child: GradientText(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    gradient: AppGradients.brand,
                    style: AppTextStyles.display(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      height: 1.15,
                    ),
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
                if (onAccountPressed != null) ...<Widget>[
                  const SizedBox(width: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(13),
                    onTap: onAccountPressed,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: AppGradients.brand,
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: AppDecorations.softShadow,
                      ),
                      alignment: Alignment.center,
                      child:
                          (accountInitial != null && accountInitial!.isNotEmpty)
                          ? Text(
                              accountInitial!,
                              style: AppTextStyles.label(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            )
                          : const Icon(
                              Icons.person_outline_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                    ),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      icon: Icon(icon, size: iconSize),
    );
  }
}
