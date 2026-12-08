import 'package:http/http.dart' as http;

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import '../models/user_profile.dart';

abstract class ProfileRepository {
  Future<UserProfile> fetchProfile();

  Future<UserProfile> updateProfile(Map<String, dynamic> changedFields);

  Future<UserProfile> uploadAvatar({
    required String filename,
    required List<int> bytes,
    String? mimeType,
  });
}

class ApiProfileRepository implements ProfileRepository {
  ApiProfileRepository({
    ApiClient? apiClient,
    TokenStorage? tokenStorage,
  })  : _apiClient = apiClient ?? ApiClient(),
        _tokenStorage = tokenStorage ?? TokenStorage();

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  @override
  Future<UserProfile> fetchProfile() async {
    final data = await _apiClient.get('/profile');
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Data profil dari server tidak valid.');
    }
    final profile = UserProfile.fromJson(data);
    await _tokenStorage.saveUser(profile.toAuthUser());
    return profile;
  }

  @override
  Future<UserProfile> updateProfile(Map<String, dynamic> changedFields) async {
    if (changedFields.isEmpty) {
      throw const ApiException('Tidak ada perubahan data untuk disimpan.');
    }

    final data = await _apiClient.patch('/profile', body: changedFields);
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Respons pembaruan profil tidak valid.');
    }
    final profile = UserProfile.fromJson(data);
    await _tokenStorage.saveUser(profile.toAuthUser());
    return profile;
  }

  @override
  Future<UserProfile> uploadAvatar({
    required String filename,
    required List<int> bytes,
    String? mimeType,
  }) async {
    http.MediaType? contentType;
    if (mimeType != null && mimeType.trim().isNotEmpty) {
      contentType = http.MediaType.parse(mimeType.trim());
    }

    final file = http.MultipartFile.fromBytes(
      'avatar',
      bytes,
      filename: filename,
      contentType: contentType,
    );

    final data = await _apiClient.patchMultipart(
      '/profile/avatar',
      files: [file],
    );
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Respons unggah avatar tidak valid.');
    }
    final profile = UserProfile.fromJson(data);
    await _tokenStorage.saveUser(profile.toAuthUser());
    return profile;
  }
}
