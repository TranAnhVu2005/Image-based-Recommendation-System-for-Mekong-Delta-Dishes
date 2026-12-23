import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fe/features/auth/auth.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AuthSessionManager', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await AuthSessionManager.clearSession();
    });

    test('persists session when rememberMe is true', () async {
      await AuthSessionManager.saveSession(
        token: 'jwt-123',
        user: const AuthUser(
          id: 'u1',
          email: 'minh@example.com',
          phoneNumber: '0912345678',
          fullName: 'Minh Nguyễn',
        ),
        rememberMe: true,
      );

      // Simulate app restart
      AuthSessionManager.currentUserNotifier.value = null;
      await AuthSessionManager.init();

      expect(AuthSessionManager.isLoggedIn, isTrue);
      expect(AuthSessionManager.accessToken, 'jwt-123');
      expect(AuthSessionManager.currentUser?.email, 'minh@example.com');
      expect(AuthSessionManager.currentUser?.phoneNumber, '0912345678');
      expect(
        AuthSessionManager.buildAuthHeaders()['Authorization'],
        'Bearer jwt-123',
      );
    });

    test('does not persist session when rememberMe is false', () async {
      await AuthSessionManager.saveSession(
        token: 'jwt-temp',
        user: const AuthUser(
          id: 'u2',
          email: 'lan@example.com',
          phoneNumber: '0987654321',
          fullName: 'Lan Trần',
        ),
        rememberMe: false,
      );
      expect(AuthSessionManager.isLoggedIn, isTrue);

      // Simulate app restart
      await AuthSessionManager.init();
      expect(AuthSessionManager.isLoggedIn, isFalse);
      expect(AuthSessionManager.accessToken, isNull);
    });
  });
}
