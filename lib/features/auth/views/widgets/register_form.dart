
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

class RegisterForm extends StatefulWidget {
  final VoidCallback? onLoginTap;
  final VoidCallback? onRegisterSuccess;

  const RegisterForm({
    super.key,
    this.onLoginTap,
    this.onRegisterSuccess,
  });

  @override
  State<RegisterForm> createState() => _RegisterFormState();
}

class _RegisterFormState extends State<RegisterForm> {
  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  // Regex validasi email
  final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // Menampilkan pesan error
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
  // VALIDASI REGISTER
  // ============================================================

  void _handleRegister() {
    final email = _emailController.text.trim();
    final name = _nameController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    // 1. Validasi email kosong
    if (email.isEmpty) {
      _showError('Silakan masukkan email.');
      return;
    }

    // 2. Validasi format email
    if (!_emailRegex.hasMatch(email)) {
      _showError(
        'Format email tidak valid. Contoh: nama@gmail.com',
      );
      return;
    }

    // 3. Validasi nama kosong
    if (name.isEmpty) {
      _showError('Silakan masukkan nama lengkap.');
      return;
    }

    // 4. Validasi password kosong
    if (password.isEmpty) {
      _showError('Silakan masukkan kata sandi.');
      return;
    }

    // 5. Validasi minimal password
    if (password.length < 8) {
      _showError('Kata sandi minimal terdiri dari 8 karakter.');
      return;
    }

    // 6. Validasi konfirmasi password kosong
    if (confirmPassword.isEmpty) {
      _showError('Silakan verifikasi kata sandi.');
      return;
    }

    // 7. Validasi kecocokan password
    if (password != confirmPassword) {
      _showError('Konfirmasi kata sandi tidak cocok.');
      return;
    }

    // Semua validasi berhasil
    widget.onRegisterSuccess?.call();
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
          // NAMA
          // ======================================================

          TextField(
            controller: _nameController,
            keyboardType: TextInputType.name,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              hintText: 'Masukkan nama',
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
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              hintText: 'Masukkan kata sandi',
              hintStyle: const TextStyle(color: AppColors.hint),
              border: _border,
              enabledBorder: _border,
              focusedBorder: _border,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
              ),
            ),
          ),

          const SizedBox(height: 16),

          // ======================================================
          // KONFIRMASI PASSWORD
          // ======================================================

          TextField(
            controller: _confirmPasswordController,
            obscureText: _obscureConfirm,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _handleRegister(),
            decoration: InputDecoration(
              hintText: 'Verifikasi kata sandi',
              hintStyle: const TextStyle(color: AppColors.hint),
              border: _border,
              enabledBorder: _border,
              focusedBorder: _border,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () {
                  setState(() {
                    _obscureConfirm = !_obscureConfirm;
                  });
                },
              ),
            ),
          ),

          const SizedBox(height: 24),

          // ======================================================
          // TOMBOL DAFTAR
          // ======================================================

          SizedBox(
            width: 140,
            height: 44,
            child: ElevatedButton(
              onPressed: _handleRegister,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.primary,
                disabledForegroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Daftar',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // ======================================================
          // LINK KE LOGIN
          // ======================================================

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Sudah punya akun? ',
                style: TextStyle(fontSize: 12),
              ),
              TextButton(
                onPressed: widget.onLoginTap,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 0),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Masuk',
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
