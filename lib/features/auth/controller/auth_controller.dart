class AuthController {
  static const String dummyOtp = '123456';

  static String? validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Email wajib diisi';
    }

    final emailRegex = RegExp(
      r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
    );

    if (!emailRegex.hasMatch(email)) {
      return 'Format email tidak valid';
    }

    return null;
  }

  static String? validateOtp(String? otp) {
    final value = otp?.trim() ?? '';
    if (value.isEmpty) {
      return 'Kode OTP wajib diisi';
    }
    if (value.length < 6) {
      return 'Masukkan 6 digit kode OTP';
    }
    if (value != dummyOtp) {
      return 'Kode OTP tidak valid';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    final password = value ?? '';

    if (password.isEmpty) {
      return 'Kata sandi wajib diisi';
    }

    if (password.length < 8) {
      return 'Kata sandi minimal 8 karakter';
    }

    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      return 'Gunakan minimal 1 huruf kapital';
    }

    if (!RegExp(r'[a-z]').hasMatch(password)) {
      return 'Gunakan minimal 1 huruf kecil';
    }

    if (!RegExp(r'[0-9]').hasMatch(password)) {
      return 'Gunakan minimal 1 angka';
    }

    if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_+\-=\[\]\\;/`~]').hasMatch(password)) {
      return 'Gunakan minimal 1 karakter khusus';
    }

    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Verifikasi kata sandi wajib diisi';
    }

    if (value != password) {
      return 'Kata sandi tidak sama';
    }

    return null;
  }
}
