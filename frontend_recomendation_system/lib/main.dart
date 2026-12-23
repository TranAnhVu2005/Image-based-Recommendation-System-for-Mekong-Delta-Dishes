// Điểm khởi chạy ứng dụng Flutter Bếp Quê: nạp biến môi trường `.env`, khôi phục phiên đăng nhập đã ghi nhớ và khởi chạy `MyApp`.
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/config/env_config.dart';
import 'core/network/api_client.dart';
import 'features/auth/auth.dart';

export 'app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EnvConfig.load();
  ApiClient.authHeaderProvider = AuthSessionManager.buildAuthHeaders;
  await AuthSessionManager.init();
  runApp(const MyApp());
}
