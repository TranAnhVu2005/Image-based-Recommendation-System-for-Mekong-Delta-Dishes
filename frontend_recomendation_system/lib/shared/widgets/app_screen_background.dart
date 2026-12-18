import 'package:flutter/material.dart';

import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/theme/app_theme.dart';

/// Nền đồng bộ toàn ứng dụng sử dụng ảnh ẩm thực truyền thống `background.jpg`
/// phủ lớp sương giấy gạo ấm (`#FAF6EF`) dịu mắt để thẻ nội dung nổi bật tự nhiên.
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
            errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.canvas),
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Color(0xF0FAF6EF),
                  Color(0xF6F7F1E7),
                  Color(0xF7FAF6EF),
                ],
                stops: <double>[0.0, 0.5, 1.0],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Khung banner ảnh mâm cơm (`banan.jpg`) có lớp phủ espresso-xanh trầm ấm
/// giúp chữ kem/trắng sắc nét mà vẫn giữ trọn không khí ẩm thực truyền thống.
class AppFeastBannerCard extends StatelessWidget {
  const AppFeastBannerCard({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.padding = const EdgeInsets.all(20),
    this.scrimColors = const <Color>[
      Color(0x441B140E),
      Color(0xA61E2B21),
      Color(0xE618261C),
    ],
    this.boxShadow = const <BoxShadow>[
      BoxShadow(
        color: Color(0x28261E18),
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
                      colors: <Color>[AppColors.primary, AppColors.primaryDark],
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
