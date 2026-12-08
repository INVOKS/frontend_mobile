import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../sidebar/sidebar.dart';
import '../../models/booking_history.dart';
import '../../models/item_booking_history.dart';
import '../../viewmodels/booking_history_controller.dart';

class BookingHistoryDetailScreen extends StatefulWidget {
  const BookingHistoryDetailScreen.room({
    super.key,
    required int roomBookingId,
    BookingHistory? initialRoomBooking,
    this.onRoomUpdated,
    this.controller,
  })  : _roomBookingId = roomBookingId,
        _initialRoomBooking = initialRoomBooking,
        _itemBorrowingId = null,
        _initialItemBorrowing = null,
        onItemUpdated = null;

  const BookingHistoryDetailScreen.item({
    super.key,
    required int itemBorrowingId,
    ItemBookingHistory? initialItemBorrowing,
    this.onItemUpdated,
    this.controller,
  })  : _itemBorrowingId = itemBorrowingId,
        _initialItemBorrowing = initialItemBorrowing,
        _roomBookingId = null,
        _initialRoomBooking = null,
        onRoomUpdated = null;

  final int? _roomBookingId;
  final BookingHistory? _initialRoomBooking;
  final void Function(BookingHistory)? onRoomUpdated;

  final int? _itemBorrowingId;
  final ItemBookingHistory? _initialItemBorrowing;
  final void Function(ItemBookingHistory)? onItemUpdated;

  final BookingHistoryDetailController? controller;

  @override
  State<BookingHistoryDetailScreen> createState() =>
      _BookingHistoryDetailScreenState();
}

class _BookingHistoryDetailScreenState
    extends State<BookingHistoryDetailScreen> {
  late final BookingHistoryDetailController _controller;
  late final bool _ownsController;

  bool get _isRoom => widget._roomBookingId != null;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? BookingHistoryDetailController();
    _controller.addListener(_onChanged);
    _load();
  }

  void _load() {
    if (_isRoom) {
      _controller.loadRoomBooking(
        widget._roomBookingId!,
        initial: widget._initialRoomBooking,
      );
    } else if (widget._itemBorrowingId != null) {
      _controller.loadItemBorrowing(
        widget._itemBorrowingId!,
        initial: widget._initialItemBorrowing,
      );
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  Future<void> _confirmAndCancel() async {
    if (_controller.isCancelling) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan Peminjaman'),
        content: const Text(
          'Batalkan booking ini? Jadwal akan dilepas dan tidak bisa dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Tidak'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Ya, Batalkan',
              style: TextStyle(
                color: Color(0xFFDC2626),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    String? successMessage;
    if (_isRoom && _controller.roomBooking != null) {
      successMessage = await _controller.cancelRoomBooking(
        _controller.roomBooking!.id,
        onUpdated: widget.onRoomUpdated,
      );
    } else if (!_isRoom && _controller.itemBorrowing != null) {
      successMessage = await _controller.cancelItemBorrowing(
        _controller.itemBorrowing!.id,
        onUpdated: widget.onItemUpdated,
      );
    }

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    if (successMessage != null) {
      messenger.showSnackBar(SnackBar(content: Text(successMessage)));
    } else if (_controller.cancelError != null) {
      messenger.showSnackBar(SnackBar(content: Text(_controller.cancelError!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SidebarScaffold(
      selectedMenuIndex: 4,
      currentRouteIndex: -1,
      backgroundColor: AppColors.background,
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_controller.state == BookingHistoryLoadState.loading &&
        _controller.roomBooking == null &&
        _controller.itemBorrowing == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_controller.state == BookingHistoryLoadState.error &&
        _controller.roomBooking == null &&
        _controller.itemBorrowing == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _controller.errorMessage ?? 'Gagal memuat detail peminjaman.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _load,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back, color: Colors.black),
              ),
              Expanded(
                child: Text(
                  _isRoom
                      ? 'Detail Peminjaman Ruangan'
                      : 'Detail Peminjaman Barang',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_isRoom && _controller.roomBooking != null)
            _buildRoomDetail(_controller.roomBooking!)
          else if (!_isRoom && _controller.itemBorrowing != null)
            _buildItemDetail(_controller.itemBorrowing!)
          else
            const Center(child: Text('Data tidak ditemukan.')),
        ],
      ),
    );
  }

  Widget _buildRoomDetail(BookingHistory b) {
    final info = b.statusInfo;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  b.bookingId,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _statusBadge(info),
            ],
          ),
          const Divider(height: 24),
          _row('Kegiatan', b.activityName),
          if (b.activityDescription != null &&
              b.activityDescription!.isNotEmpty)
            _row('Deskripsi', b.activityDescription!),
          if (b.organizer != null && b.organizer!.isNotEmpty)
            _row('Penyelenggara', b.organizer!),
          if (b.participantCount != null)
            _row('Peserta', '${b.participantCount} orang'),
          if (b.picName != null && b.picName!.isNotEmpty)
            _row('Nama PIC', b.picName!),
          if (b.picPhone != null && b.picPhone!.isNotEmpty)
            _row('Telepon PIC', b.picPhone!),
          _row('Gedung', b.building),
          _row(
            'Ruangan',
            b.roomCode != null ? '${b.room} (${b.roomCode})' : b.room,
          ),
          _row('Lantai', b.floor),
          _row('Kapasitas', '${b.capacity} orang'),
          if (b.createdAt != null)
            _row('Dibuat pada', formatCreatedAtWib(b.createdAt)),
          const Divider(height: 24),
          const Text(
            'Jadwal Peminjaman',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (b.isCancelled)
            const Text(
              'Jadwal dilepas karena dibatalkan',
              style: TextStyle(
                fontSize: 13,
                fontStyle: FontStyle.italic,
                color: Color(0xFF64748B),
              ),
            )
          else if (b.mergedSchedules.isNotEmpty)
            for (final day in b.mergedSchedules)
              _row(day.dateDisplay, day.timeRangeDisplay)
          else
            _row('Waktu', '${b.startTime} - ${b.endTime}'),
          if (b.canCancel) ...[
            const SizedBox(height: 20),
            _buildCancelButton(),
          ],
        ],
      ),
    );
  }

  Widget _buildItemDetail(ItemBookingHistory b) {
    final info = b.statusInfo;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  b.bookingId,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _statusBadge(info),
            ],
          ),
          if (b.effectiveHasOverdueUnits) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEBEE),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Terdapat unit yang terlambat dikembalikan.',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.red,
                ),
              ),
            ),
          ],
          const Divider(height: 24),
          if (b.activityName.isNotEmpty) _row('Kegiatan', b.activityName),
          if (b.picName != null && b.picName!.isNotEmpty)
            _row('Nama PIC', b.picName!),
          if (b.picPhone != null && b.picPhone!.isNotEmpty)
            _row('Telepon PIC', b.picPhone!),
          if (b.createdAt != null)
            _row('Dibuat pada', formatCreatedAtWib(b.createdAt)),
          const Divider(height: 24),
          const Text(
            'Daftar Unit & Jadwal',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          for (final unit in b.items)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: unit.effectiveIsOverdue
                      ? Colors.red.shade300
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${unit.name} (${unit.unitCode})',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        unit.unitStatusLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: unit.isCancelled || unit.effectiveIsOverdue
                              ? const Color(0xFFB91C1C)
                              : unit.returnStatus == 'returned'
                                  ? Colors.green
                                  : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (b.isCancelled || unit.isCancelled)
                    const Text(
                      'Jadwal dilepas karena dibatalkan',
                      style: TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: Color(0xFF64748B),
                      ),
                    )
                  else if (unit.mergedSchedules.isNotEmpty)
                    for (final day in unit.mergedSchedules)
                      Text(
                        '${day.dateDisplay}: ${day.timeRangeDisplay}',
                        style: const TextStyle(fontSize: 12),
                      )
                  else
                    Text(
                      '${b.startTime} - ${b.endTime}',
                      style: const TextStyle(fontSize: 12),
                    ),
                ],
              ),
            ),
          if (b.canCancel) ...[
            const SizedBox(height: 12),
            _buildCancelButton(),
          ],
        ],
      ),
    );
  }

  Widget _buildCancelButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: _controller.isCancelling ? null : _confirmAndCancel,
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFDC2626),
          side: const BorderSide(color: Color(0xFFDC2626)),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: _controller.isCancelling
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFFDC2626),
                ),
              )
            : const Text(
                'Batalkan',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
      ),
    );
  }

  Widget _statusBadge(BookingStatusInfo info) {
    final bg = info.isOverdue || info.isCancelled
        ? const Color(0xFFFEE2E2)
        : info.isOngoing
            ? const Color(0xFFDBEAFE)
            : info.isUpcomingBucket
                ? const Color(0xFFFEF3C7)
                : const Color(0xFFE2E8F0);
    final fg = info.isOverdue || info.isCancelled
        ? const Color(0xFFB91C1C)
        : info.isOngoing
            ? const Color(0xFF1D4ED8)
            : const Color(0xFF0F172A);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        info.label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
