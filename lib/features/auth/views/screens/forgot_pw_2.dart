import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../widgets/forgot_pw_2_form.dart';
import '../widgets/forgot_pw_2_header.dart';
import 'forgot_pw_3.dart';

class ForgotPw2Screen extends StatelessWidget {
  final String email;

  const ForgotPw2Screen({super.key, this.email = ''});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 8, top: 8),
                child: IconButton(
                  icon: const Icon(
                    Icons.arrow_back,
                    color: AppColors.primary,
                    size: 26,
                  ),
                  onPressed: () {
                    if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    }
                  },
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const ForgotPw2Header(),
                      const SizedBox(height: 32),
                      ForgotPw2Form(
                        email: email,
                        onVerified: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ForgotPw3Screen(email: email),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
