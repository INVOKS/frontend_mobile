import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fe_mobile/features/auth/viewmodels/auth_controller.dart';
import 'package:fe_mobile/features/auth/views/screens/forgot_pw_1.dart';
import 'package:fe_mobile/features/auth/views/screens/forgot_pw_2.dart';
import 'package:fe_mobile/features/auth/views/screens/forgot_pw_3.dart';
import 'package:fe_mobile/features/auth/views/screens/forgot_pw_success.dart';
import 'package:fe_mobile/features/auth/views/screens/login_screen.dart';
import 'package:fe_mobile/features/profile/views/screens/profile_page.dart';

void main() {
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
      // Must be rejected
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

      // Must be accepted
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
      'Profile screen navigates to ForgotPw1Screen on Ubah password tap',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));

        final changePwTile = find.text('Ubah password');
        expect(changePwTile, findsOneWidget);
        await tester.ensureVisible(changePwTile);

        await tester.tap(changePwTile);
        await tester.pumpAndSettle();

        expect(find.byType(ForgotPw1Screen), findsOneWidget);
        expect(find.text('Lupa Kata Sandi?'), findsOneWidget);
      },
    );

    testWidgets(
      'ForgotPw1Screen validates email input and navigates to ForgotPw2Screen',
      (tester) async {
        await tester.pumpWidget(const MaterialApp(home: ForgotPw1Screen()));

        expect(find.text('Lupa Kata Sandi?'), findsOneWidget);
        expect(
          find.text(
            'Jangan khawatir, kami akan mengirimkan email\nkepada anda untuk mengatur ulang kata sandi',
          ),
          findsOneWidget,
        );

        // Submit empty email
        await tester.tap(find.text('Melanjutkan'));
        await tester.pumpAndSettle();
        expect(find.text('Email wajib diisi'), findsOneWidget);

        // Submit invalid email
        await tester.enterText(find.byType(TextFormField), 'notanemail');
        await tester.tap(find.text('Melanjutkan'));
        await tester.pumpAndSettle();
        expect(find.text('Format email tidak valid'), findsOneWidget);

        // Submit valid email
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
      await tester.pumpWidget(
        const MaterialApp(
          home: ForgotPw2Screen(email: 'mahasiswa@invoks.ac.id'),
        ),
      );

      expect(find.text('Cek Email Anda'), findsOneWidget);
      expect(
        find.text('Kami baru saja mengirim OTP ke email anda'),
        findsOneWidget,
      );
      expect(find.byType(TextFormField), findsNWidgets(6));
      expect(find.text('30 detik'), findsOneWidget);

      // Try verifying with incomplete OTP
      await tester.tap(find.text('Verifikasi OTP'));
      await tester.pumpAndSettle();
      expect(find.text('Silakan masukkan 6 digit kode OTP'), findsWidgets);

      // Enter incorrect OTP
      final textFields = find.byType(TextFormField);
      final wrongDigits = ['9', '9', '9', '9', '9', '9'];
      for (int i = 0; i < 6; i++) {
        await tester.enterText(textFields.at(i), wrongDigits[i]);
      }
      await tester.tap(find.text('Verifikasi OTP'));
      await tester.pumpAndSettle();
      expect(find.text('Kode OTP tidak valid'), findsWidgets);

      // Enter correct dummy OTP: 123456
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
        await tester.pumpWidget(
          const MaterialApp(
            home: ForgotPw3Screen(email: 'mahasiswa@invoks.ac.id'),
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

        // 1. Empty submission
        await tester.tap(find.text('Setel Ulang'));
        await tester.pumpAndSettle();
        expect(find.text('Kata sandi wajib diisi'), findsOneWidget);

        // 2. Simple password missing requirements
        await tester.enterText(fields.at(0), 'password');
        await tester.enterText(fields.at(1), 'password');
        await tester.tap(find.text('Setel Ulang'));
        await tester.pumpAndSettle();
        expect(find.text('Gunakan minimal 1 huruf kapital'), findsOneWidget);

        // 3. Password mismatch
        await tester.enterText(fields.at(0), 'Password1!');
        await tester.enterText(fields.at(1), 'DifferentPassword1!');
        await tester.tap(find.text('Setel Ulang'));
        await tester.pumpAndSettle();
        expect(find.text('Kata sandi tidak sama'), findsOneWidget);

        // 4. Valid password and matching confirmation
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
