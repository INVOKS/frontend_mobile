import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../notification/viewmodels/notification_controller.dart';
import '../../viewmodels/auth_controller.dart';

class LoginForm extends StatefulWidget {
  final VoidCallback? onRegisterTap;
  final VoidCallback? onLoginSuccess;
  final VoidCallback? onForgotPasswordTap;
  final AuthController? controller;

  const LoginForm({
    super.key,
    this.onRegisterTap,
    this.onLoginSuccess,
    this.onForgotPasswordTap,
    this.controller,
  });

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late final AuthController _authController;
  late final bool _ownsController;

  bool _obscure = true;
  bool _remember = true;

  // Regex untuk validasi format email
  final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _authController = widget.controller ?? AuthController();
    _authController.addListener(_onAuthChanged);
  }

  void _onAuthChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _authController.removeListener(_onAuthChanged);
    if (_ownsController) {
      _authController.dispose();
    }
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
            ),
          ),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 90),
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          backgroundColor: const Color(0xFF323232),
          elevation: 6,
          duration: const Duration(seconds: 3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
  }

  Future<void> _handleLogin() async {
    if (_authController.isLoading) return;

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty) {
      _showError('Silakan masukkan email.');
      return;
    }

    if (!_emailRegex.hasMatch(email)) {
      _showError('Format email tidak valid. Contoh: nama@gmail.com');
      return;
    }

    if (password.isEmpty) {
      _showError('Silakan masukkan kata sandi.');
      return;
    }

    final ok = await _authController.login(
      email: email,
      password: password,
      rememberMe: _remember,
    );

    if (!mounted) return;

    if (!ok) {
      _showError(
        _authController.errorMessage ?? 'Gagal masuk. Silakan coba lagi.',
      );
      return;
    }

    NotificationController.refreshUnreadCount();

    if (widget.onLoginSuccess != null) {
      widget.onLoginSuccess!();
    } else {
      Navigator.pushReplacementNamed(context, '/home');
    }
  }

  OutlineInputBorder get _border => OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.black87),
      );

  @override
  Widget build(BuildContext context) {
    final isLoading = _authController.isLoading;
    final fieldErrors = _authController.fieldErrors;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          TextField(
            controller: _emailController,
            enabled: !isLoading,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              hintText: 'Masukkan Email',
              hintStyle: const TextStyle(color: AppColors.hint),
              errorText: fieldErrors['email'],
              border: _border,
              enabledBorder: _border,
              focusedBorder: _border,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _passwordController,
            enabled: !isLoading,
            obscureText: _obscure,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _handleLogin(),
            decoration: InputDecoration(
              hintText: 'Masukkan Kata Sandi',
              hintStyle: const TextStyle(color: AppColors.hint),
              errorText: fieldErrors['password'],
              border: _border,
              enabledBorder: _border,
              focusedBorder: _border,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () {
                  setState(() {
                    _obscure = !_obscure;
                  });
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Checkbox(
                value: _remember,
                onChanged: isLoading
                    ? null
                    : (v) {
                        setState(() {
                          _remember = v ?? false;
                        });
                      },
              ),
              const Text(
                'Ingat saya',
                style: TextStyle(fontSize: 13),
              ),
              const Spacer(),
              TextButton(
                onPressed: isLoading ? null : widget.onForgotPasswordTap,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 0),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Lupa kata sandi',
                  style: TextStyle(
                    color: AppColors.link,
                    fontSize: 13,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 140,
            height: 44,
            child: ElevatedButton(
              onPressed: isLoading ? null : _handleLogin,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor:
                    AppColors.primary.withValues(alpha: 0.65),
                disabledForegroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Masuk',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Tidak punya akun? ',
                style: TextStyle(fontSize: 12),
              ),
              TextButton(
                onPressed: isLoading ? null : widget.onRegisterTap,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 0),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Daftar',
                  style: TextStyle(
                    color: AppColors.link,
                    fontSize: 12,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
