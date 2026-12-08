import '../../room/models/room.dart';

enum BookingStatus { upcoming, completed }

class BookingStatusInfo {
  const BookingStatusInfo({
    required this.label,
    required this.isUpcomingBucket,
    this.isOngoing = false,
    this.isCancelled = false,
    this.isOverdue = false,
  });

  final String label;
  final bool isUpcomingBucket;
  final bool isOngoing;
  final bool isCancelled;
  final bool isOverdue;
}

BookingStatusInfo mapBookingStatus({
  required String status,
  String? timeStatus,
  bool hasOverdueUnits = false,
  bool isItemBorrowing = false,
}) {
  final normStatus = status.trim().toLowerCase();
  final normTime = timeStatus?.trim().toLowerCase();

  if (normStatus == 'cancelled' || normTime == 'cancelled') {
    return const BookingStatusInfo(
      label: 'Dibatalkan',
      isUpcomingBucket: false,
      isCancelled: true,
    );
  }

  if (isItemBorrowing) {
    if (normStatus == 'completed') {
      return const BookingStatusInfo(
        label: 'Dikembalikan',
        isUpcomingBucket: false,
      );
    }
    if (hasOverdueUnits) {
      return const BookingStatusInfo(
        label: 'Terlambat',
        isUpcomingBucket: true,
        isOngoing: true,
        isOverdue: true,
      );
    }
    if (normTime == 'completed') {
      return const BookingStatusInfo(
        label: 'Dikembalikan',
        isUpcomingBucket: false,
      );
    }
    if (normTime == 'ongoing') {
      return const BookingStatusInfo(
        label: 'Dipinjam',
        isUpcomingBucket: true,
        isOngoing: true,
      );
    }
    return const BookingStatusInfo(
      label: 'Akan datang',
      isUpcomingBucket: true,
    );
  }

  if (normTime == 'ongoing') {
    return const BookingStatusInfo(
      label: 'Berlangsung',
      isUpcomingBucket: true,
      isOngoing: true,
    );
  }
  if (normTime == 'completed') {
    return const BookingStatusInfo(
      label: 'Selesai',
      isUpcomingBucket: false,
    );
  }
  return const BookingStatusInfo(
    label: 'Akan datang',
    isUpcomingBucket: true,
  );
}

String mapItemUnitStatus({
  String? headerStatus,
  required String? returnStatus,
  required bool isOverdue,
}) {
  if (headerStatus?.trim().toLowerCase() == 'cancelled') {
    return 'Dibatalkan';
  }
  if (returnStatus?.trim().toLowerCase() == 'returned') {
    return 'Dikembalikan';
  }
  if (isOverdue) {
    return 'Terlambat dikembalikan';
  }
  return 'Dipinjam';
}

class MergedScheduleDay {
  const MergedScheduleDay({
    required this.dateIso,
    required this.dateDisplay,
    required this.timeRangeDisplay,
    required this.hours,
  });

  final String dateIso;
  final String dateDisplay;
  final String timeRangeDisplay;
  final List<int> hours;
}

String _formatDateIsoToDisplay(String dateIso) {
  final parts = dateIso.split('-');
  if (parts.length == 3) {
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }
  return dateIso;
}

String _formatHourDot(int hour) => '${hour.toString().padLeft(2, '0')}.00';

String mergeHoursToRangeText(List<int> hours) {
  if (hours.isEmpty) return '-';
  final sorted = hours.toSet().toList()..sort();
  final ranges = <String>[];

  var start = sorted.first;
  var end = start + 1;
  for (final h in sorted.skip(1)) {
    if (h == end) {
      end++;
    } else {
      ranges.add('${_formatHourDot(start)} - ${_formatHourDot(end)}');
      start = h;
      end = h + 1;
    }
  }
  ranges.add('${_formatHourDot(start)} - ${_formatHourDot(end)}');
  return ranges.join(', ');
}

List<MergedScheduleDay> mergeIsoSlotsByDate(List<String> startAtList) {
  if (startAtList.isEmpty) return const [];

  final byDate = <String, List<int>>{};
  for (final startAt in startAtList) {
    if (startAt.trim().isEmpty) continue;
    final dateIso = extractDateFromIsoSlot(startAt);
    final hour = extractHourFromIsoSlot(startAt);
    byDate.putIfAbsent(dateIso, () => []).add(hour);
  }

  final sortedDates = byDate.keys.toList()..sort();
  return [
    for (final dateIso in sortedDates)
      MergedScheduleDay(
        dateIso: dateIso,
        dateDisplay: _formatDateIsoToDisplay(dateIso),
        timeRangeDisplay: mergeHoursToRangeText(byDate[dateIso]!),
        hours: byDate[dateIso]!.toSet().toList()..sort(),
      ),
  ];
}

DateTime _parseDateIsoOnly(String dateIso) {
  final parts = dateIso.split('-');
  if (parts.length == 3) {
    final y = int.tryParse(parts[0]) ?? 2026;
    final m = int.tryParse(parts[1]) ?? 1;
    final d = int.tryParse(parts[2]) ?? 1;
    return DateTime(y, m, d);
  }
  return DateTime.now();
}

String formatCreatedAtWib(DateTime? utcDateTime) {
  if (utcDateTime == null) return '-';
  final wib = utcDateTime.toUtc().add(const Duration(hours: 7));
  final d = wib.day.toString().padLeft(2, '0');
  final m = wib.month.toString().padLeft(2, '0');
  final hh = wib.hour.toString().padLeft(2, '0');
  final mm = wib.minute.toString().padLeft(2, '0');
  return '$d/$m/${wib.year} $hh:$mm WIB';
}

class BookingHistory {
  final int id;
  final String bookingId;
  final DateTime startDate;
  final DateTime endDate;
  final String startTime;
  final String endTime;
  final String building;
  final String room;
  final String? roomCode;
  final String floor;
  final int capacity;
  final String activityName;
  final String? activityDescription;
  final String? organizer;
  final int? participantCount;
  final String? picName;
  final String? picPhone;
  final BookingStatus status;
  final String rawStatus;
  final String? timeStatus;
  final DateTime? createdAt;
  final List<RoomBookingSlotResult> slots;
  final List<MergedScheduleDay> mergedSchedules;

  const BookingHistory({
    this.id = 0,
    required this.bookingId,
    required this.startDate,
    required this.endDate,
    required this.startTime,
    required this.endTime,
    required this.building,
    required this.room,
    this.roomCode,
    required this.floor,
    required this.capacity,
    required this.activityName,
    this.activityDescription,
    this.organizer,
    this.participantCount,
    this.picName,
    this.picPhone,
    required this.status,
    this.rawStatus = '',
    this.timeStatus,
    this.createdAt,
    this.slots = const [],
    this.mergedSchedules = const [],
  });

  BookingStatusInfo get statusInfo => mapBookingStatus(
        status: rawStatus.isNotEmpty
            ? rawStatus
            : (status == BookingStatus.completed ? 'completed' : 'booked'),
        timeStatus: timeStatus ??
            (status == BookingStatus.completed ? 'completed' : 'upcoming'),
      );

  bool get isCancelled => statusInfo.isCancelled;

  bool get canCancel =>
      rawStatus.trim().toLowerCase() == 'booked' &&
      timeStatus?.trim().toLowerCase() == 'upcoming';

  BookingHistory copyWith({
    BookingStatus? status,
    String? rawStatus,
    String? timeStatus,
    List<RoomBookingSlotResult>? slots,
    List<MergedScheduleDay>? mergedSchedules,
  }) {
    return BookingHistory(
      id: id,
      bookingId: bookingId,
      startDate: startDate,
      endDate: endDate,
      startTime: startTime,
      endTime: endTime,
      building: building,
      room: room,
      roomCode: roomCode,
      floor: floor,
      capacity: capacity,
      activityName: activityName,
      activityDescription: activityDescription,
      organizer: organizer,
      participantCount: participantCount,
      picName: picName,
      picPhone: picPhone,
      status: status ?? this.status,
      rawStatus: rawStatus ?? this.rawStatus,
      timeStatus: timeStatus ?? this.timeStatus,
      createdAt: createdAt,
      slots: slots ?? this.slots,
      mergedSchedules: mergedSchedules ?? this.mergedSchedules,
    );
  }

  factory BookingHistory.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as num?)?.toInt() ?? 0;
    final code = (json['bookingCode'] as String?)?.trim() ?? '#$id';
    final rawStatus = (json['status'] as String?)?.trim() ?? 'booked';
    final timeStatus = (json['timeStatus'] as String?)?.trim();

    final roomMap = json['room'] is Map<String, dynamic>
        ? json['room'] as Map<String, dynamic>
        : null;
    final buildingMap = roomMap?['building'] is Map<String, dynamic>
        ? roomMap!['building'] as Map<String, dynamic>
        : null;

    final rawSlots = json['slots'];
    final parsedSlots = <RoomBookingSlotResult>[];
    if (rawSlots is List) {
      for (final s in rawSlots) {
        if (s is Map<String, dynamic>) {
          parsedSlots.add(RoomBookingSlotResult.fromJson(s));
        }
      }
    }

    final merged = mergeIsoSlotsByDate(
      parsedSlots.map((s) => s.startAt).toList(),
    );

    final startDate = merged.isNotEmpty
        ? _parseDateIsoOnly(merged.first.dateIso)
        : DateTime.now();
    final endDate = merged.isNotEmpty
        ? _parseDateIsoOnly(merged.last.dateIso)
        : startDate;

    final firstHour =
        merged.isNotEmpty && merged.first.hours.isNotEmpty
            ? merged.first.hours.first
            : 0;
    final lastHour =
        merged.isNotEmpty && merged.last.hours.isNotEmpty
            ? merged.last.hours.last + 1
            : 0;

    final statusInfo = mapBookingStatus(
      status: rawStatus,
      timeStatus: timeStatus,
    );

    final createdAtRaw = json['createdAt'] as String?;
    final createdAt =
        createdAtRaw != null ? DateTime.tryParse(createdAtRaw) : null;

    return BookingHistory(
      id: id,
      bookingId: code,
      startDate: startDate,
      endDate: endDate,
      startTime: merged.isNotEmpty ? _formatHourDot(firstHour) : '-',
      endTime: merged.isNotEmpty ? _formatHourDot(lastHour) : '-',
      building: (buildingMap?['name'] as String?)?.trim() ?? '-',
      room: (roomMap?['name'] as String?)?.trim() ?? '-',
      roomCode: (roomMap?['roomCode'] as String?)?.trim(),
      floor: roomMap?['floor']?.toString().trim() ?? '-',
      capacity: (roomMap?['capacityMax'] as num?)?.toInt() ?? 0,
      activityName: (json['activityName'] as String?)?.trim() ?? '-',
      activityDescription: (json['activityDescription'] as String?)?.trim(),
      organizer: (json['organizer'] as String?)?.trim(),
      participantCount: (json['participantCount'] as num?)?.toInt(),
      picName: (json['picName'] as String?)?.trim(),
      picPhone: (json['picPhone'] as String?)?.trim(),
      status: statusInfo.isUpcomingBucket
          ? BookingStatus.upcoming
          : BookingStatus.completed,
      rawStatus: rawStatus,
      timeStatus: timeStatus,
      createdAt: createdAt,
      slots: parsedSlots,
      mergedSchedules: merged,
    );
  }
}
