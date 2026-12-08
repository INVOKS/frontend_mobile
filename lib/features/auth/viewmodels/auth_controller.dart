import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/auth_model.dart';
import '../repositories/auth_repository.dart';

enum AuthActionState { idle, loading, success, error }

class AuthController extends ChangeNotifier {
  AuthController({AuthRepository? repository})
      : _repository = repository ?? ApiAuthRepository();

  static const String dummyOtp = '123456';

  final AuthRepository _repository;

  AuthActionState _state = AuthActionState.idle;
  AuthActionState get state => _state;

  bool get isLoading => _state == AuthActionState.loading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Map<String, String> _fieldErrors = const {};
  Map<String, String> get fieldErrors => Map.unmodifiable(_fieldErrors);

  AuthUser? _currentUser;
  AuthUser? get currentUser => _currentUser;

  String? _resetEmail;
  String? get resetEmail => _resetEmail;

  String? _resetToken;
  String? get resetToken => _resetToken;

  bool _disposed = false;

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void clearErrors() {
    _errorMessage = null;
    _fieldErrors = const {};
    if (_state == AuthActionState.error) {
      _state = AuthActionState.idle;
    }
    _safeNotify();
  }

  Future<bool> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    if (isLoading) return false;
    _setLoading();

    try {
      _currentUser = await _repository.login(
        email: email,
        password: password,
        rememberMe: rememberMe,
      );
      _state = AuthActionState.success;
      _safeNotify();
      return true;
    } on ApiException catch (e) {
      _setError(e);
      return false;
    } catch (_) {
      _setGenericError('Gagal masuk. Silakan coba lagi.');
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    if (isLoading) return false;
    _setLoading();

    try {
      await _repository.register(
        fullName: fullName,
        email: email,
        password: password,
        confirmPassword: confirmPassword,
      );
      _state = AuthActionState.success;
      _safeNotify();
      return true;
    } on ApiException catch (e) {
      _setError(e);
      return false;
    } catch (_) {
      _setGenericError('Gagal mendaftar. Silakan coba lagi.');
      return false;
    }
  }

  Future<bool> requestPasswordReset(String email) async {
    if (isLoading) return false;
    _setLoading();

    try {
      final normalized = email.trim();
      await _repository.forgotPassword(normalized);
      _resetEmail = normalized;
      _resetToken = null;
      _state = AuthActionState.success;
      _safeNotify();
      return true;
    } on ApiException catch (e) {
      _setError(e);
      return false;
    } catch (_) {
      _setGenericError('Gagal mengirim permintaan reset kata sandi.');
      return false;
    }
  }

  Future<String?> verifyOtp({
    String? email,
    required String otp,
  }) async {
    if (isLoading) return null;
    final targetEmail = (email ?? _resetEmail ?? '').trim();
    _setLoading();

    try {
      final token = await _repository.verifyResetOtp(
        email: targetEmail,
        otp: otp,
      );
      _resetEmail = targetEmail;
      _resetToken = token;
      _state = AuthActionState.success;
      _safeNotify();
      return token;
    } on ApiException catch (e) {
      _setError(e);
      return null;
    } catch (_) {
      _setGenericError('Gagal memverifikasi OTP. Silakan coba lagi.');
      return null;
    }
  }

  Future<bool> submitResetPassword({
    String? resetToken,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (isLoading) return false;
    final token = (resetToken ?? _resetToken ?? '').trim();
    _setLoading();

    try {
      await _repository.resetPassword(
        resetToken: token,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );
      _resetEmail = null;
      _resetToken = null;
      _state = AuthActionState.success;
      _safeNotify();
      return true;
    } on ApiException catch (e) {
      _setError(e);
      return false;
    } catch (_) {
      _setGenericError('Gagal menyetel ulang kata sandi.');
      return false;
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    _currentUser = null;
    _resetEmail = null;
    _resetToken = null;
    _state = AuthActionState.idle;
    _errorMessage = null;
    _fieldErrors = const {};
    _safeNotify();
  }

  void _setLoading() {
    _state = AuthActionState.loading;
    _errorMessage = null;
    _fieldErrors = const {};
    _safeNotify();
  }

  void _setError(ApiException e) {
    _state = AuthActionState.error;
    final mapped = <String, String>{};
    if (e.errors != null) {
      for (final entry in e.errors!.entries) {
        if (entry.value != null) {
          mapped[entry.key] = entry.value.toString();
        }
      }
    }
    _fieldErrors = mapped;

    if (e.statusCode == 429) {
      _errorMessage = e.message.isNotEmpty
          ? e.message
          : 'Terlalu banyak permintaan. Silakan tunggu sebentar sebelum mencoba lagi.';
    } else if (mapped.isNotEmpty) {
      _errorMessage = mapped.values.first;
    } else {
      _errorMessage = e.message;
    }
    _safeNotify();
  }

  void _setGenericError(String message) {
    _state = AuthActionState.error;
    _errorMessage = message;
    _fieldErrors = const {};
    _safeNotify();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  // ============================================================
  // STATIC VALIDATORS (dipakai form & unit test)
  // ============================================================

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
