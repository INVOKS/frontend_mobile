class UserProfile {
  const UserProfile({
    required this.name,
    required this.email,
    this.avatarPath,
    this.gender,
    this.birthDate,
    this.major,
    this.role,
    this.identityNumber,
    this.phone,
    // Dipertahankan sementara untuk kompatibilitas dummy data lama.
    this.batch,
  });

  final String name;
  final String email;
  final String? avatarPath;
  final String? gender;
  final DateTime? birthDate;
  final String? major;

  /// Role hanya 'Dosen' atau 'Mahasiswa'.
  final String? role;

  /// Berisi NIDN untuk Dosen atau NIM untuk Mahasiswa.
  final String? identityNumber;
  final String? phone;

  /// Legacy: sudah tidak ditampilkan atau diubah di form.
  final String? batch;

  UserProfile copyWith({
    String? name,
    String? email,
    String? avatarPath,
    String? gender,
    DateTime? birthDate,
    String? major,
    String? role,
    String? identityNumber,
    String? phone,
    String? batch,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      avatarPath: avatarPath ?? this.avatarPath,
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      major: major ?? this.major,
      role: role ?? this.role,
      identityNumber: identityNumber ?? this.identityNumber,
      phone: phone ?? this.phone,
      batch: batch ?? this.batch,
    );
  }
}
