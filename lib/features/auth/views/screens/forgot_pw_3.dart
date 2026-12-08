import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../viewmodels/auth_controller.dart';
import '../widgets/forgot_pw_3_form.dart';
import '../widgets/forgot_pw_3_header.dart';
import 'forgot_pw_1.dart' show forgotPasswordFlowRouteName;
import 'forgot_pw_success.dart';

class ForgotPw3Screen extends StatelessWidget {
  final String email;
  final String resetToken;
  final AuthController? controller;
  final bool returnToProfile;

  const ForgotPw3Screen({
    super.key,
    this.email = '',
    this.resetToken = '',
    this.controller,
    this.returnToProfile = false,
  });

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
                      const ForgotPw3Header(),
                      const SizedBox(height: 32),
                      ForgotPw3Form(
                        resetToken: resetToken,
                        controller: controller,
                        onSuccess: () {
                          if (returnToProfile) {
                            Navigator.of(context).pushAndRemoveUntil(
                              MaterialPageRoute(
                                builder: (_) => const ForgotPwSuccessScreen(
                                  returnToProfile: true,
                                ),
                              ),
                              (route) =>
                                  route.isFirst ||
                                  route.settings.name !=
                                      forgotPasswordFlowRouteName,
                            );
                            return;
                          }
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ForgotPwSuccessScreen(),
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
