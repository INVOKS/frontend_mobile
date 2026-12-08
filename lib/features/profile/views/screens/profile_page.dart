import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/storage/token_storage.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/views/screens/forgot_pw_1.dart';
import '../../../notification/viewmodels/notification_controller.dart';
import '../../../home/views/widgets/home_app_bar.dart';
import '../../../sidebar/sidebar_navigation.dart';
import '../../../sidebar/viewmodels/sidebar_controller.dart';
import '../../../sidebar/views/widgets/sidebar_overlay.dart';
import '../../models/user_profile.dart';
import '../../viewmodels/profile_controller.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_menu_card.dart';
import '../widgets/profile_menu_tile.dart';
import 'about_app_page.dart';
import 'account_info.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.controller,
    this.skipInitialLoad = false,
  });

  final ProfileController? controller;
  final bool skipInitialLoad;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _sidebarController = SidebarController();
  late final ProfileController _profileController;
  late final bool _ownsController;

  // Index menu di daftar _sidebarMenus
  static const _kMenuIndexProfile = 6;

  @override
  void initState() {
    super.initState();
    _sidebarController.selectMenu(_kMenuIndexProfile);
    _ownsController = widget.controller == null;
    _profileController = widget.controller ?? ProfileController();
    _profileController.addListener(_onProfileChanged);
    if (!widget.skipInitialLoad) {
      _profileController.loadProfile();
    }
  }

  void _onProfileChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _profileController.removeListener(_onProfileChanged);
    if (_ownsController) {
      _profileController.dispose();
    }
    _sidebarController.dispose();
    super.dispose();
  }

  void _onMenuSelected(int index) {
    SidebarNavigation.navigate(
      context: context,
      controller: _sidebarController,
      index: index,
      currentIndex: 6,
    );
  }

  void _handleAccountInfo() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AccountInfoScreen(controller: _profileController),
      ),
    );
  }

  void _handleLogout() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Logout'),
        content: const Text('Apakah Anda yakin ingin keluar dari akun?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await TokenStorage().clear();
              ProfileController.clearSessionProfile();
              NotificationController.clearUnreadCount();
              if (!mounted) return;
              Navigator.of(context).pushNamedAndRemoveUntil(
                '/login',
                (_) => false,
              );
            },
            child: const Text(
              'Keluar',
              style: TextStyle(color: AppColors.profileLogout),
            ),
          ),
        ],
      ),
    );
  }

  void _handleAboutApp() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AboutAppScreen(),
      ),
    );
  }

  Future<void> _handleChangePassword() async {
    var email = userProfileNotifier.value.email.trim();
    if (email.isEmpty) {
      await ProfileController.hydrateFromStorage();
      if (!mounted) return;
      email = userProfileNotifier.value.email.trim();
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: forgotPasswordFlowRouteName),
        builder: (_) => ForgotPw1Screen(
          prefilledEmail: email,
          returnToProfile: true,
        ),
      ),
    );
  }

  Future<void> _handleChangePhoto() async {
    if (_profileController.isSubmitting) return;

    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;

    final fileLength = await picked.length();
    if (!mounted) return;
    if (fileLength > ProfileController.maxAvatarBytes) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Ukuran foto maksimal 5 MB.')),
        );
      return;
    }

    final bytes = await picked.readAsBytes();
    if (!mounted) return;

    final ok = await _profileController.uploadAvatar(
      filename: picked.name,
      mimeType: picked.mimeType,
      bytes: bytes,
      byteLength: fileLength,
    );
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Foto profil berhasil diperbarui.'
                : (_profileController.errorMessage ??
                    'Gagal memperbarui foto profil.'),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.background,
          appBar: HomeAppBar(
            onMenuPressed: _sidebarController.openSidebar,
          ),
          body: ValueListenableBuilder<UserProfile>(
            valueListenable: userProfileNotifier,
            builder: (context, user, child) {
              if (_profileController.isLoading && user.name.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              return CustomScrollView(
                slivers: [
                  if (_profileController.loadState == ProfileActionState.error)
                    SliverToBoxAdapter(
                      child: Container(
                        color: Colors.red.shade50,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 18,
                              color: Colors.red.shade700,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _profileController.errorMessage ??
                                    'Gagal memuat profil.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.red.shade800,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _profileController.loadProfile,
                              child: const Text('Coba lagi'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: ProfileHeader(
                      user: user,
                      isUploadingAvatar: _profileController.isSubmitting,
                      onChangePhoto: _handleChangePhoto,
                    ),
                  ),
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ProfileMenuCard(
                            items: [
                              ProfileMenuTile(
                                icon: Icons.person,
                                label: 'Informasi akun',
                                trailing: const Icon(
                                  Icons.edit_outlined,
                                  size: 19,
                                  color: Colors.black,
                                ),
                                onTap: _handleAccountInfo,
                              ),
                              ProfileMenuTile(
                                icon: Icons.logout_rounded,
                                label: 'Logout',
                                isDestructive: true,
                                onTap: _handleLogout,
                              ),
                            ],
                          ),
                          const SizedBox(height: 28),
                          const Text(
                            'Lebih banyak',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ProfileMenuCard(
                            items: [
                              ProfileMenuTile(
                                icon: Icons.info_outline_rounded,
                                label: 'Tentang aplikasi',
                                onTap: _handleAboutApp,
                              ),
                              ProfileMenuTile(
                                icon: Icons.lock_outline_rounded,
                                label: 'Ubah password',
                                onTap: _handleChangePassword,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        Positioned.fill(
          top: MediaQuery.paddingOf(context).top + kToolbarHeight,
          child: SidebarOverlay(
            controller: _sidebarController,
            onMenuSelected: _onMenuSelected,
          ),
        ),
      ],
    );
  }
}
