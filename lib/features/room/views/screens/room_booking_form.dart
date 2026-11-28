
import 'package:flutter/material.dart';

import '../../../home/views/widgets/home_app_bar.dart';
import '../../../sidebar/viewmodels/sidebar_controller.dart';
import '../../../sidebar/views/widgets/sidebar_overlay.dart';
import '../../../sidebar/sidebar_navigation.dart';

import '../../models/room.dart';

class RoomBookingFormScreen extends StatefulWidget {
  const RoomBookingFormScreen({
    super.key,
    required this.room,
    required this.selectedSchedule,
  });

  final Room room;
  final Map<DateTime, List<int>> selectedSchedule;

  @override
  State<RoomBookingFormScreen> createState() =>
      _RoomBookingFormScreenState();
}

class _RoomBookingFormScreenState extends State<RoomBookingFormScreen> {
  final SidebarController _sidebarController = SidebarController();
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _activityController =
      TextEditingController();
  final TextEditingController _descriptionController =
      TextEditingController();
  final TextEditingController _organizerController =
      TextEditingController();
  final TextEditingController _participantController =
      TextEditingController();
  final TextEditingController _picController =
      TextEditingController();
  final TextEditingController _phoneController =
      TextEditingController();

  static const Color blue = Color(0xFF005B96);
  static const Color background = Color(0xFFFAFAFA);

  @override
  void initState() {
    super.initState();
    _sidebarController.selectMenu(1);
  }

  @override
  void dispose() {
    _sidebarController.dispose();

    _activityController.dispose();
    _descriptionController.dispose();
    _organizerController.dispose();
    _participantController.dispose();
    _picController.dispose();
    _phoneController.dispose();

    super.dispose();
  }

  // ========================================
  // FORMAT TANGGAL
  // ========================================

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  // Menggabungkan jam yang berurutan.
  // Contoh: [13, 14, 15] menjadi 13.00 - 16.00.
  String _formatHours(List<int> hours) {
    if (hours.isEmpty) return '-';

    final sorted = [...hours]..sort();
    final ranges = <String>[];

    int start = sorted.first;
    int previous = sorted.first;

    for (int i = 1; i <= sorted.length; i++) {
      if (i < sorted.length && sorted[i] == previous + 1) {
        previous = sorted[i];
        continue;
      }

      final startText = start.toString().padLeft(2, '0');
      final endText = (previous + 1).toString().padLeft(2, '0');

      ranges.add('$startText.00 - $endText.00');

      if (i < sorted.length) {
        start = sorted[i];
        previous = sorted[i];
      }
    }

    return ranges.join(', ');
  }

  // ========================================
  // SIDEBAR
  // ========================================

  void _handleMenuSelected(int index) {
    SidebarNavigation.navigate(
      context: context,
      controller: _sidebarController,
      index: index,
      currentIndex: 1,
    );
  }

  // ========================================
  // SUBMIT FORM
  // ========================================

  void _submitBooking() {
    if (!_formKey.currentState!.validate()) return;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Peminjaman Berhasil'),
          content: Text(
            'Permintaan peminjaman ${widget.room.name} '
            'berhasil disimpan (simulasi).',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).pop();
              },
              child: const Text(
                'Selesai',
                style: TextStyle(color: blue),
              ),
            ),
          ],
        );
      },
    );
  }

  // ========================================
  // BUILD
  // ========================================

  @override
  Widget build(BuildContext context) {
    final schedules = widget.selectedSchedule.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return Scaffold(
      backgroundColor: background,

      appBar: HomeAppBar(
        onMenuPressed: _sidebarController.openSidebar,
        onSearchPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pencarian belum tersedia.'),
            ),
          );
        },
      ),

      body: Stack(
        children: [
          Column(
            children: [
              // JUDUL HALAMAN
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'Informasi Peminjaman',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              // FORM
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 420,
                      ),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(
                          18, 16, 18, 24,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // INFORMASI TANGGAL DAN JAM
                              _buildLabel('Tanggal dan Waktu'),

                              const SizedBox(height: 7),

                              ...schedules.map((entry) {
                                return Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: 7,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: _scheduleBox(
                                          _formatDate(entry.key),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _scheduleBox(
                                          _formatHours(entry.value),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),

                              const SizedBox(height: 12),

                              // NAMA KEGIATAN
                              _buildLabel('Nama kegiatan'),

                              _buildTextField(
                                controller: _activityController,
                                hint: 'Ketik disini',
                              ),

                              const SizedBox(height: 13),

                              // DESKRIPSI
                              _buildLabel('Deskripsi kegiatan'),

                              _buildTextField(
                                controller: _descriptionController,
                                hint: 'Ketik disini',
                                maxLines: 4,
                              ),

                              const SizedBox(height: 13),

                              // PENYELENGGARA
                              _buildLabel('Penyelenggara'),

                              _buildTextField(
                                controller: _organizerController,
                                hint: 'Ketik disini',
                              ),

                              const SizedBox(height: 13),

                              // JUMLAH PESERTA
                              _buildLabel('Jumlah peserta'),

                              _buildTextField(
                                controller: _participantController,
                                hint: 'Ketik disini',
                                keyboardType: TextInputType.number,
                              ),

                              const SizedBox(height: 13),

                              // NAMA PIC
                              _buildLabel('Nama PIC'),

                              _buildTextField(
                                controller: _picController,
                                hint: 'Ketik disini',
                              ),

                              const SizedBox(height: 13),

                              // NOMOR TELEPON
                              _buildLabel('No telepon PIC'),

                              _buildTextField(
                                controller: _phoneController,
                                hint: '+62 8XX - XXXX - XXXX',
                                keyboardType: TextInputType.phone,
                              ),

                              const SizedBox(height: 26),

                              // TOMBOL PINJAM
                              Center(
                                child: SizedBox(
                                  width: 150,
                                  height: 43,
                                  child: ElevatedButton(
                                    onPressed: _submitBooking,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: blue,
                                      foregroundColor: Colors.white,
                                      elevation: 2,
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: const Text(
                                      'Pinjam',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          // SIDEBAR
          Positioned.fill(
            child: SidebarOverlay(
              controller: _sidebarController,
              onMenuSelected: _handleMenuSelected,
            ),
          ),
        ],
      ),
    );
  }

  // ========================================
  // KOMPONEN FORM
  // ========================================

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.black,
        ),
      ),
    );
  }

  Widget _scheduleBox(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F1F1),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      style: const TextStyle(fontSize: 12),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Bagian ini wajib diisi';
        }

        if (controller == _participantController) {
          final number = int.tryParse(value);

          if (number == null || number <= 0) {
            return 'Masukkan jumlah peserta yang valid';
          }

          if (number < widget.room.capacityMin ||
              number > widget.room.capacityMax) {
            return 'Kapasitas ruangan ${widget.room.capacityMin}-'
                '${widget.room.capacityMax} orang';
          }
        }

        if (controller == _phoneController &&
            value.trim().length < 9) {
          return 'Nomor telepon tidak valid';
        }

        return null;
      },
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          fontSize: 11,
          color: Colors.black38,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 9,
        ),
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(
            color: Color(0xFFAAAAAA),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(
            color: Color(0xFFAAAAAA),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(
            color: blue,
            width: 1.3,
          ),
        ),
        errorStyle: const TextStyle(fontSize: 10),
      ),
    );
  }
}
