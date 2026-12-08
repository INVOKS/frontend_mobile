import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fe_mobile/core/network/api_client.dart';
import 'package:fe_mobile/core/storage/token_storage.dart';
import 'package:fe_mobile/features/auth/repositories/auth_repository.dart';
import 'package:fe_mobile/features/auth/viewmodels/auth_controller.dart';
import 'package:fe_mobile/features/auth/views/screens/forgot_pw_1.dart';
import 'package:fe_mobile/features/auth/views/screens/forgot_pw_2.dart';
import 'package:fe_mobile/features/auth/views/screens/forgot_pw_3.dart';
import 'package:fe_mobile/features/auth/views/screens/forgot_pw_success.dart';
import 'package:fe_mobile/features/auth/views/screens/login_screen.dart';
import 'package:fe_mobile/features/home/views/screens/homepage.dart';
import 'package:fe_mobile/features/profile/models/user_profile.dart';
import 'package:fe_mobile/features/profile/viewmodels/profile_controller.dart';
import 'package:fe_mobile/features/profile/views/screens/profile_page.dart';
import 'package:fe_mobile/main.dart';

import 'fixtures/dummy_repositories.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiClient.globalOnUnauthorized = null;
  });

  group('AuthController Validator Unit Tests', () {
    test(
      'validateEmail rejects empty and invalid emails, accepts valid email',
      () {
        expect(AuthController.validateEmail(''), equals('Email wajib diisi'));
        expect(
          AuthController.validateEmail('   '),
          equals('Email wajib diisi'),
        );
        expect(
          AuthController.validateEmail('invalid-email'),
          equals('Format email tidak valid'),
        );
        expect(
          AuthController.validateEmail('user@'),
          equals('Format email tidak valid'),
        );
        expect(
          AuthController.validateEmail('user@domain'),
          equals('Format email tidak valid'),
        );
        expect(AuthController.validateEmail('user@domain.com'), isNull);
        expect(AuthController.validateEmail('test.user@invoks.ac.id'), isNull);
      },
    );

    test('validatePassword requirements and test cases from README', () {
      expect(
        AuthController.validatePassword(''),
        equals('Kata sandi wajib diisi'),
      );
      expect(
        AuthController.validatePassword('Pass1!'),
        equals('Kata sandi minimal 8 karakter'),
      );
      expect(AuthController.validatePassword('password'), isNotNull);
      expect(AuthController.validatePassword('Password'), isNotNull);
      expect(AuthController.validatePassword('Password1'), isNotNull);
      expect(AuthController.validatePassword('12345678'), isNotNull);
      expect(
        AuthController.validatePassword('PASSWORD1!'),
        equals('Gunakan minimal 1 huruf kecil'),
      );
      expect(
        AuthController.validatePassword('password1!'),
        equals('Gunakan minimal 1 huruf kapital'),
      );

      expect(AuthController.validatePassword('Password1!'), isNull);
      expect(AuthController.validatePassword('Invoks2026@'), isNull);
      expect(AuthController.validatePassword('KataSandi123#'), isNull);
    });

    test('validateConfirmPassword tests', () {
      expect(
        AuthController.validateConfirmPassword('', 'Password1!'),
        equals('Verifikasi kata sandi wajib diisi'),
      );
      expect(
        AuthController.validateConfirmPassword('Different1!', 'Password1!'),
        equals('Kata sandi tidak sama'),
      );
      expect(
        AuthController.validateConfirmPassword('Password1!', 'Password1!'),
        isNull,
      );
    });

    test('validateOtp tests', () {
      expect(AuthController.validateOtp(''), equals('Kode OTP wajib diisi'));
      expect(
        AuthController.validateOtp('123'),
        equals('Masukkan 6 digit kode OTP'),
      );
      expect(
        AuthController.validateOtp('654321'),
        equals('Kode OTP tidak valid'),
      );
      expect(AuthController.validateOtp('123456'), isNull);
    });
  });

  group('Auth API Integration Tests (MockClient)', () {
    test('login success saves token to invoks_token and user to invoks_user',
        () async {
      final mockHttp = MockClient((request) async {
        expect(request.url.path, '/api/auth/login');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['email'], 'mhs@student.ub.ac.id');
        expect(body['rememberMe'], isTrue);

        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Login berhasil',
            'data': {
              'token': 'jwt-token-abc',
              'user': {
                'id': 7,
                'fullName': 'Budi Mahasiswa',
                'email': 'mhs@student.ub.ac.id',
                'role': 'user',
                'isActive': true,
              },
            },
          }),
          200,
        );
      });

      final storage = TokenStorage();
      final repo = ApiAuthRepository(
        apiClient: ApiClient(client: mockHttp, baseUrl: 'http://localhost:5000/api'),
        tokenStorage: storage,
      );
      final controller = AuthController(repository: repo);

      final ok = await controller.login(
        email: 'mhs@student.ub.ac.id',
        password: 'Password1!',
        rememberMe: true,
      );

      expect(ok, isTrue);
      expect(await storage.getToken(), 'jwt-token-abc');
      final savedUser = await storage.getUser();
      expect(savedUser?.fullName, 'Budi Mahasiswa');
      expect(savedUser?.role, 'user');
    });

    test('login 401 and 403 show backend message, do not save token or trigger onUnauthorized',
        () async {
      bool unauthorizedTriggered = false;

      for (final status in [401, 403]) {
        final expectedMessage = status == 401
            ? 'Email atau password salah'
            : 'Akun Anda dinonaktifkan. Silakan hubungi administrator';

        final mockHttp = MockClient((_) async {
          return http.Response(
            jsonEncode({'success': false, 'message': expectedMessage}),
            status,
          );
        });

        final storage = TokenStorage();
        final repo = ApiAuthRepository(
          apiClient: ApiClient(
            client: mockHttp,
            baseUrl: 'http://localhost:5000/api',
            onUnauthorized: () {
              unauthorizedTriggered = true;
            },
          ),
          tokenStorage: storage,
        );
        final controller = AuthController(repository: repo);

        final ok = await controller.login(
          email: 'mhs@student.ub.ac.id',
          password: 'wrong',
        );

        expect(ok, isFalse);
        expect(controller.errorMessage, expectedMessage);
        expect(await storage.getToken(), isNull);
        expect(unauthorizedTriggered, isFalse);
      }
    });

    test('login with role admin rejects without saving session', () async {
      final mockHttp = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Login berhasil',
            'data': {
              'token': 'admin-jwt-should-not-save',
              'user': {
                'id': 1,
                'fullName': 'Admin INVOKS',
                'email': 'admin@invoks.com',
                'role': 'admin',
                'isActive': true,
              },
            },
          }),
          200,
        );
      });

      final storage = TokenStorage();
      final repo = ApiAuthRepository(
        apiClient: ApiClient(client: mockHttp, baseUrl: 'http://localhost:5000/api'),
        tokenStorage: storage,
      );
      final controller = AuthController(repository: repo);

      final ok = await controller.login(
        email: 'admin@invoks.com',
        password: 'Password1!',
      );

      expect(ok, isFalse);
      expect(controller.errorMessage, contains('Web Admin'));
      expect(await storage.getToken(), isNull);
      expect(await storage.getUser(), isNull);
    });

    test('register maps per-field validation errors from backend', () async {
      final mockHttp = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'Validasi data gagal',
            'errors': {
              'email': 'Format email tidak valid',
              'fullName': 'Nama lengkap minimal 3 karakter',
            },
          }),
          400,
        );
      });

      final controller = AuthController(
        repository: ApiAuthRepository(
          apiClient: ApiClient(client: mockHttp, baseUrl: 'http://localhost:5000/api'),
        ),
      );

      final ok = await controller.register(
        fullName: 'AB',
        email: 'bad',
        password: 'Password1!',
        confirmPassword: 'Password1!',
      );

      expect(ok, isFalse);
      expect(controller.fieldErrors['email'], 'Format email tidak valid');
      expect(
        controller.fieldErrors['fullName'],
        'Nama lengkap minimal 3 karakter',
      );
    });

    test('forgot password 3-step flow and 429 cooldown handling', () async {
      int step = 0;
      final mockHttp = MockClient((request) async {
        if (request.url.path.endsWith('/forgot-password')) {
          step++;
          if (step == 2) {
            return http.Response(
              jsonEncode({
                'success': false,
                'message': 'Silakan tunggu sebelum meminta kode OTP baru',
              }),
              429,
            );
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'message':
                  'Jika email terdaftar, kode OTP 6 digit telah dikirim ke email Anda',
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/verify-reset-otp')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Kode OTP berhasil diverifikasi',
              'data': {'resetToken': 'reset-token-32-chars-minimum-valid'},
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/reset-password')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Kata sandi berhasil direset',
            }),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });

      final controller = AuthController(
        repository: ApiAuthRepository(
          apiClient: ApiClient(client: mockHttp, baseUrl: 'http://localhost:5000/api'),
        ),
      );

      expect(await controller.requestPasswordReset('mhs@ub.ac.id'), isTrue);
      // Cooldown 429
      expect(await controller.requestPasswordReset('mhs@ub.ac.id'), isFalse);
      expect(controller.errorMessage, contains('tunggu'));

      final resetToken = await controller.verifyOtp(otp: '123456');
      expect(resetToken, 'reset-token-32-chars-minimum-valid');

      final resetOk = await controller.submitResetPassword(
        newPassword: 'NewPassword1!',
        confirmPassword: 'NewPassword1!',
      );
      expect(resetOk, isTrue);
    });

    test('logout clears token and user data from storage', () async {
      SharedPreferences.setMockInitialValues({
        'invoks_token': 'some-jwt',
        'invoks_user': '{"id":1,"fullName":"A","email":"a@b.com","role":"user"}',
      });
      final storage = TokenStorage();
      final controller = AuthController(
        repository: ApiAuthRepository(tokenStorage: storage),
      );

      await controller.logout();
      expect(await storage.getToken(), isNull);
      expect(await storage.getUser(), isNull);
    });
  });

  group('Auto-login AuthGateScreen Tests', () {
    testWidgets('valid token navigates to HomeScreen', (tester) async {
      SharedPreferences.setMockInitialValues({'invoks_token': 'valid-jwt'});
      final mockHttp = MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer valid-jwt');
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': {
              'user': {
                'id': 3,
                'fullName': 'Mhs',
                'email': 'mhs@ub.ac.id',
                'role': 'user',
              },
            },
          }),
          200,
        );
      });

      final storage = TokenStorage();
      final repo = ApiAuthRepository(
        apiClient: ApiClient(client: mockHttp, baseUrl: 'http://localhost:5000/api'),
        tokenStorage: storage,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AuthGateScreen(tokenStorage: storage, authRepository: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('/me 401 clears session and opens LoginScreen', (tester) async {
      SharedPreferences.setMockInitialValues({'invoks_token': 'expired-jwt'});
      final mockHttp = MockClient((_) async {
        return http.Response(
          jsonEncode({'success': false, 'message': 'Token kedaluwarsa'}),
          401,
        );
      });

      final storage = TokenStorage();
      final repo = ApiAuthRepository(
        apiClient: ApiClient(client: mockHttp, baseUrl: 'http://localhost:5000/api'),
        tokenStorage: storage,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AuthGateScreen(tokenStorage: storage, authRepository: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(await storage.getToken(), isNull);
    });

    testWidgets('network error keeps session and opens HomeScreen',
        (tester) async {
      SharedPreferences.setMockInitialValues({'invoks_token': 'valid-jwt'});
      final mockHttp = MockClient((_) async {
        throw const SocketException('Offline');
      });

      final storage = TokenStorage();
      final repo = ApiAuthRepository(
        apiClient: ApiClient(client: mockHttp, baseUrl: 'http://localhost:5000/api'),
        tokenStorage: storage,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AuthGateScreen(tokenStorage: storage, authRepository: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(await storage.getToken(), 'valid-jwt');
    });
  });

  group('Forgot Password Widget & Navigation Flow Tests', () {
    testWidgets(
      'Login screen navigates to ForgotPw1Screen on Lupa kata sandi tap',
      (tester) async {
        await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

        final forgotPwLink = find.text('Lupa kata sandi');
        expect(forgotPwLink, findsOneWidget);

        await tester.tap(forgotPwLink);
        await tester.pumpAndSettle();

        expect(find.byType(ForgotPw1Screen), findsOneWidget);
        expect(find.text('Lupa Kata Sandi?'), findsOneWidget);
      },
    );

    testWidgets(
      'Profile screen opens ForgotPw1Screen with prefilled read-only email on Ubah password tap',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        userProfileNotifier.value = const UserProfile(
          name: 'Siti Rahma',
          email: 'siti@student.ub.ac.id',
        );
        addTearDown(ProfileController.clearSessionProfile);

        await tester.pumpWidget(
          const MaterialApp(home: ProfileScreen(skipInitialLoad: true)),
        );

        final changePwTile = find.text('Ubah password');
        expect(changePwTile, findsOneWidget);
        await tester.ensureVisible(changePwTile);

        await tester.tap(changePwTile);
        await tester.pumpAndSettle();

        expect(find.byType(ForgotPw1Screen), findsOneWidget);
        expect(find.text('Ubah Password'), findsNothing);

        final editable = tester.widget<EditableText>(find.byType(EditableText));
        expect(editable.controller.text, 'siti@student.ub.ac.id');
        expect(editable.readOnly, isTrue);

        // Input manual tidak mengubah email read-only
        await tester.enterText(find.byType(TextFormField), 'other@ub.ac.id');
        await tester.pump();
        expect(editable.controller.text, 'siti@student.ub.ac.id');
      },
    );

    testWidgets(
      'Profile password reset flow completes and returns to Profile keeping active session',
      (tester) async {
        SharedPreferences.setMockInitialValues({'invoks_token': 'active-jwt'});
        final controller = AuthController(repository: DummyAuthRepository());

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        settings: const RouteSettings(
                          name: forgotPasswordFlowRouteName,
                        ),
                        builder: (_) => ForgotPw1Screen(
                          controller: controller,
                          prefilledEmail: 'siti@student.ub.ac.id',
                          returnToProfile: true,
                        ),
                      ),
                    );
                  },
                  child: const Text('Buka Ubah Password'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Ubah Password'));
        await tester.pumpAndSettle();

        expect(find.byType(ForgotPw1Screen), findsOneWidget);
        await tester.tap(find.text('Melanjutkan'));
        await tester.pumpAndSettle();

        expect(find.byType(ForgotPw2Screen), findsOneWidget);
        final otpFields = find.byType(TextField);
        for (int i = 0; i < 6; i++) {
          await tester.enterText(otpFields.at(i), '${i + 1}');
        }
        await tester.tap(find.text('Verifikasi OTP'));
        await tester.pumpAndSettle();

        expect(find.byType(ForgotPw3Screen), findsOneWidget);
        final pwFields = find.byType(TextFormField);
        await tester.enterText(pwFields.at(0), 'Invoks2026@');
        await tester.enterText(pwFields.at(1), 'Invoks2026@');
        await tester.tap(find.text('Setel Ulang'));
        await tester.pumpAndSettle();

        expect(find.byType(ForgotPwSuccessScreen), findsOneWidget);
        expect(find.text('Kembali ke Profil'), findsOneWidget);
        expect(find.text('Pergi Ke Masuk'), findsNothing);

        await tester.tap(find.text('Kembali ke Profil'));
        await tester.pumpAndSettle();

        expect(find.text('Buka Ubah Password'), findsOneWidget);
        expect(find.byType(ForgotPwSuccessScreen), findsNothing);
        expect(find.byType(ForgotPw1Screen), findsNothing);
        expect(await TokenStorage().getToken(), 'active-jwt');
      },
    );

    testWidgets(
      'ForgotPw1Screen validates email input and navigates to ForgotPw2Screen',
      (tester) async {
        final controller = AuthController(repository: DummyAuthRepository());
        await tester.pumpWidget(
          MaterialApp(home: ForgotPw1Screen(controller: controller)),
        );

        expect(find.text('Lupa Kata Sandi?'), findsOneWidget);
        expect(
          find.text(
            'Jangan khawatir, kami akan mengirimkan email\nkepada anda untuk mengatur ulang kata sandi',
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Melanjutkan'));
        await tester.pumpAndSettle();
        expect(find.text('Email wajib diisi'), findsOneWidget);

        await tester.enterText(find.byType(TextFormField), 'notanemail');
        await tester.tap(find.text('Melanjutkan'));
        await tester.pumpAndSettle();
        expect(find.text('Format email tidak valid'), findsOneWidget);

        await tester.enterText(
          find.byType(TextFormField),
          'mahasiswa@invoks.ac.id',
        );
        await tester.tap(find.text('Melanjutkan'));
        await tester.pumpAndSettle();

        expect(find.byType(ForgotPw2Screen), findsOneWidget);
        expect(find.text('Cek Email Anda'), findsOneWidget);
      },
    );

    testWidgets('ForgotPw2Screen handles OTP verification and countdown', (
      tester,
    ) async {
      final controller = AuthController(repository: DummyAuthRepository());
      await tester.pumpWidget(
        MaterialApp(
          home: ForgotPw2Screen(
            email: 'mahasiswa@invoks.ac.id',
            controller: controller,
          ),
        ),
      );

      expect(find.text('Cek Email Anda'), findsOneWidget);
      expect(
        find.text('Kami baru saja mengirim OTP ke email anda'),
        findsOneWidget,
      );
      expect(find.byType(TextFormField), findsNWidgets(6));
      expect(find.text('30 detik'), findsOneWidget);

      await tester.tap(find.text('Verifikasi OTP'));
      await tester.pumpAndSettle();
      expect(find.text('Silakan masukkan 6 digit kode OTP'), findsWidgets);

      final textFields = find.byType(TextFormField);
      final wrongDigits = ['9', '9', '9', '9', '9', '9'];
      for (int i = 0; i < 6; i++) {
        await tester.enterText(textFields.at(i), wrongDigits[i]);
      }
      await tester.tap(find.text('Verifikasi OTP'));
      await tester.pumpAndSettle();
      expect(find.text('Kode OTP tidak valid'), findsWidgets);

      final correctDigits = ['1', '2', '3', '4', '5', '6'];
      for (int i = 0; i < 6; i++) {
        await tester.enterText(textFields.at(i), correctDigits[i]);
      }
      await tester.tap(find.text('Verifikasi OTP'));
      await tester.pumpAndSettle();

      expect(find.byType(ForgotPw3Screen), findsOneWidget);
      expect(find.text('Setel Ulang Kata Sandi'), findsOneWidget);
    });

    testWidgets(
      'ForgotPw3Screen validates password requirements and navigates to success',
      (tester) async {
        final controller = AuthController(repository: DummyAuthRepository());
        await tester.pumpWidget(
          MaterialApp(
            home: ForgotPw3Screen(
              email: 'mahasiswa@invoks.ac.id',
              resetToken: DummyAuthRepository.dummyResetToken,
              controller: controller,
            ),
          ),
        );

        expect(find.text('Setel Ulang Kata Sandi'), findsOneWidget);
        expect(
          find.text(
            'Gunakan kombinasi angka, huruf kapital,\nhuruf kecil, & karakter khusus',
          ),
          findsOneWidget,
        );

        final fields = find.byType(TextFormField);
        expect(fields, findsNWidgets(2));

        await tester.tap(find.text('Setel Ulang'));
        await tester.pumpAndSettle();
        expect(find.text('Kata sandi wajib diisi'), findsOneWidget);

        await tester.enterText(fields.at(0), 'password');
        await tester.enterText(fields.at(1), 'password');
        await tester.tap(find.text('Setel Ulang'));
        await tester.pumpAndSettle();
        expect(find.text('Gunakan minimal 1 huruf kapital'), findsOneWidget);

        await tester.enterText(fields.at(0), 'Password1!');
        await tester.enterText(fields.at(1), 'DifferentPassword1!');
        await tester.tap(find.text('Setel Ulang'));
        await tester.pumpAndSettle();
        expect(find.text('Kata sandi tidak sama'), findsOneWidget);

        await tester.enterText(fields.at(0), 'Invoks2026@');
        await tester.enterText(fields.at(1), 'Invoks2026@');
        await tester.tap(find.text('Setel Ulang'));
        await tester.pumpAndSettle();

        expect(find.byType(ForgotPwSuccessScreen), findsOneWidget);
        expect(find.text('Ubah Kata Sandi\nBerhasil!'), findsOneWidget);
        expect(find.text('Anda dapat masuk ke akun Anda'), findsOneWidget);
      },
    );

    testWidgets(
      'ForgotPwSuccessScreen navigates back to LoginScreen and clears stack',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(home: ForgotPwSuccessScreen()),
        );

        expect(find.text('Ubah Kata Sandi\nBerhasil!'), findsOneWidget);
        expect(find.text('Pergi Ke Masuk'), findsOneWidget);

        await tester.tap(find.text('Pergi Ke Masuk'));
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
      },
    );
  });
}
