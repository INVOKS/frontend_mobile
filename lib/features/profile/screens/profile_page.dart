import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/services/dummy_data.dart';
import '../../../features/profile/screens/user_profile.dart';
import '../../../features/profile/screens/account_info.dart';
import '../../../features/home/widgets/home_app_bar.dart';
import '../../../features/profile/widgets/profile_header.dart';
import '../../../features/profile/widgets/profile_menu_card.dart';
import '../../../features/profile/widgets/profile_menu_tile.dart';
import '../../auth/screens/forgot_pw_1.dart';
import '../../sidebar/controller/sidebar_controller.dart';
import '../../sidebar/widgets/sidebar_overlay.dart';
import '../../sidebar/sidebar_navigation.dart';
import 'about_app_page.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _sidebarController = SidebarController();

  // Index menu di daftar _sidebarMenus
  static const _kMenuIndexProfile = 6;

  @override
  void initState() {
    super.initState();
    // Tandai menu Profil sebagai item terpilih di sidebar
    _sidebarController.selectMenu(_kMenuIndexProfile);
  }

  @override
  void dispose() {
    _sidebarController.dispose();
    super.dispose();
  }

  void _showSearchPlaceholder() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Fitur pencarian akan segera hadir.')),
    );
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
    // Buka halaman Informasi Akun
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const AccountInfoScreen()));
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
            onPressed: () {
              Navigator.of(ctx).pop();
              // TODO: hapus sesi autentikasi dan arahkan ke layar login
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Berhasil keluar akun.')),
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

  void _handleChangePassword() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ForgotPw1Screen()));
  }

  void _handleChangePhoto() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Fitur ubah foto akan segera hadir.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // ---- Scaffold utama ----
        Scaffold(
          backgroundColor: AppColors.background,
          appBar: HomeAppBar(
            onMenuPressed: _sidebarController.openSidebar,
            onSearchPressed: _showSearchPlaceholder,
          ),
          body: ValueListenableBuilder<UserProfile>(
            valueListenable: userProfileNotifier,
            builder: (context, user, child) {
              return CustomScrollView(
                slivers: [
                  // ---- Area atas: terang (identitas profil) ----
                  SliverToBoxAdapter(
                    child: ProfileHeader(
                      user: user,
                      onChangePhoto: _handleChangePhoto,
                    ),
                  ),

                  // ---- Area bawah: biru INVOKS mengisi sisa tinggi ----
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
                          // Kartu 1: Informasi akun & Logout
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

                          // Heading "Lebih banyak"
                          const Text(
                            'Lebih banyak',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Kartu 2: Tentang aplikasi & Ubah password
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

        // ---- Sidebar overlay ----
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
