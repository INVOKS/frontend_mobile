class AuthUser {
  const AuthUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.gender,
    this.dateOfBirth,
    this.department,
    this.userType,
    this.academicId,
    this.phone,
    this.profileImageUrl,
    this.buildingId,
    this.isActive = true,
  });

  final int id;
  final String fullName;
  final String email;
  final String role;
  final String? gender;
  final String? dateOfBirth;
  final String? department;
  final String? userType;
  final String? academicId;
  final String? phone;
  final String? profileImageUrl;
  final int? buildingId;
  final bool isActive;

  bool get isAdmin => role.toLowerCase() == 'admin';

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      fullName: (json['fullName'] as String?)?.trim() ?? '',
      email: (json['email'] as String?)?.trim() ?? '',
      role: (json['role'] as String?)?.trim() ?? 'user',
      gender: json['gender'] as String?,
      dateOfBirth: json['dateOfBirth'] as String?,
      department: json['department'] as String?,
      userType: json['userType'] as String?,
      academicId: json['academicId'] as String?,
      phone: json['phone'] as String?,
      profileImageUrl: json['profileImageUrl'] as String?,
      buildingId: (json['buildingId'] as num?)?.toInt(),
      isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'email': email,
        'role': role,
        if (gender != null) 'gender': gender,
        if (dateOfBirth != null) 'dateOfBirth': dateOfBirth,
        if (department != null) 'department': department,
        if (userType != null) 'userType': userType,
        if (academicId != null) 'academicId': academicId,
        if (phone != null) 'phone': phone,
        if (profileImageUrl != null) 'profileImageUrl': profileImageUrl,
        if (buildingId != null) 'buildingId': buildingId,
        'isActive': isActive,
      };
}

class ForgotPasswordData {
  final String email;
  final String? otp;
  final String? newPassword;

  const ForgotPasswordData({required this.email, this.otp, this.newPassword});

  ForgotPasswordData copyWith({
    String? email,
    String? otp,
    String? newPassword,
  }) {
    return ForgotPasswordData(
      email: email ?? this.email,
      otp: otp ?? this.otp,
      newPassword: newPassword ?? this.newPassword,
    );
  }
}
