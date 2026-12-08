import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../viewmodels/auth_controller.dart';

class ForgotPw2Form extends StatefulWidget {
  final String email;
  final VoidCallback? onVerified;
  final ValueChanged<String>? onVerifiedWithToken;
  final AuthController? controller;

  const ForgotPw2Form({
    super.key,
    this.email = '',
    this.onVerified,
    this.onVerifiedWithToken,
    this.controller,
  });

  @override
  State<ForgotPw2Form> createState() => _ForgotPw2FormState();
}

class _ForgotPw2FormState extends State<ForgotPw2Form> {
  static const int _otpLength = 6;
  static const int _initialCountdown = 30;

  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;
  late final AuthController _authController;
  late final bool _ownsController;

  Timer? _timer;
  int _secondsRemaining = _initialCountdown;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _authController = widget.controller ?? AuthController();
    _authController.addListener(_onAuthChanged);
    _controllers = List.generate(_otpLength, (_) => TextEditingController());
    _focusNodes = List.generate(_otpLength, (_) => FocusNode());
    _startCountdown();
  }

  void _onAuthChanged() {
    if (mounted) setState(() {});
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() {
      _secondsRemaining = _initialCountdown;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _handleResend() async {
    if (_secondsRemaining > 0 || _authController.isLoading) return;

    final ok = await _authController.requestPasswordReset(widget.email);
    if (!mounted) return;

    if (!ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              _authController.errorMessage ??
                  'Silakan tunggu sebelum meminta kode OTP baru.',
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      return;
    }

    for (final controller in _controllers) {
      controller.clear();
    }
    setState(() {
      _errorMessage = null;
    });
    _focusNodes[0].requestFocus();
    _startCountdown();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Kode OTP baru telah dikirim'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleVerify() async {
    if (_authController.isLoading) return;

    final otp = _controllers.map((c) => c.text.trim()).join();

    if (otp.length < _otpLength) {
      setState(() {
        _errorMessage = 'Silakan masukkan 6 digit kode OTP';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan masukkan 6 digit kode OTP'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final resetToken = await _authController.verifyOtp(
      email: widget.email,
      otp: otp,
    );
    if (!mounted) return;

    if (resetToken == null) {
      final errMsg = _authController.errorMessage ?? 'Kode OTP tidak valid';
      setState(() {
        _errorMessage = errMsg;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errMsg),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() {
      _errorMessage = null;
    });
    widget.onVerifiedWithToken?.call(resetToken);
    widget.onVerified?.call();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _authController.removeListener(_onAuthChanged);
    if (_ownsController) {
      _authController.dispose();
    }
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  Widget _buildOtpBox(int index) {
    final isLoading = _authController.isLoading;

    return SizedBox(
      width: 44,
      height: 52,
      child: Focus(
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.backspace &&
              _controllers[index].text.isEmpty &&
              index > 0) {
            _focusNodes[index - 1].requestFocus();
            _controllers[index - 1].clear();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: TextFormField(
          controller: _controllers[index],
          focusNode: _focusNodes[index],
          enabled: !isLoading,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(1),
          ],
          onChanged: (value) {
            setState(() {
              _errorMessage = null;
            });
            if (value.isNotEmpty) {
              if (index < _otpLength - 1) {
                _focusNodes[index + 1].requestFocus();
              } else {
                _focusNodes[index].unfocus();
              }
            }
          },
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: _errorMessage != null
                    ? Colors.red
                    : const Color(0xFFD1D5DB),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: _errorMessage != null
                    ? Colors.red
                    : const Color(0xFFD1D5DB),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: _errorMessage != null ? Colors.red : AppColors.primary,
                width: 1.5,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = _authController.isLoading;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(_otpLength, (index) => _buildOtpBox(index)),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 12),
          Text(
            _errorMessage!,
            style: const TextStyle(
              color: Colors.red,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 20),
        Text(
          '$_secondsRemaining detik',
          style: const TextStyle(
            color: Colors.black54,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Tidak mendapatkan kode? ',
              style: TextStyle(fontSize: 13, color: Colors.black87),
            ),
            TextButton(
              onPressed:
                  (_secondsRemaining == 0 && !isLoading) ? _handleResend : null,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 0),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Kirim ulang',
                style: TextStyle(
                  color: (_secondsRemaining == 0 && !isLoading)
                      ? AppColors.link
                      : const Color(0xFF9CA3AF),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: 165,
          height: 44,
          child: ElevatedButton(
            onPressed: isLoading ? null : _handleVerify,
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
                    'Verifikasi OTP',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
          ),
        ),
      ],
    );
  }
}
