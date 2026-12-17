import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:fe/core/config/app_assets.dart';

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
  });

  final String title;
  final String subtitle;
  final IconData leadingIcon;
  final bool showBrandLogo;
  final bool showBackButton;
  final bool showSettingsAction;
  final bool showHistoryAction;
  final VoidCallback? onBackPressed;

  @override
  Size get preferredSize => const Size.fromHeight(98);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Color(0x260E4F28),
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
                  alignment: Alignment.center,
                  cacheWidth: 960,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        Color(0xDE16A34A),
                        Color(0xE815803D),
                        Color(0xEE14532D),
                      ],
                      stops: <double>[0.0, 0.55, 1.0],
                    ),
                  ),
                ),
              ),
              const Positioned(
                right: -24,
                top: -28,
                child: _GlowBubble(size: 96, opacity: 0.12),
              ),
              const Positioned(
                left: -34,
                bottom: -48,
                child: _GlowBubble(size: 130, opacity: 0.08),
              ),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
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
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: const Color(0x80FFFFFF),
                              width: 1.2,
                            ),
                            boxShadow: const <BoxShadow>[
                              BoxShadow(
                                color: Color(0x2E000000),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              AppAssets.appLogo,
                              fit: BoxFit.cover,
                              cacheWidth: 128,
                              errorBuilder: (_, _, _) => Icon(
                                leadingIcon,
                                size: 20,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        )
                      else
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0x2EFFFFFF),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: const Color(0x4DFFFFFF),
                              width: 0.9,
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              leadingIcon,
                              size: 20,
                              color: Colors.white.withValues(alpha: 0.96),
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
                              style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: 19.5,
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
                              style: GoogleFonts.inter(
                                color: const Color(0xEBFFFFFF),
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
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
                          onPressed: () => context.push('/history-recognize'),
                        ),
                      ],
                      if (showSettingsAction) ...<Widget>[
                        const SizedBox(width: 6),
                        _HeaderIconButton(
                          tooltip: 'Cài đặt hệ thống',
                          icon: Icons.tune_rounded,
                          onPressed: () => context.push('/settings'),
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
        backgroundColor: const Color(0x2EFFFFFF),
        foregroundColor: Colors.white,
        minimumSize: const Size(40, 40),
        side: const BorderSide(color: Color(0x4DFFFFFF), width: 0.9),
      ),
      icon: Icon(icon, size: iconSize),
    );
  }
}

class _GlowBubble extends StatelessWidget {
  const _GlowBubble({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: opacity),
        shape: BoxShape.circle,
      ),
    );
  }
}
