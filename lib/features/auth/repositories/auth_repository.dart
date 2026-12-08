import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import '../models/auth_model.dart';

abstract class AuthRepository {
  Future<AuthUser> login({
    required String email,
    required String password,
    bool rememberMe = false,
  });

  Future<AuthUser> register({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
  });

  Future<AuthUser> fetchMe();

  Future<String> forgotPassword(String email);

  Future<String> verifyResetOtp({
    required String email,
    required String otp,
  });

  Future<String> resetPassword({
    required String resetToken,
    required String newPassword,
    required String confirmPassword,
  });

  Future<void> logout();
}

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository({
    ApiClient? apiClient,
    TokenStorage? tokenStorage,
  })  : _apiClient = apiClient ?? ApiClient(),
        _tokenStorage = tokenStorage ?? TokenStorage();

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    final data = await _apiClient.post(
      '/auth/login',
      requiresAuth: false,
      body: {
        'email': email.trim(),
        'password': password,
        'rememberMe': rememberMe,
      },
    );

    if (data is! Map<String, dynamic>) {
      throw const ApiException('Respons login tidak valid.');
    }

    final token = (data['token'] as String?)?.trim();
    final userMap = data['user'];
    if (token == null || token.isEmpty || userMap is! Map<String, dynamic>) {
      throw const ApiException('Data sesi tidak lengkap dari server.');
    }

    final user = AuthUser.fromJson(userMap);

    // Aplikasi mobile khusus untuk mahasiswa (role user)
    if (user.isAdmin) {
      throw const ApiException(
        'Akun admin menggunakan Web Admin. Silakan masuk melalui Web Admin.',
        statusCode: 403,
      );
    }

    await _tokenStorage.saveSession(token: token, user: user);
    return user;
  }

  @override
  Future<AuthUser> register({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    final data = await _apiClient.post(
      '/auth/register',
      requiresAuth: false,
      body: {
        'fullName': fullName.trim(),
        'email': email.trim(),
        'password': password,
        'confirmPassword': confirmPassword,
      },
    );

    if (data is Map<String, dynamic> &&
        data['user'] is Map<String, dynamic>) {
      return AuthUser.fromJson(data['user'] as Map<String, dynamic>);
    }

    throw const ApiException('Respons registrasi tidak valid.');
  }

  @override
  Future<AuthUser> fetchMe() async {
    final data = await _apiClient.get('/auth/me', requiresAuth: true);
    if (data is Map<String, dynamic> &&
        data['user'] is Map<String, dynamic>) {
      final user = AuthUser.fromJson(data['user'] as Map<String, dynamic>);
      await _tokenStorage.saveUser(user);
      return user;
    }
    throw const ApiException('Data profil pengguna tidak valid.');
  }

  @override
  Future<String> forgotPassword(String email) async {
    await _apiClient.post(
      '/auth/forgot-password',
      requiresAuth: false,
      body: {'email': email.trim()},
    );
    return 'Jika email terdaftar, kode OTP 6 digit telah dikirim ke email Anda';
  }

  @override
  Future<String> verifyResetOtp({
    required String email,
    required String otp,
  }) async {
    final data = await _apiClient.post(
      '/auth/verify-reset-otp',
      requiresAuth: false,
      body: {
        'email': email.trim(),
        'otp': otp.trim(),
      },
    );

    if (data is Map<String, dynamic>) {
      final resetToken = (data['resetToken'] as String?)?.trim();
      if (resetToken != null && resetToken.isNotEmpty) {
        return resetToken;
      }
    }
    throw const ApiException('Token reset kata sandi tidak valid.');
  }

  @override
  Future<String> resetPassword({
    required String resetToken,
    required String newPassword,
    required String confirmPassword,
  }) async {
    await _apiClient.post(
      '/auth/reset-password',
      requiresAuth: false,
      body: {
        'resetToken': resetToken,
        'newPassword': newPassword,
        'confirmPassword': confirmPassword,
      },
    );
    return 'Kata sandi berhasil direset, silakan masuk dengan kata sandi baru';
  }

  @override
  Future<void> logout() async {
    await _tokenStorage.clear();
  }
}

class DummyAuthRepository implements AuthRepository {
  static const String dummyOtp = '123456';
  static const String dummyResetToken = 'dummy-reset-token-32-characters-long';

  AuthUser? _currentUser;

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    final user = AuthUser(
      id: 1,
      fullName: 'Mahasiswa Dummy',
      email: email.trim(),
      role: 'user',
    );
    _currentUser = user;
    return user;
  }

  @override
  Future<AuthUser> register({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    return AuthUser(
      id: 2,
      fullName: fullName.trim(),
      email: email.trim(),
      role: 'user',
    );
  }

  @override
  Future<AuthUser> fetchMe() async {
    return _currentUser ??
        const AuthUser(
          id: 1,
          fullName: 'Mahasiswa Dummy',
          email: 'mahasiswa@invoks.ac.id',
          role: 'user',
        );
  }

  @override
  Future<String> forgotPassword(String email) async {
    return 'Jika email terdaftar, kode OTP 6 digit telah dikirim ke email Anda';
  }

  @override
  Future<String> verifyResetOtp({
    required String email,
    required String otp,
  }) async {
    if (otp.trim() != dummyOtp) {
      throw const ApiException('Kode OTP tidak valid', statusCode: 400);
    }
    return dummyResetToken;
  }

  @override
  Future<String> resetPassword({
    required String resetToken,
    required String newPassword,
    required String confirmPassword,
  }) async {
    return 'Kata sandi berhasil direset, silakan masuk dengan kata sandi baru';
  }

  @override
  Future<void> logout() async {
    _currentUser = null;
  }
}
