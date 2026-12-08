import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../viewmodels/auth_controller.dart';
import '../widgets/forgot_pw_1_form.dart';
import '../widgets/forgot_pw_1_header.dart';
import 'forgot_pw_2.dart';

const String forgotPasswordFlowRouteName = '/forgot-password-flow';

class ForgotPw1Screen extends StatefulWidget {
  const ForgotPw1Screen({
    super.key,
    this.controller,
    this.prefilledEmail,
    this.returnToProfile = false,
  });

  final AuthController? controller;
  final String? prefilledEmail;
  final bool returnToProfile;

  @override
  State<ForgotPw1Screen> createState() => _ForgotPw1ScreenState();
}

class _ForgotPw1ScreenState extends State<ForgotPw1Screen> {
  late final AuthController _authController;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _authController = widget.controller ?? AuthController();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _authController.dispose();
    }
    super.dispose();
  }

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
                        controller: _authController,
                        prefilledEmail: widget.prefilledEmail,
                        readOnlyEmail: widget.returnToProfile,
                        onSubmitted: (email) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              settings: widget.returnToProfile
                                  ? const RouteSettings(
                                      name: forgotPasswordFlowRouteName,
                                    )
                                  : null,
                              builder: (_) => ForgotPw2Screen(
                                email: email,
                                controller: _authController,
                                returnToProfile: widget.returnToProfile,
                              ),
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
