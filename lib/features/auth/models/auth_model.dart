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
