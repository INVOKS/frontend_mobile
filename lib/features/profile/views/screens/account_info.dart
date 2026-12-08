import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../home/views/screens/homepage.dart';
import '../../../home/views/widgets/home_app_bar.dart';
import '../../../room/views/screens/rooms_page.dart';
import '../../../sidebar/viewmodels/sidebar_controller.dart';
import '../../../sidebar/views/widgets/sidebar_overlay.dart';
import '../../models/user_profile.dart';
import '../../viewmodels/profile_controller.dart';
import '../widgets/account_text_field.dart';
import '../widgets/date_picker_field.dart';
import '../widgets/gender_dropdown_field.dart';
import '../widgets/profile_avatar.dart';

class AccountInfoScreen extends StatefulWidget {
  const AccountInfoScreen({super.key, this.controller});

  final ProfileController? controller;

  @override
  State<AccountInfoScreen> createState() => _AccountInfoScreenState();
}

class _AccountInfoScreenState extends State<AccountInfoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _sidebarController = SidebarController();
  late final ProfileController _profileController;
  late final bool _ownsController;

  static const _kMenuIndexHome = 0;
  static const _kMenuIndexRooms = 1;
  static const _kMenuIndexProfile = 6;

  late final TextEditingController _nameController;
  late final TextEditingController _majorController;
  late final TextEditingController _identityController;
  late final TextEditingController _phoneController;

  String? _selectedRole;
  String? _selectedGender;
  bool _allowPop = false;
  DateTime? _selectedBirthDate;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    _sidebarController.selectMenu(_kMenuIndexProfile);
    _ownsController = widget.controller == null;
    _profileController = widget.controller ?? ProfileController();
    _profileController.addListener(_onProfileChanged);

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

  void _onProfileChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _profileController.removeListener(_onProfileChanged);
    if (_ownsController) {
      _profileController.dispose();
    }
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
      Navigator.of(context).pop();
    }
  }

  Future<void> _handleChangePhoto() async {
    if (_profileController.isSubmitting) return;

    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;

    final bytes = await picked.readAsBytes();
    if (!mounted) return;

    final ok = await _profileController.uploadAvatar(
      filename: picked.name,
      bytes: bytes,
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

  Future<void> _saveProfile() async {
    if (_profileController.isSubmitting) return;

    setState(() {
      _autovalidateMode = AutovalidateMode.onUserInteraction;
    });

    if (!_formKey.currentState!.validate()) return;

    final changedFields = _profileController.buildChangedFields(
      current: userProfileNotifier.value,
      fullName: _nameController.text,
      genderUi: _selectedGender,
      birthDate: _selectedBirthDate,
      department: _majorController.text,
      roleUi: _selectedRole,
      academicId: _identityController.text,
      phone: _phoneController.text,
    );

    if (changedFields.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada perubahan data.')),
      );
      setState(() => _allowPop = true);
      Navigator.of(context).pop();
      return;
    }

    final ok = await _profileController.updateProfile(changedFields);
    if (!mounted) return;

    if (!ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              _profileController.errorMessage ??
                  'Gagal memperbarui informasi akun.',
            ),
          ),
        );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Informasi akun berhasil disimpan')),
    );

    setState(() => _allowPop = true);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = _profileController.isSubmitting;
    final fieldErrors = _profileController.fieldErrors;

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
                          ProfileAvatar(
                            avatarPath: user.avatarPath,
                            userName: user.name,
                            isUploading: isSaving,
                            onCameraTap: _handleChangePhoto,
                          ),
                          const SizedBox(height: 18),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              user.name.isNotEmpty ? user.name : '-',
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
                              user.email.isNotEmpty ? user.email : '-',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.profileEmail,
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Column(
                              children: [
                                AccountTextField(
                                  controller: _nameController,
                                  enabled: !isSaving,
                                  hintText: 'Nama Lengkap',
                                  errorText: fieldErrors['fullName'],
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
                                GenderDropdownField(
                                  initialValue: _selectedGender,
                                  onChanged: (gender) {
                                    setState(() {
                                      _selectedGender = gender;
                                    });
                                  },
                                ),
                                const SizedBox(height: 16),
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
                                AccountTextField(
                                  controller: _majorController,
                                  enabled: !isSaving,
                                  hintText: 'Jurusan / Departemen',
                                  errorText: fieldErrors['department'],
                                  textCapitalization: TextCapitalization.words,
                                ),
                                const SizedBox(height: 16),
                                DropdownButtonFormField<String>(
                                  initialValue: _selectedRole,
                                  isExpanded: true,
                                  decoration: InputDecoration(
                                    hintText: 'Pilih Role',
                                    errorText: fieldErrors['userType'],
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
                                      value: 'Mahasiswa',
                                      child: Text('Mahasiswa'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Dosen',
                                      child: Text('Dosen'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Staf',
                                      child: Text('Staf'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Umum',
                                      child: Text('Umum'),
                                    ),
                                  ],
                                  onChanged: isSaving
                                      ? null
                                      : (value) {
                                          setState(() {
                                            if (_selectedRole != value) {
                                              _identityController.clear();
                                            }
                                            _selectedRole = value;
                                          });
                                        },
                                ),
                                const SizedBox(height: 16),
                                AccountTextField(
                                  controller: _identityController,
                                  enabled: !isSaving,
                                  hintText: _selectedRole == 'Mahasiswa'
                                      ? 'NIM'
                                      : _selectedRole == 'Dosen'
                                          ? 'NIDN'
                                          : 'NIM/NIP/NIK',
                                  errorText: fieldErrors['academicId'],
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                ),
                                const SizedBox(height: 16),
                                AccountTextField(
                                  controller: _phoneController,
                                  enabled: !isSaving,
                                  hintText: 'Masukkan No tlp',
                                  errorText: fieldErrors['phone'],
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
                                SizedBox(
                                  width: 122,
                                  height: 42,
                                  child: ElevatedButton(
                                    onPressed: isSaving ? null : _saveProfile,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      elevation: 2,
                                      shadowColor: Colors.black26,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: isSaving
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
          SidebarOverlay(
            controller: _sidebarController,
            onMenuSelected: _onMenuSelected,
          ),
        ],
      ),
    );
  }
}
