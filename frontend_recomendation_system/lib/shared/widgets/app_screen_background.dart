import 'package:flutter/material.dart';

import 'package:fe/core/config/app_assets.dart';

/// Nền đồng bộ toàn ứng dụng sử dụng ảnh ẩm thực truyền thống `background.jpg`
/// kết hợp lớp phủ sáng ấm bán trong suốt để giữ độ tương phản chữ sắc nét.
class AppScreenBackground extends StatelessWidget {
  const AppScreenBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Positioned.fill(
          child: Image.asset(
            AppAssets.appBackground,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            cacheWidth: 1080,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, _, _) => const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[Color(0xFFF0FDF4), Color(0xFFF9FAFB)],
                ),
              ),
            ),
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Color(0xD6FAFDF9),
                  Color(0xE0FCFBF7),
                  Color(0xEAF3F9F4),
                ],
                stops: <double>[0.0, 0.48, 1.0],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Khung banner ảnh mâm cơm (`banan.jpg`) có lớp phủ tối-xanh mượt giúp chữ trắng nổi bật.
class AppFeastBannerCard extends StatelessWidget {
  const AppFeastBannerCard({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.padding = const EdgeInsets.all(18),
    this.scrimColors = const <Color>[
      Color(0x4D082414),
      Color(0xB80B331C),
      Color(0xE80A2D18),
    ],
    this.boxShadow = const <BoxShadow>[
      BoxShadow(
        color: Color(0x2E0F5132),
        blurRadius: 22,
        offset: Offset(0, 10),
      ),
    ],
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final List<Color> scrimColors;
  final List<BoxShadow> boxShadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: boxShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: Image.asset(
                AppAssets.feastBanner,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                cacheWidth: 1080,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, _, _) => const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: <Color>[Color(0xFF22C55E), Color(0xFF15803D)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: scrimColors,
                    stops: scrimColors.length == 3
                        ? const <double>[0.0, 0.52, 1.0]
                        : null,
                  ),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}
