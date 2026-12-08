import '../../auth/models/auth_model.dart';

class UserBuilding {
  const UserBuilding({
    required this.id,
    required this.name,
  });

  final int id;
  final String name;

  factory UserBuilding.fromJson(Map<String, dynamic> json) {
    return UserBuilding(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?)?.trim() ?? '',
    );
  }
}

class UserProfile {
  const UserProfile({
    this.id,
    required this.name,
    this.firstName,
    this.lastName,
    required this.email,
    this.avatarPath,
    this.gender,
    this.birthDate,
    this.major,
    this.role,
    this.identityNumber,
    this.phone,
    this.buildingId,
    this.building,
    this.accountRole = 'user',
    // Dipertahankan sementara untuk kompatibilitas dummy data lama.
    this.batch,
  });

  factory UserProfile.empty() => const UserProfile(
        name: '',
        email: '',
      );

  final int? id;
  final String name;
  final String? firstName;
  final String? lastName;
  final String email;
  final String? avatarPath;

  /// Label UI: 'Perempuan' | 'Laki Laki' (atau null).
  final String? gender;
  final DateTime? birthDate;

  /// Dipetakan dari backend `department`.
  final String? major;

  /// Label UI: 'Dosen' | 'Mahasiswa' | 'Staf' | 'Umum' (dipetakan dari backend `userType`).
  final String? role;

  /// Dipetakan dari backend `academicId` (NIM/NIDN/NIP).
  final String? identityNumber;
  final String? phone;
  final int? buildingId;
  final UserBuilding? building;
  final String accountRole;

  /// Legacy: sudah tidak ditampilkan atau diubah di form.
  final String? batch;

  String get fullName => name;
  String? get profileImageUrl => avatarPath;

  static String? backendGenderToUi(String? value) {
    switch (value?.trim().toLowerCase()) {
      case 'female':
        return 'Perempuan';
      case 'male':
        return 'Laki Laki';
      case 'perempuan':
        return 'Perempuan';
      case 'laki laki':
        return 'Laki Laki';
      default:
        return null;
    }
  }

  static String? uiGenderToBackend(String? value) {
    switch (value?.trim().toLowerCase()) {
      case 'perempuan':
      case 'female':
        return 'female';
      case 'laki laki':
      case 'male':
        return 'male';
      default:
        return null;
    }
  }

  static String? backendUserTypeToUi(String? value) {
    switch (value?.trim().toLowerCase()) {
      case 'student':
      case 'mahasiswa':
        return 'Mahasiswa';
      case 'lecturer':
      case 'dosen':
        return 'Dosen';
      case 'staff':
      case 'staf':
        return 'Staf';
      case 'general':
      case 'umum':
        return 'Umum';
      default:
        return null;
    }
  }

  static String? uiUserTypeToBackend(String? value) {
    switch (value?.trim().toLowerCase()) {
      case 'mahasiswa':
      case 'student':
        return 'student';
      case 'dosen':
      case 'lecturer':
        return 'lecturer';
      case 'staf':
      case 'staff':
        return 'staff';
      case 'umum':
      case 'general':
        return 'general';
      default:
        return null;
    }
  }

  static DateTime? parseDateOfBirth(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final clean = raw.trim().split('T').first;
    final parts = clean.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  static String? formatDateForBackend(DateTime? date) {
    if (date == null) return null;
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawFullName = (json['fullName'] as String?)?.trim() ?? '';
    final rawFirst = (json['firstName'] as String?)?.trim();
    final rawLast = (json['lastName'] as String?)?.trim();
    final rawAvatar = (json['profileImageUrl'] as String?)?.trim();
    final buildingJson = json['building'];

    return UserProfile(
      id: (json['id'] as num?)?.toInt(),
      name: rawFullName.isNotEmpty
          ? rawFullName
          : [rawFirst, rawLast].whereType<String>().where((s) => s.isNotEmpty).join(' '),
      firstName: rawFirst,
      lastName: rawLast,
      email: (json['email'] as String?)?.trim() ?? '',
      avatarPath: (rawAvatar != null && rawAvatar.isNotEmpty) ? rawAvatar : null,
      gender: backendGenderToUi(json['gender'] as String?),
      birthDate: parseDateOfBirth(json['dateOfBirth'] as String?),
      major: (json['department'] as String?)?.trim().isNotEmpty == true
          ? (json['department'] as String).trim()
          : null,
      role: backendUserTypeToUi(json['userType'] as String?),
      identityNumber:
          (json['academicId'] as String?)?.trim().isNotEmpty == true
              ? (json['academicId'] as String).trim()
              : null,
      phone: (json['phone'] as String?)?.trim().isNotEmpty == true
          ? (json['phone'] as String).trim()
          : null,
      buildingId: (json['buildingId'] as num?)?.toInt(),
      building: buildingJson is Map<String, dynamic>
          ? UserBuilding.fromJson(buildingJson)
          : null,
      accountRole: (json['role'] as String?)?.trim() ?? 'user',
    );
  }

  factory UserProfile.fromAuthUser(AuthUser user) {
    return UserProfile(
      id: user.id,
      name: user.fullName,
      email: user.email,
      avatarPath: user.profileImageUrl,
      gender: backendGenderToUi(user.gender),
      birthDate: parseDateOfBirth(user.dateOfBirth),
      major: user.department,
      role: backendUserTypeToUi(user.userType),
      identityNumber: user.academicId,
      phone: user.phone,
      buildingId: user.buildingId,
      accountRole: user.role,
    );
  }

  AuthUser toAuthUser() {
    return AuthUser(
      id: id ?? 0,
      fullName: name,
      email: email,
      role: accountRole,
      gender: uiGenderToBackend(gender),
      dateOfBirth: formatDateForBackend(birthDate),
      department: major,
      userType: uiUserTypeToBackend(role),
      academicId: identityNumber,
      phone: phone,
      profileImageUrl: avatarPath,
      buildingId: buildingId,
    );
  }

  UserProfile copyWith({
    int? id,
    String? name,
    String? firstName,
    String? lastName,
    String? email,
    String? avatarPath,
    bool clearAvatar = false,
    String? gender,
    DateTime? birthDate,
    String? major,
    String? role,
    String? identityNumber,
    String? phone,
    int? buildingId,
    UserBuilding? building,
    String? accountRole,
    String? batch,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      avatarPath: clearAvatar ? null : (avatarPath ?? this.avatarPath),
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      major: major ?? this.major,
      role: role ?? this.role,
      identityNumber: identityNumber ?? this.identityNumber,
      phone: phone ?? this.phone,
      buildingId: buildingId ?? this.buildingId,
      building: building ?? this.building,
      accountRole: accountRole ?? this.accountRole,
      batch: batch ?? this.batch,
    );
  }
}
