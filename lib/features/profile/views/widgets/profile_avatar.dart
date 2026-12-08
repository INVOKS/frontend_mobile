import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Avatar bulat dengan badge kamera di pojok kanan bawah.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    this.avatarPath,
    this.userName,
    this.onCameraTap,
    this.isUploading = false,
    this.diameter = 100.0,
  });

  final String? avatarPath;
  final String? userName;
  final VoidCallback? onCameraTap;
  final bool isUploading;
  final double diameter;

  static const _kBadgeDiameter = 26.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: diameter,
      height: diameter,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: diameter,
            height: diameter,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.tabBarDivider, width: 1.2),
              color: AppColors.imagePlaceholder,
            ),
            child: ClipOval(
              child: _buildImage(),
            ),
          ),
          if (isUploading)
            Container(
              width: diameter,
              height: diameter,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black38,
              ),
              alignment: Alignment.center,
              child: const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              ),
            ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Material(
              color: Colors.white,
              shape: const CircleBorder(),
              elevation: 2,
              shadowColor: Colors.black38,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: isUploading ? null : onCameraTap,
                child: Container(
                  width: _kBadgeDiameter,
                  height: _kBadgeDiameter,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.tabBarDivider,
                      width: 1,
                    ),
                  ),
                  child: const Icon(
                    Icons.camera_alt_rounded,
                    size: 14,
                    color: Color(0xFF666666),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImage() {
    final path = avatarPath?.trim();
    final fallback = _DefaultAvatar(diameter: diameter, userName: userName);

    if (path == null || path.isEmpty) {
      return fallback;
    }

    if (path.startsWith('http://') || path.startsWith('https://')) {
      return Image.network(
        path,
        width: diameter,
        height: diameter,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return fallback;
        },
        errorBuilder: (_, _, _) => fallback,
      );
    }

    return Image.asset(
      path,
      width: diameter,
      height: diameter,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

class _DefaultAvatar extends StatelessWidget {
  const _DefaultAvatar({
    required this.diameter,
    this.userName,
  });

  final double diameter;
  final String? userName;

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final initials = userName != null ? _initials(userName!) : '';
    return Container(
      width: diameter,
      height: diameter,
      color: AppColors.imagePlaceholder,
      alignment: Alignment.center,
      child: initials.isNotEmpty
          ? Text(
              initials,
              style: TextStyle(
                fontSize: diameter * 0.34,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            )
          : Icon(
              Icons.person,
              size: diameter * 0.55,
              color: const Color(0xFF718096),
            ),
    );
  }
}
