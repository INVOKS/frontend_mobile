import '../../inventory/models/inventory_item.dart';
import 'booking_history.dart';

/// Satu jenis/unit barang yang tercatat dalam transaksi peminjaman.
class ItemBookingDetail {
  const ItemBookingDetail({
    required this.name,
    required this.unitCode,
    this.imagePath = '',
    this.imageUrl,
    this.quantity = 1,
    this.itemUnitId = 0,
    this.headerStatus = '',
    this.returnStatus,
    this.isOverdue = false,
    this.returnedAt,
    this.returnCondition,
    this.returnNotes,
    this.slots = const [],
    this.mergedSchedules = const [],
  });

  final String name;
  final String unitCode;
  final String imagePath;
  final String? imageUrl;
  final int quantity;
  final int itemUnitId;
  final String headerStatus;
  final String? returnStatus;
  final bool isOverdue;
  final String? returnedAt;
  final String? returnCondition;
  final String? returnNotes;
  final List<ItemBorrowingSlotResult> slots;
  final List<MergedScheduleDay> mergedSchedules;

  bool get isCancelled => headerStatus.trim().toLowerCase() == 'cancelled';

  bool get effectiveIsOverdue => !isCancelled && isOverdue;

  String get effectiveImage =>
      (imageUrl != null && imageUrl!.trim().isNotEmpty)
          ? imageUrl!.trim()
          : imagePath;

  bool get isNetworkImage =>
      effectiveImage.startsWith('http://') ||
      effectiveImage.startsWith('https://');

  String get unitStatusLabel => mapItemUnitStatus(
        headerStatus: headerStatus,
        returnStatus: returnStatus,
        isOverdue: isOverdue,
      );

  ItemBookingDetail copyWith({
    String? headerStatus,
    bool? isOverdue,
    List<ItemBorrowingSlotResult>? slots,
    List<MergedScheduleDay>? mergedSchedules,
  }) {
    return ItemBookingDetail(
      name: name,
      unitCode: unitCode,
      imagePath: imagePath,
      imageUrl: imageUrl,
      quantity: quantity,
      itemUnitId: itemUnitId,
      headerStatus: headerStatus ?? this.headerStatus,
      returnStatus: returnStatus,
      isOverdue: isOverdue ?? this.isOverdue,
      returnedAt: returnedAt,
      returnCondition: returnCondition,
      returnNotes: returnNotes,
      slots: slots ?? this.slots,
      mergedSchedules: mergedSchedules ?? this.mergedSchedules,
    );
  }

  factory ItemBookingDetail.fromUnitResult(
    ItemBorrowingUnitResult u, {
    String headerStatus = '',
    Map<String, dynamic>? rawUnitJson,
  }) {
    final isHeaderCancelled = headerStatus.trim().toLowerCase() == 'cancelled';
    final merged = mergeIsoSlotsByDate(u.slots.map((s) => s.startAt).toList());
    return ItemBookingDetail(
      name: (u.itemName != null && u.itemName!.isNotEmpty)
          ? u.itemName!
          : u.inventoryCode,
      unitCode: u.inventoryCode,
      imageUrl: u.itemImageUrl,
      quantity: 1,
      itemUnitId: u.itemUnitId,
      headerStatus: headerStatus,
      returnStatus: u.returnStatus,
      isOverdue: isHeaderCancelled ? false : u.isOverdue,
      returnedAt: (rawUnitJson?['returnedAt'] as String?)?.trim(),
      returnCondition: (rawUnitJson?['returnCondition'] as String?)?.trim(),
      returnNotes: (rawUnitJson?['returnNotes'] as String?)?.trim(),
      slots: u.slots,
      mergedSchedules: merged,
    );
  }
}

/// Data riwayat peminjaman barang, terpisah dari keranjang yang belum dipinjam.
class ItemBookingHistory {
  const ItemBookingHistory({
    this.id = 0,
    required this.bookingId,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.status,
    required this.items,
    this.rawStatus = '',
    this.timeStatus,
    this.hasOverdueUnits = false,
    this.activityName = '',
    this.picName,
    this.picPhone,
    this.createdAt,
    this.mergedSchedules = const [],
  });

  final int id;
  final String bookingId;
  final DateTime date;
  final String startTime;
  final String endTime;
  final BookingStatus status;
  final List<ItemBookingDetail> items;
  final String rawStatus;
  final String? timeStatus;
  final bool hasOverdueUnits;
  final String activityName;
  final String? picName;
  final String? picPhone;
  final DateTime? createdAt;
  final List<MergedScheduleDay> mergedSchedules;

  BookingStatusInfo get statusInfo => mapBookingStatus(
        status: rawStatus.isNotEmpty
            ? rawStatus
            : (status == BookingStatus.completed ? 'completed' : 'booked'),
        timeStatus: timeStatus ??
            (status == BookingStatus.completed ? 'completed' : 'upcoming'),
        hasOverdueUnits: hasOverdueUnits,
        isItemBorrowing: true,
      );

  bool get isCancelled => statusInfo.isCancelled;

  bool get effectiveHasOverdueUnits => !isCancelled && hasOverdueUnits;

  bool get canCancel =>
      rawStatus.trim().toLowerCase() == 'booked' &&
      timeStatus?.trim().toLowerCase() == 'upcoming' &&
      items.isNotEmpty &&
      items.every(
        (u) => (u.returnStatus?.trim().toLowerCase() ?? 'borrowed') == 'borrowed',
      );

  ItemBookingHistory copyWith({
    BookingStatus? status,
    String? rawStatus,
    String? timeStatus,
    bool? hasOverdueUnits,
    List<ItemBookingDetail>? items,
    List<MergedScheduleDay>? mergedSchedules,
  }) {
    return ItemBookingHistory(
      id: id,
      bookingId: bookingId,
      date: date,
      startTime: startTime,
      endTime: endTime,
      status: status ?? this.status,
      items: items ?? this.items,
      rawStatus: rawStatus ?? this.rawStatus,
      timeStatus: timeStatus ?? this.timeStatus,
      hasOverdueUnits: hasOverdueUnits ?? this.hasOverdueUnits,
      activityName: activityName,
      picName: picName,
      picPhone: picPhone,
      createdAt: createdAt,
      mergedSchedules: mergedSchedules ?? this.mergedSchedules,
    );
  }

  factory ItemBookingHistory.fromJson(Map<String, dynamic> json) {
    final borrowingResult = ItemBorrowingResult.fromJson(json);
    final rawUnits = json['units'] is List ? json['units'] as List : const [];
    final isHeaderCancelled =
        borrowingResult.status.trim().toLowerCase() == 'cancelled';

    final details = <ItemBookingDetail>[];
    final allStartAts = <String>[];
    for (var i = 0; i < borrowingResult.units.length; i++) {
      final u = borrowingResult.units[i];
      final rawUnit = i < rawUnits.length && rawUnits[i] is Map<String, dynamic>
          ? rawUnits[i] as Map<String, dynamic>
          : null;
      details.add(
        ItemBookingDetail.fromUnitResult(
          u,
          headerStatus: borrowingResult.status,
          rawUnitJson: rawUnit,
        ),
      );
      for (final s in u.slots) {
        allStartAts.add(s.startAt);
      }
    }

    final merged = mergeIsoSlotsByDate(allStartAts);
    DateTime date = DateTime.now();
    if (merged.isNotEmpty) {
      final parts = merged.first.dateIso.split('-');
      if (parts.length == 3) {
        date = DateTime(
          int.tryParse(parts[0]) ?? 2026,
          int.tryParse(parts[1]) ?? 1,
          int.tryParse(parts[2]) ?? 1,
        );
      }
    }

    final firstHour =
        merged.isNotEmpty && merged.first.hours.isNotEmpty
            ? merged.first.hours.first
            : 0;
    final lastHour =
        merged.isNotEmpty && merged.last.hours.isNotEmpty
            ? merged.last.hours.last + 1
            : 0;

    final statusInfo = mapBookingStatus(
      status: borrowingResult.status,
      timeStatus: borrowingResult.timeStatus,
      hasOverdueUnits: isHeaderCancelled ? false : borrowingResult.hasOverdueUnits,
      isItemBorrowing: true,
    );

    final createdAtRaw = json['createdAt'] as String?;
    final createdAt =
        createdAtRaw != null ? DateTime.tryParse(createdAtRaw) : null;

    return ItemBookingHistory(
      id: borrowingResult.id,
      bookingId: borrowingResult.borrowingCode.isNotEmpty
          ? borrowingResult.borrowingCode
          : '#${borrowingResult.id}',
      date: date,
      startTime: merged.isNotEmpty
          ? '${firstHour.toString().padLeft(2, '0')}.00'
          : '-',
      endTime: merged.isNotEmpty
          ? '${lastHour.toString().padLeft(2, '0')}.00'
          : '-',
      status: statusInfo.isUpcomingBucket
          ? BookingStatus.upcoming
          : BookingStatus.completed,
      items: details,
      rawStatus: borrowingResult.status,
      timeStatus: borrowingResult.timeStatus,
      hasOverdueUnits: isHeaderCancelled ? false : borrowingResult.hasOverdueUnits,
      activityName: borrowingResult.activityName,
      picName: borrowingResult.picName,
      picPhone: borrowingResult.picPhone,
      createdAt: createdAt,
      mergedSchedules: merged,
    );
  }
}
