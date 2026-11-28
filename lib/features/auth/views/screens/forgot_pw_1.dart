import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../widgets/forgot_pw_1_form.dart';
import '../widgets/forgot_pw_1_header.dart';
import 'forgot_pw_2.dart';

class ForgotPw1Screen extends StatelessWidget {
  const ForgotPw1Screen({super.key});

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
                      const ForgotPw1Header(),
                      const SizedBox(height: 32),
                      ForgotPw1Form(
                        onSubmitted: (email) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ForgotPw2Screen(email: email),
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
