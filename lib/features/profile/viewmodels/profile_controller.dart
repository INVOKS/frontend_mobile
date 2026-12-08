import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import '../models/user_profile.dart';
import '../repositories/profile_repository.dart';

/// Single Source of Truth profil pengguna yang aktif di sesi saat ini.
final ValueNotifier<UserProfile> userProfileNotifier =
    ValueNotifier<UserProfile>(UserProfile.empty());

enum ProfileActionState { idle, loading, success, error }

class ProfileController extends ChangeNotifier {
  ProfileController({
    ProfileRepository? repository,
    TokenStorage? tokenStorage,
  })  : _repository = repository ?? ApiProfileRepository(),
        _tokenStorage = tokenStorage ?? TokenStorage();

  static const int maxAvatarBytes = 5 * 1024 * 1024; // 5 MB
  static const List<String> allowedAvatarExtensions = [
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];

  final ProfileRepository _repository;
  final TokenStorage _tokenStorage;

  ProfileActionState _loadState = ProfileActionState.idle;
  ProfileActionState get loadState => _loadState;

  ProfileActionState _actionState = ProfileActionState.idle;
  ProfileActionState get actionState => _actionState;

  bool get isLoading => _loadState == ProfileActionState.loading;
  bool get isSubmitting => _actionState == ProfileActionState.loading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Map<String, String> _fieldErrors = const {};
  Map<String, String> get fieldErrors => Map.unmodifiable(_fieldErrors);

  bool _disposed = false;

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  static void clearSessionProfile() {
    userProfileNotifier.value = UserProfile.empty();
  }

  static Future<void> hydrateFromStorage({TokenStorage? storage}) async {
    final s = storage ?? TokenStorage();
    final savedUser = await s.getUser();
    if (savedUser != null) {
      userProfileNotifier.value = UserProfile.fromAuthUser(savedUser);
    }
  }

  /// Memuat data tersimpan di TokenStorage dulu untuk tampilan instan,
  /// lalu menyegarkan dari GET /api/profile.
  Future<void> loadProfile() async {
    if (isLoading) return;

    await hydrateFromStorage(storage: _tokenStorage);

    _loadState = ProfileActionState.loading;
    _errorMessage = null;
    _safeNotify();

    try {
      final profile = await _repository.fetchProfile();
      if (_disposed) return;
      userProfileNotifier.value = profile;
      _loadState = ProfileActionState.success;
    } on ApiException catch (e) {
      if (_disposed) return;
      _errorMessage = e.message;
      _loadState = ProfileActionState.error;
    } catch (_) {
      if (_disposed) return;
      _errorMessage = 'Gagal memuat profil. Silakan coba lagi.';
      _loadState = ProfileActionState.error;
    } finally {
      _safeNotify();
    }
  }

  /// Menghitung hanya field yang berubah antara profil lama dan input baru.
  Map<String, dynamic> buildChangedFields({
    required UserProfile current,
    required String fullName,
    String? genderUi,
    DateTime? birthDate,
    String? department,
    String? roleUi,
    String? academicId,
    String? phone,
  }) {
    final changes = <String, dynamic>{};

    final trimmedName = fullName.trim();
    if (trimmedName != current.name.trim()) {
      changes['fullName'] = trimmedName;
    }

    final nextGender = UserProfile.uiGenderToBackend(genderUi);
    final currGender = UserProfile.uiGenderToBackend(current.gender);
    if (nextGender != currGender) {
      changes['gender'] = nextGender;
    }

    final nextDob = UserProfile.formatDateForBackend(birthDate);
    final currDob = UserProfile.formatDateForBackend(current.birthDate);
    if (nextDob != currDob) {
      changes['dateOfBirth'] = nextDob;
    }

    final nextDept =
        (department?.trim().isEmpty ?? true) ? null : department!.trim();
    final currDept =
        (current.major?.trim().isEmpty ?? true) ? null : current.major!.trim();
    if (nextDept != currDept) {
      changes['department'] = nextDept;
    }

    final nextUserType = UserProfile.uiUserTypeToBackend(roleUi);
    final currUserType = UserProfile.uiUserTypeToBackend(current.role);
    if (nextUserType != currUserType) {
      changes['userType'] = nextUserType;
    }

    final nextAcademicId =
        (academicId?.trim().isEmpty ?? true) ? null : academicId!.trim();
    final currAcademicId = (current.identityNumber?.trim().isEmpty ?? true)
        ? null
        : current.identityNumber!.trim();
    if (nextAcademicId != currAcademicId) {
      changes['academicId'] = nextAcademicId;
    }

    final nextPhone = (phone?.trim().isEmpty ?? true) ? null : phone!.trim();
    final currPhone =
        (current.phone?.trim().isEmpty ?? true) ? null : current.phone!.trim();
    if (nextPhone != currPhone) {
      changes['phone'] = nextPhone;
    }

    return changes;
  }

  Future<bool> updateProfile(Map<String, dynamic> changedFields) async {
    if (isSubmitting) return false;

    _actionState = ProfileActionState.loading;
    _errorMessage = null;
    _fieldErrors = const {};
    _safeNotify();

    try {
      final updated = await _repository.updateProfile(changedFields);
      if (_disposed) return true;
      userProfileNotifier.value = updated;
      _actionState = ProfileActionState.success;
      _safeNotify();
      return true;
    } on ApiException catch (e) {
      if (_disposed) return false;
      _applyApiError(e);
      return false;
    } catch (_) {
      if (_disposed) return false;
      _errorMessage = 'Gagal menyimpan profil. Silakan coba lagi.';
      _actionState = ProfileActionState.error;
      _safeNotify();
      return false;
    }
  }

  static ({String extension, String mimeType})? resolveAvatarFormat({
    required String filename,
    String? mimeType,
    List<int>? bytes,
  }) {
    // 1. Cek ekstensi dari XFile.name (case-insensitive, abaikan path/blob URL)
    final trimmedName = filename.trim();
    final baseName = trimmedName.split(RegExp(r'[/\\]')).last;
    final dotIndex = baseName.lastIndexOf('.');
    if (dotIndex >= 0 && dotIndex < baseName.length - 1) {
      final ext = baseName.substring(dotIndex + 1).toLowerCase();
      switch (ext) {
        case 'jpg':
        case 'jpeg':
          return (extension: ext, mimeType: 'image/jpeg');
        case 'png':
          return (extension: 'png', mimeType: 'image/png');
        case 'webp':
          return (extension: 'webp', mimeType: 'image/webp');
        default:
          // Ekstensi eksplisit tidak didukung (mis. .gif, .pdf)
          return null;
      }
    }

    // 2. Cek mimeType bila ekstensi tidak ada pada nama file
    final normalizedMime = mimeType?.trim().toLowerCase().split(';').first;
    switch (normalizedMime) {
      case 'image/jpeg':
      case 'image/jpg':
        return (extension: 'jpg', mimeType: 'image/jpeg');
      case 'image/png':
        return (extension: 'png', mimeType: 'image/png');
      case 'image/webp':
        return (extension: 'webp', mimeType: 'image/webp');
    }

    // 3. Cadangan: cocokkan magic bytes (JPEG, PNG, WebP)
    if (bytes != null) {
      if (bytes.length >= 3 &&
          bytes[0] == 0xFF &&
          bytes[1] == 0xD8 &&
          bytes[2] == 0xFF) {
        return (extension: 'jpg', mimeType: 'image/jpeg');
      }
      if (bytes.length >= 8 &&
          bytes[0] == 0x89 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x4E &&
          bytes[3] == 0x47 &&
          bytes[4] == 0x0D &&
          bytes[5] == 0x0A &&
          bytes[6] == 0x1A &&
          bytes[7] == 0x0A) {
        return (extension: 'png', mimeType: 'image/png');
      }
      if (bytes.length >= 12 &&
          bytes[0] == 0x52 &&
          bytes[1] == 0x49 &&
          bytes[2] == 0x46 &&
          bytes[3] == 0x46 &&
          bytes[8] == 0x57 &&
          bytes[9] == 0x45 &&
          bytes[10] == 0x42 &&
          bytes[11] == 0x50) {
        return (extension: 'webp', mimeType: 'image/webp');
      }
    }

    return null;
  }

  static String _ensureFilenameExtension(String filename, String ext) {
    final trimmed = filename.trim();
    final baseName = trimmed.split(RegExp(r'[/\\]')).last;
    if (baseName.isEmpty) return 'avatar.$ext';
    final dotIndex = baseName.lastIndexOf('.');
    if (dotIndex >= 0 && dotIndex < baseName.length - 1) {
      return '${baseName.substring(0, dotIndex)}.$ext';
    }
    return '$baseName.$ext';
  }

  /// Validasi format (JPG/JPEG/PNG/WEBP) dan ukuran <= 5 MB sebelum upload avatar.
  String? validateAvatarFile({
    required String filename,
    required int byteLength,
    String? mimeType,
    List<int>? bytes,
  }) {
    final resolved = resolveAvatarFormat(
      filename: filename,
      mimeType: mimeType,
      bytes: bytes,
    );
    if (resolved == null) {
      return 'Format foto harus JPG, JPEG, PNG, atau WEBP.';
    }
    if (byteLength <= 0) {
      return 'File foto tidak valid.';
    }
    if (byteLength > maxAvatarBytes) {
      return 'Ukuran foto maksimal 5 MB.';
    }
    return null;
  }

  Future<bool> uploadAvatar({
    required String filename,
    required List<int> bytes,
    String? mimeType,
    int? byteLength,
  }) async {
    if (isSubmitting) return false;

    final effectiveLength = byteLength ?? bytes.length;
    final validationError = validateAvatarFile(
      filename: filename,
      byteLength: effectiveLength,
      mimeType: mimeType,
      bytes: bytes,
    );
    if (validationError != null) {
      _errorMessage = validationError;
      _actionState = ProfileActionState.error;
      _safeNotify();
      return false;
    }

    final resolved = resolveAvatarFormat(
      filename: filename,
      mimeType: mimeType,
      bytes: bytes,
    )!;
    final uploadFilename = _ensureFilenameExtension(
      filename,
      resolved.extension,
    );

    _actionState = ProfileActionState.loading;
    _errorMessage = null;
    _fieldErrors = const {};
    _safeNotify();

    try {
      final updated = await _repository.uploadAvatar(
        filename: uploadFilename,
        bytes: bytes,
        mimeType: resolved.mimeType,
      );
      if (_disposed) return true;
      userProfileNotifier.value = updated;
      _actionState = ProfileActionState.success;
      _safeNotify();
      return true;
    } on ApiException catch (e) {
      if (_disposed) return false;
      _applyApiError(e);
      return false;
    } catch (_) {
      if (_disposed) return false;
      _errorMessage = 'Gagal mengunggah foto profil. Silakan coba lagi.';
      _actionState = ProfileActionState.error;
      _safeNotify();
      return false;
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (isSubmitting) return false;

    _actionState = ProfileActionState.loading;
    _errorMessage = null;
    _fieldErrors = const {};
    _safeNotify();

    try {
      await _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );
      if (_disposed) return true;
      _actionState = ProfileActionState.success;
      _safeNotify();
      return true;
    } on ApiException catch (e) {
      if (_disposed) return false;
      _applyApiError(e);
      return false;
    } catch (_) {
      if (_disposed) return false;
      _errorMessage = 'Gagal mengubah kata sandi. Silakan coba lagi.';
      _actionState = ProfileActionState.error;
      _safeNotify();
      return false;
    }
  }

  void _applyApiError(ApiException e) {
    final mapped = <String, String>{};
    if (e.errors != null) {
      for (final entry in e.errors!.entries) {
        if (entry.value != null) {
          mapped[entry.key] = entry.value.toString();
        }
      }
    }
    _fieldErrors = mapped;
    _errorMessage = mapped.isNotEmpty ? mapped.values.first : e.message;
    _actionState = ProfileActionState.error;
    _safeNotify();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
