import 'package:flutter/material.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/constants/app_colors.dart';

class ForgotPw3Header extends StatelessWidget {
  const ForgotPw3Header({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Image.asset(AppAssets.logo, height: 150),
        const SizedBox(height: 24),
        const Text(
          'Setel Ulang Kata Sandi',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Gunakan kombinasi angka, huruf kapital,\nhuruf kecil, & karakter khusus',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black87, fontSize: 13, height: 1.3),
        ),
      ],
    );
  }
}
