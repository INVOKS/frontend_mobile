import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fe_mobile/core/network/api_client.dart';
import 'package:fe_mobile/core/storage/token_storage.dart';
import 'package:fe_mobile/features/profile/models/user_profile.dart';
import 'package:fe_mobile/features/profile/repositories/profile_repository.dart';
import 'package:fe_mobile/features/profile/viewmodels/profile_controller.dart';

Map<String, dynamic> _sampleProfileJson({
  String? gender = 'female',
  String? dateOfBirth = '2004-05-12',
  String? profileImageUrl = 'https://res.cloudinary.com/demo/avatar.jpg',
  Map<String, dynamic>? building = const {'id': 1, 'name': 'KP'},
}) =>
    {
      'id': 10,
      'role': 'user',
      'fullName': 'Siti Rahma',
      'firstName': 'Siti',
      'lastName': 'Rahma',
      'email': 'siti@student.ub.ac.id',
      'gender': gender,
      'dateOfBirth': dateOfBirth,
      'department': 'Teknologi Informasi',
      'userType': 'student',
      'academicId': '235150700111001',
      'phone': '081234567890',
      'profileImageUrl': profileImageUrl,
      'buildingId': building?['id'],
      'building': building,
      'isActive': true,
    };

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'invoks_token': 'valid-jwt-token',
    });
    ApiClient.globalOnUnauthorized = null;
    ProfileController.clearSessionProfile();
  });

  group('UserProfile JSON Parsing', () {
    test('parses full profile and nullable fields safely', () {
      final full = UserProfile.fromJson(_sampleProfileJson());
      expect(full.id, 10);
      expect(full.name, 'Siti Rahma');
      expect(full.firstName, 'Siti');
      expect(full.lastName, 'Rahma');
      expect(full.email, 'siti@student.ub.ac.id');
      expect(full.gender, 'Perempuan');
      expect(full.birthDate, DateTime(2004, 5, 12));
      expect(full.major, 'Teknologi Informasi');
      expect(full.role, 'Mahasiswa');
      expect(full.identityNumber, '235150700111001');
      expect(full.phone, '081234567890');
      expect(full.avatarPath, 'https://res.cloudinary.com/demo/avatar.jpg');
      expect(full.building?.name, 'KP');

      final nullable = UserProfile.fromJson(
        _sampleProfileJson(
          gender: null,
          dateOfBirth: null,
          profileImageUrl: null,
          building: null,
        ),
      );
      expect(nullable.gender, isNull);
      expect(nullable.birthDate, isNull);
      expect(nullable.avatarPath, isNull);
      expect(nullable.building, isNull);
    });
  });

  group('ProfileController & ApiProfileRepository (MockClient)', () {
    test('loadProfile populates userProfileNotifier and clearSessionProfile resets it',
        () async {
      final mockHttp = MockClient((request) async {
        expect(request.url.path, '/api/profile');
        expect(request.headers['Authorization'], 'Bearer valid-jwt-token');
        return http.Response(
          jsonEncode({'success': true, 'data': _sampleProfileJson()}),
          200,
        );
      });

      final controller = ProfileController(
        repository: ApiProfileRepository(
          apiClient: ApiClient(client: mockHttp, baseUrl: 'http://localhost:5000/api'),
        ),
      );
      addTearDown(controller.dispose);

      await controller.loadProfile();
      expect(userProfileNotifier.value.name, 'Siti Rahma');
      expect(userProfileNotifier.value.email, 'siti@student.ub.ac.id');

      final savedUser = await TokenStorage().getUser();
      expect(savedUser?.fullName, 'Siti Rahma');

      ProfileController.clearSessionProfile();
      expect(userProfileNotifier.value.name, isEmpty);
      expect(userProfileNotifier.value.email, isEmpty);
    });

    test('updateProfile sends only changed fields and maps field errors',
        () async {
      Map<String, dynamic>? sentBody;
      final mockHttp = MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(request.url.path, '/api/profile');
        sentBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Profil berhasil diperbarui',
            'data': {
              ..._sampleProfileJson(),
              'fullName': 'Siti Baru',
              'phone': '089999999999',
            },
          }),
          200,
        );
      });

      final controller = ProfileController(
        repository: ApiProfileRepository(
          apiClient: ApiClient(client: mockHttp, baseUrl: 'http://localhost:5000/api'),
        ),
      );
      addTearDown(controller.dispose);

      final current = UserProfile.fromJson(_sampleProfileJson());
      userProfileNotifier.value = current;

      final changed = controller.buildChangedFields(
        current: current,
        fullName: 'Siti Baru',
        genderUi: 'Perempuan',
        birthDate: DateTime(2004, 5, 12),
        department: 'Teknologi Informasi',
        roleUi: 'Mahasiswa',
        academicId: '235150700111001',
        phone: '089999999999',
      );

      expect(changed, {'fullName': 'Siti Baru', 'phone': '089999999999'});

      final ok = await controller.updateProfile(changed);
      expect(ok, isTrue);
      expect(sentBody, {'fullName': 'Siti Baru', 'phone': '089999999999'});
      expect(userProfileNotifier.value.name, 'Siti Baru');

      // Test validation errors mapping
      final errorMock = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'Validasi data gagal',
            'errors': {'phone': 'Nomor telepon maksimal 30 karakter'},
          }),
          400,
        );
      });
      final errController = ProfileController(
        repository: ApiProfileRepository(
          apiClient: ApiClient(client: errorMock, baseUrl: 'http://localhost:5000/api'),
        ),
      );
      addTearDown(errController.dispose);

      final failOk = await errController.updateProfile({'phone': '123'});
      expect(failOk, isFalse);
      expect(
        errController.fieldErrors['phone'],
        'Nomor telepon maksimal 30 karakter',
      );
    });

    test('uploadAvatar builds multipart request with avatar field, content-type, and 5 MB / format rules',
        () async {
      String? capturedMethod;
      String? capturedContentType;
      String? capturedBodyText;

      final mockHttp = MockClient((request) async {
        capturedMethod = request.method;
        capturedContentType = request.headers['content-type'];
        capturedBodyText = String.fromCharCodes(request.bodyBytes);
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Foto profil berhasil diperbarui',
            'data': _sampleProfileJson(
              profileImageUrl: 'https://res.cloudinary.com/demo/new.jpg',
            ),
          }),
          200,
        );
      });

      final controller = ProfileController(
        repository: ApiProfileRepository(
          apiClient: ApiClient(client: mockHttp, baseUrl: 'http://localhost:5000/api'),
        ),
      );
      addTearDown(controller.dispose);

      // Tolak > 5 MB (5.1 MB)
      final over5MbBytes = List<int>.filled((5.1 * 1024 * 1024).round(), 1);
      final tooLargeOk = await controller.uploadAvatar(
        filename: 'big.jpg',
        bytes: over5MbBytes,
      );
      expect(tooLargeOk, isFalse);
      expect(controller.errorMessage, contains('5 MB'));

      // Tolak ekstensi tidak valid (.pdf dan .gif)
      final badExtPdf = await controller.uploadAvatar(
        filename: 'doc.pdf',
        bytes: [1, 2, 3],
      );
      expect(badExtPdf, isFalse);
      expect(controller.errorMessage, contains('JPG'));

      final badExtGif = await controller.uploadAvatar(
        filename: 'anim.gif',
        bytes: [0x47, 0x49, 0x46, 0x38],
      );
      expect(badExtGif, isFalse);
      expect(controller.errorMessage, contains('JPG'));

      // Terima PNG lowercase dan cek multipart header Content-Type: image/png
      final pngMagic = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00];
      final okPng = await controller.uploadAvatar(
        filename: 'foto.png',
        bytes: pngMagic,
      );
      expect(okPng, isTrue);
      expect(capturedMethod, 'PATCH');
      expect(capturedContentType, contains('multipart/form-data'));
      expect(capturedBodyText, contains('name="avatar"; filename="foto.png"'));
      expect(capturedBodyText, contains('content-type: image/png'));

      // Terima .PNG huruf besar
      final okUpperPng = await controller.uploadAvatar(
        filename: 'FOTO.PNG',
        bytes: pngMagic,
      );
      expect(okUpperPng, isTrue);
      expect(capturedBodyText, contains('filename="FOTO.png"'));
      expect(capturedBodyText, contains('content-type: image/png'));

      // Terima nama blob tanpa ekstensi dengan magic bytes PNG
      final okMagicPng = await controller.uploadAvatar(
        filename: 'blob_upload',
        bytes: pngMagic,
      );
      expect(okMagicPng, isTrue);
      expect(capturedBodyText, contains('filename="blob_upload.png"'));
      expect(capturedBodyText, contains('content-type: image/png'));

      // Terima 4.9 MB
      final bytes49Mb = List<int>.filled((4.9 * 1024 * 1024).round(), 0xFF);
      final ok49Mb = await controller.uploadAvatar(
        filename: 'large.jpg',
        bytes: bytes49Mb,
      );
      expect(ok49Mb, isTrue);
      expect(
        userProfileNotifier.value.avatarPath,
        'https://res.cloudinary.com/demo/new.jpg',
      );
    });

    test('changePassword success and wrong password does NOT trigger global logout',
        () async {
      bool unauthorizedTriggered = false;
      ApiClient.globalOnUnauthorized = () {
        unauthorizedTriggered = true;
      };

      // Case 1: Sukses
      final okHttp = MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(request.url.path, '/api/profile/password');
        return http.Response(
          jsonEncode({'success': true, 'message': 'Kata sandi berhasil diubah'}),
          200,
        );
      });
      final okController = ProfileController(
        repository: ApiProfileRepository(
          apiClient: ApiClient(client: okHttp, baseUrl: 'http://localhost:5000/api'),
        ),
      );
      addTearDown(okController.dispose);

      expect(
        await okController.changePassword(
          currentPassword: 'OldPassword1!',
          newPassword: 'NewPassword1!',
          confirmPassword: 'NewPassword1!',
        ),
        isTrue,
      );

      // Case 2: Salah password lama (baik 400 dari backend maupun 401 tidak memicu logout)
      for (final status in [400, 401]) {
        final errHttp = MockClient((_) async {
          return http.Response(
            jsonEncode({
              'success': false,
              'message': 'Kata sandi saat ini tidak sesuai',
            }),
            status,
          );
        });
        final errController = ProfileController(
          repository: ApiProfileRepository(
            apiClient: ApiClient(client: errHttp, baseUrl: 'http://localhost:5000/api'),
          ),
        );
        addTearDown(errController.dispose);

        final res = await errController.changePassword(
          currentPassword: 'WrongPassword1!',
          newPassword: 'NewPassword1!',
          confirmPassword: 'NewPassword1!',
        );
        expect(res, isFalse);
        expect(errController.errorMessage, 'Kata sandi saat ini tidak sesuai');
        expect(unauthorizedTriggered, isFalse);
      }
    });
  });
}
