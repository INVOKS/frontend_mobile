import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../viewmodels/auth_controller.dart';

class ForgotPw1Form extends StatefulWidget {
  final ValueChanged<String>? onSubmitted;
  final AuthController? controller;
  final String? prefilledEmail;
  final bool readOnlyEmail;

  const ForgotPw1Form({
    super.key,
    this.onSubmitted,
    this.controller,
    this.prefilledEmail,
    this.readOnlyEmail = false,
  });

  @override
  State<ForgotPw1Form> createState() => _ForgotPw1FormState();
}

class _ForgotPw1FormState extends State<ForgotPw1Form> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  late final AuthController _authController;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _authController = widget.controller ?? AuthController();
    _authController.addListener(_onAuthChanged);
    final initialEmail = widget.prefilledEmail?.trim();
    if (initialEmail != null && initialEmail.isNotEmpty) {
      _emailController.text = initialEmail;
    }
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
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_authController.isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final email = _emailController.text.trim();
    final ok = await _authController.requestPasswordReset(email);
    if (!mounted) return;

    if (!ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              _authController.errorMessage ??
                  'Gagal mengirim permintaan reset kata sandi.',
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      return;
    }

    widget.onSubmitted?.call(email);
  }

  OutlineInputBorder get _border => OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
      );

  @override
  Widget build(BuildContext context) {
    final isLoading = _authController.isLoading;

    return Form(
      key: _formKey,
      child: Column(
        children: [
          TextFormField(
            controller: _emailController,
            enabled: !isLoading,
            readOnly: widget.readOnlyEmail,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _handleSubmit(),
            validator: AuthController.validateEmail,
            decoration: InputDecoration(
              hintText: 'Masukkan email',
              hintStyle: const TextStyle(color: AppColors.hint),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: _border,
              enabledBorder: _border,
              focusedBorder: _border.copyWith(
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
              errorBorder: _border.copyWith(
                borderSide: const BorderSide(color: Colors.red),
              ),
              focusedErrorBorder: _border.copyWith(
                borderSide: const BorderSide(color: Colors.red, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: 150,
            height: 44,
            child: ElevatedButton(
              onPressed: isLoading ? null : _handleSubmit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor:
                    AppColors.primary.withValues(alpha: 0.65),
                disabledForegroundColor: Colors.white,
                elevation: 0,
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
                      'Melanjutkan',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
