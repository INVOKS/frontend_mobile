import 'package:flutter/material.dart';

import '../../../home/views/widgets/home_app_bar.dart';
import '../../../sidebar/sidebar_navigation.dart';
import '../../../sidebar/viewmodels/sidebar_controller.dart';
import '../../../sidebar/views/widgets/sidebar_overlay.dart';
import '../../models/room.dart';
import '../../viewmodels/room_controller.dart';
import 'room_booking_success.dart';

class RoomBookingFormScreen extends StatefulWidget {
  const RoomBookingFormScreen({
    super.key,
    required this.room,
    required this.selectedSchedule,
    this.slotStrings = const [],
    this.controller,
  });

  final Room room;
  final Map<DateTime, List<int>> selectedSchedule;
  final List<String> slotStrings;
  final RoomBookingController? controller;

  @override
  State<RoomBookingFormScreen> createState() => _RoomBookingFormScreenState();
}

class _RoomBookingFormScreenState extends State<RoomBookingFormScreen> {
  final SidebarController _sidebarController = SidebarController();
  late final RoomBookingController _bookingController;
  late final bool _ownsController;
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _activityController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _organizerController = TextEditingController();
  final TextEditingController _participantController = TextEditingController();
  final TextEditingController _picController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  static const Color blue = Color(0xFF005B96);
  static const Color background = Color(0xFFFAFAFA);

  @override
  void initState() {
    super.initState();
    _sidebarController.selectMenu(1);
    _ownsController = widget.controller == null;
    _bookingController = widget.controller ?? RoomBookingController();
    _bookingController.addListener(_onBookingChanged);
  }

  void _onBookingChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _bookingController.removeListener(_onBookingChanged);
    if (_ownsController) {
      _bookingController.dispose();
    }
    _sidebarController.dispose();
    _activityController.dispose();
    _descriptionController.dispose();
    _organizerController.dispose();
    _participantController.dispose();
    _picController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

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

  List<String> _resolveSlotStrings() {
    if (widget.slotStrings.isNotEmpty) {
      return widget.slotStrings;
    }
    final list = <String>[];
    final entries = widget.selectedSchedule.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    for (final e in entries) {
      final dateStr = formatDateKey(e.key);
      final hours = [...e.value]..sort();
      for (final h in hours) {
        list.add('${dateStr}T${h.toString().padLeft(2, '0')}:00');
      }
    }
    return list;
  }

  void _handleMenuSelected(int index) {
    SidebarNavigation.navigate(
      context: context,
      controller: _sidebarController,
      index: index,
      currentIndex: 1,
    );
  }

  Future<void> _submitBooking() async {
    if (_bookingController.isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    final request = RoomBookingRequest(
      roomId: widget.room.numericId,
      activityName: _activityController.text.trim(),
      activityDescription: _descriptionController.text.trim(),
      organizer: _organizerController.text.trim(),
      participantCount: int.parse(_participantController.text.trim()),
      picName: _picController.text.trim(),
      picPhone: _phoneController.text.trim(),
      slots: _resolveSlotStrings(),
    );

    final result = await _bookingController.submitBooking(request);
    if (!mounted) return;

    if (result == null) {
      final msg =
          _bookingController.errorMessage ?? 'Gagal mengajukan peminjaman.';
      if (_bookingController.isConflictError) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Jadwal Bentrok'),
            content: Text(msg),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Pilih Ulang Jadwal'),
              ),
            ],
          ),
        );
        if (mounted) {
          // Kembalikan true agar RoomScheduleScreen me-refresh availability
          Navigator.of(context).pop(true);
        }
        return;
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(msg)));
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => RoomBookingSuccessScreen(
          result: result,
          roomName: result.room?.name ?? widget.room.name,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final schedules = widget.selectedSchedule.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final isSubmitting = _bookingController.isSubmitting;

    return Scaffold(
      backgroundColor: background,
      appBar: HomeAppBar(
        onMenuPressed: _sidebarController.openSidebar,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed:
                          isSubmitting ? null : () => Navigator.of(context).pop(),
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
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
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
                              _buildLabel('Tanggal dan Waktu'),
                              const SizedBox(height: 7),
                              ...schedules.map((entry) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 7),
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
                              _buildLabel('Nama kegiatan'),
                              _buildTextField(
                                controller: _activityController,
                                enabled: !isSubmitting,
                                hint: 'Ketik disini',
                              ),
                              const SizedBox(height: 13),
                              _buildLabel('Deskripsi kegiatan'),
                              _buildTextField(
                                controller: _descriptionController,
                                enabled: !isSubmitting,
                                hint: 'Ketik disini',
                                maxLines: 4,
                                requiredField: false,
                              ),
                              const SizedBox(height: 13),
                              _buildLabel('Penyelenggara'),
                              _buildTextField(
                                controller: _organizerController,
                                enabled: !isSubmitting,
                                hint: 'Ketik disini',
                              ),
                              const SizedBox(height: 13),
                              _buildLabel('Jumlah peserta'),
                              _buildTextField(
                                controller: _participantController,
                                enabled: !isSubmitting,
                                hint: 'Ketik disini',
                                keyboardType: TextInputType.number,
                              ),
                              const SizedBox(height: 13),
                              _buildLabel('Nama PIC'),
                              _buildTextField(
                                controller: _picController,
                                enabled: !isSubmitting,
                                hint: 'Ketik disini',
                              ),
                              const SizedBox(height: 13),
                              _buildLabel('No telepon PIC'),
                              _buildTextField(
                                controller: _phoneController,
                                enabled: !isSubmitting,
                                hint: '+62 8XX - XXXX - XXXX',
                                keyboardType: TextInputType.phone,
                              ),
                              const SizedBox(height: 26),
                              Center(
                                child: SizedBox(
                                  width: 150,
                                  height: 43,
                                  child: ElevatedButton(
                                    onPressed:
                                        isSubmitting ? null : _submitBooking,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: blue,
                                      foregroundColor: Colors.white,
                                      disabledBackgroundColor:
                                          blue.withValues(alpha: 0.65),
                                      disabledForegroundColor: Colors.white,
                                      elevation: 2,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: isSubmitting
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Text(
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
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F1F1),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 11, color: Colors.black87),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    bool enabled = true,
    bool requiredField = true,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      maxLines: maxLines,
      keyboardType: keyboardType,
      style: const TextStyle(fontSize: 12),
      validator: (value) {
        if (requiredField && (value == null || value.trim().isEmpty)) {
          return 'Bagian ini wajib diisi';
        }

        if (controller == _participantController) {
          final number = int.tryParse(value?.trim() ?? '');
          if (number == null || number <= 0) {
            return 'Masukkan jumlah peserta yang valid';
          }
          if (number > widget.room.capacityMax) {
            return 'Maksimal kapasitas ruangan ${widget.room.capacityMax} orang';
          }
        }

        if (controller == _phoneController &&
            (value == null || value.trim().length < 9)) {
          return 'Nomor telepon tidak valid';
        }

        return null;
      },
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 11, color: Colors.black38),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: Color(0xFFAAAAAA)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: Color(0xFFAAAAAA)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: blue, width: 1.3),
        ),
        errorStyle: const TextStyle(fontSize: 10),
      ),
    );
  }
}
