// Widget gốc `MyApp`: áp dụng `AppTheme` (Gradient UI + font Be Vietnam Pro/Plus Jakarta Sans) và gắn `GoRouter`.
import 'package:flutter/material.dart';

import 'package:fe/core/theme/app_theme.dart';
import 'router/app_router.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Bếp Quê',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: AppRoutes.router,
    );
  }
}
