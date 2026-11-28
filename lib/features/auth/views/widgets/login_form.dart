
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

class LoginForm extends StatefulWidget {
  final VoidCallback? onRegisterTap;
  final VoidCallback? onLoginSuccess;
  final VoidCallback? onForgotPasswordTap;

  const LoginForm({
    super.key,
    this.onRegisterTap,
    this.onLoginSuccess,
    this.onForgotPasswordTap,
  });

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscure = true;
  bool _remember = true;

  // Regex untuk validasi format email
  final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Menampilkan pesan validasi
  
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

  // ============================================================
  // VALIDASI LOGIN
  // ============================================================

  void _handleLogin() {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    // Validasi email kosong
    if (email.isEmpty) {
      _showError('Silakan masukkan email.');
      return;
    }

    // Validasi format email menggunakan Regex
    if (!_emailRegex.hasMatch(email)) {
      _showError('Format email tidak valid. Contoh: nama@gmail.com');
      return;
    }

    // Validasi password kosong
    if (password.isEmpty) {
      _showError('Silakan masukkan kata sandi.');
      return;
    }

    // Semua validasi input lolos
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
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          // ======================================================
          // EMAIL
          // ======================================================

          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              hintText: 'Masukkan Email',
              hintStyle: const TextStyle(color: AppColors.hint),
              border: _border,
              enabledBorder: _border,
              focusedBorder: _border,
            ),
          ),

          const SizedBox(height: 16),

          // ======================================================
          // PASSWORD
          // ======================================================

          TextField(
            controller: _passwordController,
            obscureText: _obscure,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _handleLogin(),
            decoration: InputDecoration(
              hintText: 'Masukkan Kata Sandi',
              hintStyle: const TextStyle(color: AppColors.hint),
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

          // ======================================================
          // REMEMBER ME & FORGOT PASSWORD
          // ======================================================

          Row(
            children: [
              Checkbox(
                value: _remember,
                onChanged: (v) {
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
                onPressed: widget.onForgotPasswordTap,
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

          // ======================================================
          // TOMBOL LOGIN
          // ======================================================

          SizedBox(
            width: 140,
            height: 44,
            child: ElevatedButton(
              onPressed: _handleLogin,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Masuk',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // ======================================================
          // REGISTER
          // ======================================================

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Tidak punya akun? ',
                style: TextStyle(fontSize: 12),
              ),
              TextButton(
                onPressed: widget.onRegisterTap,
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
