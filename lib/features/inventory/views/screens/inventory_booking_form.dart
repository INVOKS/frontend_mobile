import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../home/views/widgets/home_app_bar.dart';
import '../../../sidebar/views/widgets/sidebar.dart';
import '../../models/inventory_item.dart';
import '../../viewmodels/inventory_cart_controller.dart';
import '../../viewmodels/inventory_controller.dart';
import 'inventory_booking_success.dart';

class InventoryBookingFormScreen extends StatefulWidget {
  const InventoryBookingFormScreen({
    super.key,
    required this.item,
    required this.unitCode,
    this.unit,
    required this.selectedSchedule,
    this.controller,
  });

  final InventoryItem item;
  final String unitCode;
  final InventoryUnit? unit;
  final Map<DateTime, List<int>> selectedSchedule;
  final InventoryBorrowingController? controller;

  @override
  State<InventoryBookingFormScreen> createState() =>
      _InventoryBookingFormScreenState();
}

class InventoryCartBookingFormScreen extends StatefulWidget {
  const InventoryCartBookingFormScreen({
    super.key,
    required this.entries,
    this.controller,
  });

  final List<InventoryCartEntry> entries;
  final InventoryBorrowingController? controller;

  @override
  State<InventoryCartBookingFormScreen> createState() =>
      _InventoryCartBookingFormScreenState();
}

class _InventoryCartBookingFormScreenState
    extends State<InventoryCartBookingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _activityController = TextEditingController();
  final _picController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cartController = InventoryCartController.instance;
  late final InventoryBorrowingController _borrowingController;
  late final bool _ownsController;

  static const blue = Color(0xFF005B96);

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _borrowingController = widget.controller ?? InventoryBorrowingController();
    _borrowingController.addListener(_refresh);
    _cartController.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _cartController.removeListener(_refresh);
    _borrowingController.removeListener(_refresh);
    if (_ownsController) {
      _borrowingController.dispose();
    }
    _activityController.dispose();
    _picController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';

  String _time(int hour) => '${hour.toString().padLeft(2, '0')}.00';

  String _hours(List<int> hours) {
    if (hours.isEmpty) return '-';

    final sorted = hours.toSet().toList()..sort();
    final ranges = <String>[];

    var start = sorted.first;
    var end = start + 1;

    for (final hour in sorted.skip(1)) {
      if (hour == end) {
        end++;
      } else {
        ranges.add('${_time(start)} - ${_time(end)}');
        start = hour;
        end = hour + 1;
      }
    }

    ranges.add('${_time(start)} - ${_time(end)}');
    return ranges.join(', ');
  }

  Future<void> _submit() async {
    if (_borrowingController.isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;
    if (_cartController.cart.isEmpty) return;

    final units = _cartController.buildBorrowingUnits();
    if (units.isEmpty || units.length != _cartController.cart.count) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Terdapat unit tanpa ID valid di keranjang.'),
        ),
      );
      return;
    }

    final req = ItemBorrowingRequest(
      activityName: _activityController.text.trim(),
      picName: _picController.text.trim(),
      picPhone: _phoneController.text.trim(),
      units: units,
    );

    final result = await _borrowingController.submitBorrowing(req);
    if (!mounted) return;

    if (result != null) {
      _cartController.clear();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => InventoryBookingSuccessScreen(result: result),
        ),
      );
      return;
    }

    final msg = _borrowingController.errorMessage ??
        'Gagal mengajukan peminjaman barang.';
    if (_borrowingController.isConflictError) {
      await showDialog<void>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: Text(
            _borrowingController.isOverdueConflict
                ? 'Unit Belum Dikembalikan'
                : 'Jadwal Bentrok',
          ),
          content: Text(msg),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final entries = _cartController.cart.items;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      appBar: AppBar(
        backgroundColor: blue,
        foregroundColor: Colors.white,
        title: const Text('INVOKS'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Informasi Peminjaman',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tanggal dan Pukul',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 9),

                    // Setiap unit mempertahankan
                    // jadwalnya masing-masing.
                    for (final entry in entries) ...[
                      Text(
                        '${entry.item.name} '
                        '(${entry.unitCode})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      for (final date in (entry.schedule.keys.toList()..sort()))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Row(
                            children: [
                              Expanded(child: _infoBox(_date(date))),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _infoBox(_hours(entry.schedule[date]!)),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 10),
                    ],

                    const SizedBox(height: 12),
                    _field('Nama Kegiatan', _activityController, 'Ketik disini'),
                    const SizedBox(height: 14),
                    _field('Nama PIC', _picController, 'Ketik disini'),
                    const SizedBox(height: 14),
                    _field(
                      'No telepon PIC',
                      _phoneController,
                      '+62 8XX - XXXX - XXXX',
                      phone: true,
                    ),

                    const SizedBox(height: 20),
                    const Text(
                      'List Barang',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),

                    for (final entry in entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: entry.item.effectiveImage.isEmpty
                                  ? const SizedBox(
                                      width: 45,
                                      height: 45,
                                      child: Icon(Icons.inventory_2),
                                    )
                                  : entry.item.isNetworkImage
                                      ? Image.network(
                                          entry.item.effectiveImage,
                                          width: 45,
                                          height: 45,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) =>
                                              const SizedBox(
                                            width: 45,
                                            height: 45,
                                            child: Icon(Icons.inventory_2),
                                          ),
                                        )
                                      : Image.asset(
                                          entry.item.effectiveImage,
                                          width: 45,
                                          height: 45,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) =>
                                              const SizedBox(
                                            width: 45,
                                            height: 45,
                                            child: Icon(Icons.inventory_2),
                                          ),
                                        ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    entry.item.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    entry.unitCode,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Hapus unit',
                              onPressed: () {
                                _cartController.removeUnit(
                                  entry.item.id,
                                  entry.unitCode,
                                );
                              },
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _button(
                            'Batal',
                            Colors.red,
                            () => Navigator.pop(context),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _button(
                            'Edit',
                            const Color(0xFFFFC928),
                            () => Navigator.pop(context),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _button(
                            _borrowingController.isSubmitting
                                ? 'Mengirim...'
                                : 'Pinjam',
                            Colors.green,
                            (entries.isEmpty ||
                                    _borrowingController.isSubmitting)
                                ? null
                                : _submit,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoBox(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F0F0),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(text, style: const TextStyle(fontSize: 11)),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller,
    String hint, {
    bool phone = false,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: phone ? TextInputType.phone : TextInputType.name,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFFF0F0F0),
        border: InputBorder.none,
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Wajib diisi';
        }
        if (phone) {
          final digits = value.replaceAll(RegExp(r'\D'), '');
          if (digits.length < 10 || digits.length > 15) {
            return 'Nomor telepon tidak valid';
          }
        }
        return null;
      },
    );
  }

  Widget _button(String title, Color color, VoidCallback? onPressed) {
    return SizedBox(
      height: 36,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: color,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey,
        ),
        child: Text(title, style: const TextStyle(fontSize: 12)),
      ),
    );
  }
}

class _InventoryBookingFormScreenState
    extends State<InventoryBookingFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _activityController = TextEditingController();
  final _picController = TextEditingController();
  final _phoneController = TextEditingController();

  final SidebarController _sidebarController = SidebarController();
  late final InventoryBorrowingController _borrowingController;
  late final bool _ownsController;

  static const Color red = Color(0xFFD90000);
  static const Color yellow = Color(0xFFFFC928);
  static const Color green = Color(0xFF00B529);

  InventoryUnit? get _resolvedUnit =>
      widget.unit ??
      widget.item.units
          .where((u) => u.code == widget.unitCode)
          .cast<InventoryUnit?>()
          .firstOrNull;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _borrowingController = widget.controller ?? InventoryBorrowingController();
    _borrowingController.addListener(_onChanged);
    _sidebarController.selectMenu(2);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _borrowingController.removeListener(_onChanged);
    if (_ownsController) {
      _borrowingController.dispose();
    }
    _activityController.dispose();
    _picController.dispose();
    _phoneController.dispose();
    _sidebarController.dispose();
    super.dispose();
  }

  // =====================================
  // FORMAT TANGGAL DAN JAM
  // =====================================

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  String _formatTime(int hour) {
    return '${hour.toString().padLeft(2, '0')}.00';
  }

  // Menggabungkan jam berurutan menjadi rentang.
  // Contoh: 13,14,15,16 -> 13.00 - 17.00
  String _formatHours(List<int> hours) {
    if (hours.isEmpty) return '-';

    final sorted = hours.toSet().toList()..sort();
    final ranges = <String>[];

    int start = sorted.first;
    int end = start + 1;

    for (final hour in sorted.skip(1)) {
      if (hour == end) {
        end = hour + 1;
      } else {
        ranges.add('${_formatTime(start)} - ${_formatTime(end)}');

        start = hour;
        end = hour + 1;
      }
    }

    ranges.add('${_formatTime(start)} - ${_formatTime(end)}');

    return ranges.join(', ');
  }

  // =====================================
  // NAVIGASI
  // =====================================

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _handleMenuSelected(int index) {
    _sidebarController.closeSidebar();

    if (index == 2) {
      Navigator.of(context).pop();
      return;
    }

    if (index == 0) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }

    if (index == 1) {
      Navigator.of(context).pushNamed('/rooms');
      return;
    }

    if (index == 4) {
      Navigator.of(context).pushNamed('/booking-history');
      return;
    }

    _showMessage('Halaman belum tersedia.');
  }

  void _goBack() {
    Navigator.of(context).pop();
  }

  void _editSchedule() {
    // Kembali ke pemilihan jam.
    // Data yang dipilih tetap ada di halaman sebelumnya.
    Navigator.of(context).pop();
  }

  Future<void> _removeItem() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Barang'),
          content: Text(
            'Hapus ${widget.item.name} '
            '(${widget.unitCode}) dari pengajuan?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Hapus', style: TextStyle(color: red)),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    // Saat ini hanya ada satu item.
    // Menghapusnya membatalkan form.
    Navigator.of(context).pop();
  }

  Future<void> _submitBooking() async {
    if (_borrowingController.isSubmitting) return;
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (widget.selectedSchedule.isEmpty ||
        widget.selectedSchedule.values.any((hours) => hours.isEmpty)) {
      _showMessage('Jadwal peminjaman belum lengkap.');
      return;
    }

    final unitId = _resolvedUnit?.id ?? 0;
    if (unitId <= 0) {
      _showMessage('ID unit barang tidak valid.');
      return;
    }

    final slotStrings = <String>[];
    final seen = <String>{};
    final dates = widget.selectedSchedule.keys.toList()..sort();
    for (final date in dates) {
      final dateStr = formatDateKey(date);
      final hours = widget.selectedSchedule[date]!.toSet().toList()..sort();
      for (final h in hours) {
        final s = '${dateStr}T${h.toString().padLeft(2, '0')}:00';
        if (seen.add(s)) slotStrings.add(s);
      }
    }

    final req = ItemBorrowingRequest(
      activityName: _activityController.text.trim(),
      picName: _picController.text.trim(),
      picPhone: _phoneController.text.trim(),
      units: [
        ItemBorrowingUnitRequest(itemUnitId: unitId, slots: slotStrings),
      ],
    );

    final result = await _borrowingController.submitBorrowing(req);
    if (!mounted) return;

    if (result != null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => InventoryBookingSuccessScreen(result: result),
        ),
      );
      return;
    }

    final msg = _borrowingController.errorMessage ??
        'Gagal mengajukan peminjaman barang.';
    if (_borrowingController.isConflictError) {
      await showDialog<void>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: Text(
            _borrowingController.isOverdueConflict
                ? 'Unit Belum Dikembalikan'
                : 'Jadwal Bentrok',
          ),
          content: Text(msg),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Pilih Ulang Jadwal'),
            ),
          ],
        ),
      );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
      return;
    }

    _showMessage(msg);
  }

  // =====================================
  // HALAMAN UTAMA
  // =====================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),

      appBar: HomeAppBar(
        onMenuPressed: _sidebarController.openSidebar,
      ),

      body: Stack(
        children: [
          Column(
            children: [
              _buildPageTitle(),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 30),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: _buildBookingCard(),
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

  // =====================================
  // JUDUL INFORMASI PEMINJAMAN
  // =====================================

  Widget _buildPageTitle() {
    return Container(
      width: double.infinity,
      color: const Color(0xFFF8F8F8),
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: _goBack,
            icon: const Icon(Icons.arrow_back, color: Colors.black),
          ),
          const SizedBox(width: 4),
          const Text(
            'Informasi Peminjaman',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  // =====================================
  // CARD FORM BOOKING
  // =====================================

  Widget _buildBookingCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildScheduleInformation(),

            const SizedBox(height: 24),

            _buildTextField(
              label: 'Nama Kegiatan',
              hint: 'Ketik disini',
              controller: _activityController,
            ),

            const SizedBox(height: 17),

            _buildTextField(
              label: 'Nama PIC',
              hint: 'Ketik disini',
              controller: _picController,
            ),

            const SizedBox(height: 17),

            _buildTextField(
              label: 'No telepon PIC',
              hint: '+62 8XX - XXXX - XXXX',
              controller: _phoneController,
              isPhone: true,
            ),

            const SizedBox(height: 20),

            const Text(
              'List Barang',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.black,
              ),
            ),

            const SizedBox(height: 8),

            _buildItemList(),

            const SizedBox(height: 30),

            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  // =====================================
  // INFORMASI TANGGAL DAN PUKUL
  // =====================================

  Widget _buildScheduleInformation() {
    final dates = widget.selectedSchedule.keys.toList()..sort();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tanggal',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              ),

              const SizedBox(height: 5),

              ...dates.map((date) => _buildInfoBox(_formatDate(date))),
            ],
          ),
        ),

        const SizedBox(width: 16),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pukul',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              ),

              const SizedBox(height: 5),

              ...dates.map(
                (date) =>
                    _buildInfoBox(_formatHours(widget.selectedSchedule[date]!)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoBox(String value) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 28),
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F0F0),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        value,
        style: const TextStyle(fontSize: 11, color: Colors.black87),
      ),
    );
  }

  // =====================================
  // INPUT FORM
  // =====================================

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    bool isPhone = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),

        const SizedBox(height: 6),

        TextFormField(
          controller: controller,
          keyboardType: isPhone ? TextInputType.phone : TextInputType.name,
          inputFormatters: isPhone
              ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]'))]
              : null,
          style: const TextStyle(fontSize: 12),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFFAAAAAA), fontSize: 12),
            filled: true,
            fillColor: const Color(0xFFF0F0F0),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(5),
              borderSide: BorderSide.none,
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Wajib diisi';
            }

            if (isPhone) {
              final digits = value.replaceAll(RegExp(r'\D'), '');

              if (digits.length < 10 || digits.length > 15) {
                return 'Masukkan nomor telepon yang valid';
              }
            }

            return null;
          },
        ),
      ],
    );
  }

  // =====================================
  // LIST BARANG
  // =====================================

  Widget _buildItemList() {
    return Row(
      children: [
        // Garis dan titik seperti pada Figma
        Column(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Color(0xFF333333),
                shape: BoxShape.circle,
              ),
            ),
            Container(width: 2, height: 35, color: const Color(0xFF333333)),
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Color(0xFF333333),
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(9),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.13),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: widget.item.effectiveImage.isEmpty
                      ? const SizedBox(
                          width: 48,
                          height: 48,
                          child: Icon(Icons.inventory_2),
                        )
                      : widget.item.isNetworkImage
                          ? Image.network(
                              widget.item.effectiveImage,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) {
                                return const SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: Icon(Icons.inventory_2),
                                );
                              },
                            )
                          : Image.asset(
                              widget.item.effectiveImage,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) {
                                return const SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: Icon(Icons.inventory_2),
                                );
                              },
                            ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.item.name,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        widget.unitCode,
                        style: const TextStyle(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(width: 8),

        IconButton(
          onPressed: _removeItem,
          tooltip: 'Hapus barang',
          icon: const Icon(Icons.delete_outline, color: Colors.red, size: 23),
        ),
      ],
    );
  }

  // =====================================
  // TOMBOL BAWAH
  // =====================================

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(child: _buildButton('Batal', red, Colors.white, _goBack)),

        const SizedBox(width: 16),

        Expanded(
          child: _buildButton('Edit', yellow, Colors.white, _editSchedule),
        ),

        const SizedBox(width: 16),

        Expanded(
          child: _buildButton(
            _borrowingController.isSubmitting ? 'Mengirim...' : 'Pinjam',
            green,
            Colors.white,
            _borrowingController.isSubmitting ? null : _submitBooking,
          ),
        ),
      ],
    );
  }

  Widget _buildButton(
    String label,
    Color background,
    Color foreground,
    VoidCallback? onPressed,
  ) {
    return SizedBox(
      height: 34,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: background,
          foregroundColor: foreground,
          elevation: 3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
