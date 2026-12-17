import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/config/env_config.dart';

export 'app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EnvConfig.load();
  runApp(const MyApp());
}
