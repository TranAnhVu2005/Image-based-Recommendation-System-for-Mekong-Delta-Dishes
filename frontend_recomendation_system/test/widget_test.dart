import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fe/features/auth/auth.dart';
import 'package:fe/main.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await AuthSessionManager.clearSession();
  });

  testWidgets('App redirects to Auth screen when not logged in', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Bếp Quê'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsAtLeastNWidgets(1));
    expect(find.text('Đăng ký'), findsOneWidget);
    expect(find.text('Ghi nhớ đăng nhập trên thiết bị này'), findsOneWidget);
  });

  testWidgets('App renders Home 5-tab navigation when logged in', (
    WidgetTester tester,
  ) async {
    await AuthSessionManager.saveSession(
      token: 'test-jwt-token',
      user: const AuthUser(
        id: 'user-1',
        email: 'anhvu@example.com',
        phoneNumber: '0912345678',
        fullName: 'Trần Anh Vũ',
      ),
      rememberMe: true,
    );

    await tester.pumpWidget(const MyApp());
    await tester.pump();

    expect(find.text('Bếp Quê'), findsOneWidget);
    expect(find.text('Trang chủ'), findsOneWidget);
    expect(find.text('Công thức'), findsOneWidget);
    expect(find.text('Quét ảnh'), findsOneWidget);
    expect(find.text('Tủ bếp'), findsAtLeastNWidgets(1));
    expect(find.text('Chatbox'), findsOneWidget);
  });
}
