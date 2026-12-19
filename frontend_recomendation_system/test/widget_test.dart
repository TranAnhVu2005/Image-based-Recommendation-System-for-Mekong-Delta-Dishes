import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fe/main.dart';

void main() {
  testWidgets(
    'App renders Home initial route with streamlined 5-tab navigation',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pump();

      expect(find.byType(MaterialApp), findsOneWidget);
      expect(find.text('Bếp Quê'), findsOneWidget);

      // Streamlined 5 core bottom tabs
      expect(find.text('Trang chủ'), findsOneWidget);
      expect(find.text('Công thức'), findsOneWidget);
      expect(find.text('Quét ảnh'), findsOneWidget);
      expect(find.text('Tủ bếp'), findsAtLeastNWidgets(1));
      expect(find.text('Chatbox'), findsOneWidget);

      // Removed bloat tabs / settings button should not exist
      expect(find.text('Hồ sơ'), findsNothing);
      expect(find.byIcon(Icons.settings_outlined), findsNothing);
    },
  );
}
