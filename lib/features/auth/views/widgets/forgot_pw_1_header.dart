import 'package:flutter/material.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/constants/app_colors.dart';

class ForgotPw1Header extends StatelessWidget {
  const ForgotPw1Header({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Image.asset(AppAssets.logo, height: 150),
        const SizedBox(height: 24),
        const Text(
          'Lupa Kata Sandi?',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Jangan khawatir, kami akan mengirimkan email\nkepada anda untuk mengatur ulang kata sandi',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.primary, fontSize: 13, height: 1.3),
        ),
      ],
    );
  }
}
