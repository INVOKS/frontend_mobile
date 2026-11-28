import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../viewmodels/auth_controller.dart';

class ForgotPw1Form extends StatefulWidget {
  final ValueChanged<String>? onSubmitted;

  const ForgotPw1Form({super.key, this.onSubmitted});

  @override
  State<ForgotPw1Form> createState() => _ForgotPw1FormState();
}

class _ForgotPw1FormState extends State<ForgotPw1Form> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (_formKey.currentState?.validate() ?? false) {
      widget.onSubmitted?.call(_emailController.text.trim());
    }
  }

  OutlineInputBorder get _border => OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
  );

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          TextFormField(
            controller: _emailController,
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
              onPressed: _handleSubmit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Melanjutkan',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
