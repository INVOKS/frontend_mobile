import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/services/dummy_data.dart';

import '../../../sidebar/viewmodels/sidebar_controller.dart';
import '../../../sidebar/views/widgets/sidebar_overlay.dart';

import 'user_profile.dart';
import '../../../home/views/screens/homepage.dart';
import '../../../home/views/widgets/home_app_bar.dart';
import '../widgets/profile_avatar.dart';
import '../../../room/views/screens/rooms_page.dart';
import '../widgets/account_text_field.dart';
import '../widgets/date_picker_field.dart';
import '../widgets/gender_dropdown_field.dart';

class AccountInfoScreen extends StatefulWidget {
  const AccountInfoScreen({super.key});

  @override
  State<AccountInfoScreen> createState() => _AccountInfoScreenState();
}

class _AccountInfoScreenState extends State<AccountInfoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _sidebarController = SidebarController();

  static const _kMenuIndexHome = 0;
  static const _kMenuIndexRooms = 1;
  static const _kMenuIndexProfile = 6;

  // Controllers
  late final TextEditingController _nameController;
  late final TextEditingController _majorController;
  late final TextEditingController _identityController;
  late final TextEditingController _phoneController;

  String? _selectedRole;
  String? _selectedGender;
  bool _allowPop = false;
  DateTime? _selectedBirthDate;
  bool _isSaving = false;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    _sidebarController.selectMenu(_kMenuIndexProfile);

    final initial = userProfileNotifier.value;
    _nameController = TextEditingController(text: initial.name);
    _majorController = TextEditingController(text: initial.major ?? '');
    _identityController = TextEditingController(
      text: initial.identityNumber ?? '',
    );
    _selectedRole = initial.role;
    _phoneController = TextEditingController(text: initial.phone ?? '');
    _selectedGender = initial.gender;
    _selectedBirthDate = initial.birthDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _majorController.dispose();
    _identityController.dispose();
    _phoneController.dispose();
    _sidebarController.dispose();
    super.dispose();
  }

  bool get _hasUnsavedChanges {
    final current = userProfileNotifier.value;
    return _nameController.text.trim() != current.name ||
        _majorController.text.trim() != (current.major ?? '') ||
        _identityController.text.trim() != (current.identityNumber ?? '') ||
        _selectedRole != current.role ||
        _phoneController.text.trim() != (current.phone ?? '') ||
        _selectedGender != current.gender ||
        _selectedBirthDate != current.birthDate;
  }

  Future<bool> _handlePopCheck() async {
    if (!_hasUnsavedChanges) return true;

    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Perubahan belum disimpan'),
        content: const Text(
          'Anda memiliki perubahan yang belum disimpan. Yakin ingin keluar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Keluar',
              style: TextStyle(color: AppColors.profileLogout),
            ),
          ),
        ],
      ),
    );

    return shouldLeave ?? false;
  }

  Future<void> _leavePage() async {
    final canLeave = await _handlePopCheck();
    if (!mounted || !canLeave) return;
    setState(() => _allowPop = true);
    Navigator.of(context).pop();
  }

  void _onMenuSelected(int index) {
    _sidebarController
      ..selectMenu(index)
      ..closeSidebar();

    if (index == _kMenuIndexHome) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
        (route) => false,
      );
    } else if (index == _kMenuIndexRooms) {
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const RoomsScreen()));
    } else if (index == _kMenuIndexProfile) {
      // Kembali ke halaman profil
      Navigator.of(context).pop();
    }
  }

  void _showSearchPlaceholder() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Fitur pencarian akan segera hadir.')),
    );
  }

  void _handleChangePhoto() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Fitur ubah foto segera hadir.')),
    );
  }

  void _saveProfile() {
    setState(() {
      _autovalidateMode = AutovalidateMode.onUserInteraction;
    });

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    // Perbarui data user di Single Source of Truth
    // TODO: integrasikan dengan endpoint API backend
    final updatedProfile = userProfileNotifier.value.copyWith(
      name: _nameController.text.trim(),
      gender: _selectedGender,
      birthDate: _selectedBirthDate,
      major: _majorController.text.trim().isEmpty
          ? null
          : _majorController.text.trim(),
      role: _selectedRole,
      identityNumber: _identityController.text.trim(),
      phone: _phoneController.text.trim().isEmpty
          ? null
          : _phoneController.text.trim(),
    );

    userProfileNotifier.value = updatedProfile;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Informasi akun berhasil disimpan')),
    );

    // Kembali ke Profil setelah data berhasil tersimpan.
    setState(() => _allowPop = true);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _leavePage();
      },
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: AppColors.background,
            appBar: HomeAppBar(
              onMenuPressed: _sidebarController.openSidebar,
              onSearchPressed: _showSearchPlaceholder,
            ),
            body: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 40),
                child: ValueListenableBuilder<UserProfile>(
                  valueListenable: userProfileNotifier,
                  builder: (context, user, child) {
                    return Form(
                      key: _formKey,
                      autovalidateMode: _autovalidateMode,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: 12),

                          // ---- Baris tombol kembali & judul ----
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: IconButton(
                                    icon: const Icon(
                                      Icons.arrow_back_rounded,
                                      size: 26,
                                      color: AppColors.primary,
                                    ),
                                    onPressed: _leavePage,
                                  ),
                                ),
                                const Text(
                                  'Informasi akun',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),

                          // ---- Identitas Pengguna ----
                          ProfileAvatar(
                            avatarPath: user.avatarPath,
                            onCameraTap: _handleChangePhoto,
                          ),
                          const SizedBox(height: 18),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              user.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              user.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.profileEmail,
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),

                          // ---- Form Fields ----
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Column(
                              children: [
                                // 1. Nama Lengkap
                                AccountTextField(
                                  controller: _nameController,
                                  hintText: 'Nama Lengkap',
                                  keyboardType: TextInputType.name,
                                  textCapitalization: TextCapitalization.words,
                                  validator: (value) {
                                    final trimmed = value?.trim() ?? '';
                                    if (trimmed.isEmpty) {
                                      return 'Nama lengkap wajib diisi';
                                    }
                                    if (trimmed.length < 3) {
                                      return 'Nama minimal 3 karakter';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),

                                // 2. Gender
                                GenderDropdownField(
                                  initialValue: _selectedGender,
                                  onChanged: (gender) {
                                    setState(() {
                                      _selectedGender = gender;
                                    });
                                  },
                                ),
                                const SizedBox(height: 16),

                                // 3. Tanggal lahir
                                DatePickerField(
                                  initialDate: _selectedBirthDate,
                                  onDateSelected: (date) {
                                    setState(() {
                                      _selectedBirthDate = date;
                                    });
                                  },
                                  validator: (_) {
                                    if (_selectedBirthDate != null &&
                                        _selectedBirthDate!.isAfter(
                                          DateTime.now(),
                                        )) {
                                      return 'Tanggal lahir tidak boleh di masa depan';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),

                                // 4. Jurusan
                                AccountTextField(
                                  controller: _majorController,
                                  hintText: 'Jurusan',
                                  textCapitalization: TextCapitalization.words,
                                ),
                                const SizedBox(height: 16),

                                // 5. Role (sesuai Figma)
                                DropdownButtonFormField<String>(
                                  initialValue: _selectedRole,
                                  isExpanded: true,
                                  decoration: InputDecoration(
                                    hintText: 'Pilih Role',
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'Dosen',
                                      child: Text('Dosen'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Mahasiswa',
                                      child: Text('Mahasiswa'),
                                    ),
                                  ],
                                  onChanged: (value) {
                                    setState(() {
                                      if (_selectedRole != value) {
                                        _identityController.clear();
                                      }
                                      _selectedRole = value;
                                    });
                                  },
                                  validator: (value) => value == null
                                      ? 'Pilih role terlebih dahulu'
                                      : null,
                                ),
                                const SizedBox(height: 16),

                                // 6. NIM mahasiswa / NIDN dosen
                                AccountTextField(
                                  controller: _identityController,
                                  hintText: _selectedRole == 'Mahasiswa'
                                      ? 'NIM'
                                      : _selectedRole == 'Dosen'
                                      ? 'NIDN'
                                      : 'NIM/NIDN',
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  validator: (value) {
                                    if (_selectedRole == null) return null;
                                    final identity = value?.trim() ?? '';
                                    if (identity.isEmpty) {
                                      return _selectedRole == 'Mahasiswa'
                                          ? 'NIM wajib diisi'
                                          : 'NIDN wajib diisi';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),

                                // 7. No telepon
                                AccountTextField(
                                  controller: _phoneController,
                                  hintText: 'Masukkan No tlp',
                                  keyboardType: TextInputType.phone,
                                  textInputAction: TextInputAction.done,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'^[+0-9]*$'),
                                    ),
                                  ],
                                  validator: (value) {
                                    final text = value?.trim() ?? '';
                                    if (text.isEmpty) return null;
                                    if (text.length < 9 || text.length > 15) {
                                      return 'Nomor telepon harus 9 - 15 digit';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 28),

                                // Tombol Simpan
                                SizedBox(
                                  width: 122,
                                  height: 42,
                                  child: ElevatedButton(
                                    onPressed: _isSaving ? null : _saveProfile,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      elevation: 2,
                                      shadowColor: Colors.black26,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: _isSaving
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Text(
                                            'Simpan',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

          // Sidebar overlay
          SidebarOverlay(
            controller: _sidebarController,
            onMenuSelected: _onMenuSelected,
          ),
        ],
      ),
    );
  }
}
