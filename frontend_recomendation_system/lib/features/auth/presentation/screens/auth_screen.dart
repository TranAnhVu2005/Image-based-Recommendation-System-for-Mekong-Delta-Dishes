import 'package:flutter/material.dart';

import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/theme/app_theme.dart';
import 'package:fe/features/auth/data/models/auth_user.dart';
import 'package:fe/features/auth/data/services/auth_api_service.dart';
import 'package:fe/features/auth/data/services/auth_session_manager.dart';
import 'package:fe/shared/widgets/app_gradient_widgets.dart';
import 'package:fe/shared/widgets/app_screen_background.dart';

/// Màn hình Đăng nhập / Đăng ký bắt buộc khi mở app (phong cách Bếp Quê Gradient UI),
/// kèm tùy chọn **"Ghi nhớ đăng nhập"** để không phải nhập lại mỗi lần mở app.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _isRegisterMode = false;
  bool _rememberMe = true;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _identifierController.dispose();
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _switchMode(bool toRegister) {
    if (_isSubmitting || _isRegisterMode == toRegister) return;
    setState(() {
      _isRegisterMode = toRegister;
      _errorMessage = null;
    });
  }

  String _readableError(Object e) {
    final String raw = e.toString().replaceFirst('Exception: ', '').trim();
    return raw.isNotEmpty ? raw : 'Có lỗi xảy ra. Vui lòng thử lại.';
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final FormState? state = _formKey.currentState;
    if (state == null || !state.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final AuthSessionResponse session;
      if (_isRegisterMode) {
        session = await AuthApiService.register(
          email: _emailController.text,
          phoneNumber: _phoneController.text,
          fullName: _fullNameController.text,
          password: _passwordController.text,
          rememberMe: _rememberMe,
        );
      } else {
        session = await AuthApiService.login(
          identifier: _identifierController.text,
          password: _passwordController.text,
          rememberMe: _rememberMe,
        );
      }

      if (session.token.isEmpty || session.user.id.isEmpty) {
        throw Exception('Phản hồi đăng nhập không hợp lệ.');
      }

      await AuthSessionManager.saveSession(
        token: session.token,
        user: session.user,
        rememberMe: _rememberMe,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = _readableError(e);
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScreenBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    // Logo Opop + tên thương hiệu Gradient
                    Container(
                      width: 84,
                      height: 84,
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        gradient: AppGradients.brand,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: AppDecorations.softShadow,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(21.5),
                        child: ColoredBox(
                          color: AppColors.surface,
                          child: Transform.scale(
                            scale: 1.32,
                            child: Image.asset(
                              AppAssets.appLogo,
                              fit: BoxFit.cover,
                              cacheWidth: 240,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.restaurant_menu_rounded,
                                size: 36,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    GradientText(
                      'Bếp Quê',
                      gradient: AppGradients.brand,
                      style: AppTextStyles.display(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isRegisterMode
                          ? 'Tạo tài khoản để đồng bộ Tủ bếp & Món yêu thích'
                          : 'Đăng nhập để tiếp tục cùng đầu bếp Opop',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.body(
                        fontSize: 13.5,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    GradientBorderCard(
                      gradient: AppGradients.brand,
                      borderWidth: 1.5,
                      borderRadius: 24,
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            // Bộ chuyển tab Đăng nhập / Đăng ký
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: _AuthTabButton(
                                      label: 'Đăng nhập',
                                      selected: !_isRegisterMode,
                                      onTap: () => _switchMode(false),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: _AuthTabButton(
                                      label: 'Đăng ký',
                                      selected: _isRegisterMode,
                                      onTap: () => _switchMode(true),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            if (_isRegisterMode) ...<Widget>[
                              TextFormField(
                                controller: _fullNameController,
                                textInputAction: TextInputAction.next,
                                decoration: _inputDecoration(
                                  label: 'Họ và tên',
                                  hint: 'Nhập họ và tên...',
                                  icon: Icons.badge_outlined,
                                ),
                                validator: (String? v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Vui lòng nhập họ và tên';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                autocorrect: false,
                                decoration: _inputDecoration(
                                  label: 'Email',
                                  hint: 'Nhập email...',
                                  icon: Icons.email_outlined,
                                ),
                                validator: (String? v) {
                                  final String clean = (v ?? '').trim();
                                  if (clean.isEmpty) {
                                    return 'Vui lòng nhập email';
                                  }
                                  if (!clean.contains('@') ||
                                      !clean.contains('.')) {
                                    return 'Email không hợp lệ';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                textInputAction: TextInputAction.next,
                                autocorrect: false,
                                decoration: _inputDecoration(
                                  label: 'Số điện thoại',
                                  hint: 'Nhập số điện thoại...',
                                  icon: Icons.phone_outlined,
                                ),
                                validator: (String? v) {
                                  final String digits = (v ?? '').replaceAll(
                                    RegExp(r'[\s.+-]'),
                                    '',
                                  );
                                  if (digits.isEmpty) {
                                    return 'Vui lòng nhập số điện thoại';
                                  }
                                  if (!RegExp(
                                    r'^[0-9]{9,11}$',
                                  ).hasMatch(digits)) {
                                    return 'Số điện thoại không hợp lệ (9–11 số)';
                                  }
                                  return null;
                                },
                              ),
                            ] else
                              TextFormField(
                                controller: _identifierController,
                                textInputAction: TextInputAction.next,
                                autocorrect: false,
                                decoration: _inputDecoration(
                                  label: 'Email hoặc số điện thoại',
                                  hint: 'Nhập email hoặc số điện thoại...',
                                  icon: Icons.contact_mail_outlined,
                                ),
                                validator: (String? v) {
                                  final String clean = (v ?? '').trim();
                                  if (clean.isEmpty) {
                                    return 'Vui lòng nhập email hoặc số điện thoại';
                                  }
                                  return null;
                                },
                              ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              textInputAction: _isRegisterMode
                                  ? TextInputAction.next
                                  : TextInputAction.done,
                              onFieldSubmitted: (_) {
                                if (!_isRegisterMode) _submit();
                              },
                              decoration: _inputDecoration(
                                label: 'Mật khẩu',
                                hint: 'Nhập mật khẩu...',
                                icon: Icons.lock_outline_rounded,
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 20,
                                    color: AppColors.inkMuted,
                                  ),
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                ),
                              ),
                              validator: (String? v) {
                                if (v == null || v.isEmpty) {
                                  return 'Vui lòng nhập mật khẩu';
                                }
                                if (v.length < 6) {
                                  return 'Nhập mật khẩu...';
                                }
                                return null;
                              },
                            ),
                            if (_isRegisterMode) ...<Widget>[
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _confirmPasswordController,
                                obscureText: _obscureConfirm,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submit(),
                                decoration: _inputDecoration(
                                  label: 'Xác nhận mật khẩu',
                                  hint: 'Nhập lại mật khẩu...',
                                  icon: Icons.lock_reset_rounded,
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscureConfirm
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      size: 20,
                                      color: AppColors.inkMuted,
                                    ),
                                    onPressed: () => setState(
                                      () => _obscureConfirm = !_obscureConfirm,
                                    ),
                                  ),
                                ),
                                validator: (String? v) {
                                  if (v != _passwordController.text) {
                                    return 'Mật khẩu xác nhận chưa khớp';
                                  }
                                  return null;
                                },
                              ),
                            ],
                            const SizedBox(height: 8),
                            // Checkbox Ghi nhớ đăng nhập
                            InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () =>
                                  setState(() => _rememberMe = !_rememberMe),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Row(
                                  children: <Widget>[
                                    SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: Checkbox(
                                        value: _rememberMe,
                                        activeColor: AppColors.primary,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        onChanged: (bool? v) => setState(
                                          () => _rememberMe = v ?? true,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Ghi nhớ đăng nhập trên thiết bị này',
                                        style: AppTextStyles.body(
                                          fontSize: 13,
                                          color: AppColors.inkSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (_errorMessage != null) ...<Widget>[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.dangerSoft,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.dangerBorder,
                                  ),
                                ),
                                child: Text(
                                  _errorMessage!,
                                  style: AppTextStyles.body(
                                    fontSize: 13,
                                    color: AppColors.danger,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            GradientButton(
                              onPressed: _isSubmitting ? null : _submit,
                              isLoading: _isSubmitting,
                              icon: _isRegisterMode
                                  ? Icons.person_add_alt_1_rounded
                                  : Icons.login_rounded,
                              label: _isRegisterMode
                                  ? 'Tạo tài khoản'
                                  : 'Đăng nhập',
                              height: 50,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 20, color: AppColors.primary),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.surfaceWarm,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.brandStart, width: 1.5),
      ),
    );
  }
}

class _AuthTabButton extends StatelessWidget {
  const _AuthTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: selected ? AppGradients.brand : null,
        borderRadius: BorderRadius.circular(11),
        boxShadow: selected ? AppDecorations.softShadow : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: onTap,
          child: SizedBox(
            height: 40,
            child: Center(
              child: Text(
                label,
                style: AppTextStyles.label(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? Colors.white : AppColors.inkSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
