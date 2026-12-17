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
      expect(find.text('Bếp Quê AI'), findsOneWidget);

      // Streamlined 5 core bottom tabs
      expect(find.text('Trang chủ'), findsOneWidget);
      expect(find.text('Công thức'), findsOneWidget);
      expect(find.text('Quét AI'), findsOneWidget);
      expect(find.text('Tủ lạnh'), findsAtLeastNWidgets(1));
      expect(find.text('Chat AI'), findsOneWidget);

      // Removed bloat tabs should not exist
      expect(find.text('Hồ sơ'), findsNothing);
    },
  );
}
