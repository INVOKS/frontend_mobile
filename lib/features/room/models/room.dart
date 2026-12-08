/// Mengambil jam (0..23) dari string slot ISO seperti "2026-11-26T09:00:00+07:00"
/// menggunakan substring agar tidak bergantung pada zona waktu perangkat.
int extractHourFromIsoSlot(String iso) {
  final tIndex = iso.indexOf('T');
  if (tIndex >= 0 && iso.length >= tIndex + 3) {
    return int.tryParse(iso.substring(tIndex + 1, tIndex + 3)) ?? 0;
  }
  return 0;
}

/// Mengambil tanggal "YYYY-MM-DD" dari string slot ISO tanpa konversi zona waktu.
String extractDateFromIsoSlot(String iso) {
  final tIndex = iso.indexOf('T');
  if (tIndex >= 10) {
    return iso.substring(0, 10);
  }
  return iso.length >= 10 ? iso.substring(0, 10) : iso;
}

class Building {
  const Building({
    required this.id,
    required this.name,
    this.code,
    this.description,
    this.imageUrl,
    this.isActive = true,
  });

  final int id;
  final String name;
  final String? code;
  final String? description;
  final String? imageUrl;
  final bool isActive;

  factory Building.fromJson(Map<String, dynamic> json) {
    return Building(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?)?.trim() ?? '',
      code: (json['code'] as String?)?.trim(),
      description: (json['description'] as String?)?.trim(),
      imageUrl: (json['imageUrl'] as String?)?.trim(),
      isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
    );
  }
}

class RoomFacilityItem {
  const RoomFacilityItem({
    required this.id,
    required this.name,
    this.quantity = 1,
    this.icon,
  });

  final int id;
  final String name;
  final int quantity;
  final String? icon;

  String get displayLabel => quantity > 1 ? '$name ($quantity)' : name;

  factory RoomFacilityItem.fromJson(Map<String, dynamic> json) {
    final facility = json['facility'] is Map<String, dynamic>
        ? json['facility'] as Map<String, dynamic>
        : null;
    final id = (facility?['id'] as num?)?.toInt() ??
        (json['facilityId'] as num?)?.toInt() ??
        (json['id'] as num?)?.toInt() ??
        0;
    final name = (facility?['name'] as String?)?.trim() ??
        (json['name'] as String?)?.trim() ??
        '';
    final quantity = (json['quantity'] as num?)?.toInt() ?? 1;
    final icon = facility?['icon'] as String?;

    return RoomFacilityItem(
      id: id,
      name: name,
      quantity: quantity,
      icon: icon,
    );
  }
}

class Room {
  const Room({
    required this.id,
    required this.name,
    required this.capacityMin,
    required this.capacityMax,
    this.imagePath = '',
    this.backendId,
    this.buildingId,
    this.roomCode,
    this.floor = '',
    this.description,
    this.imageUrl,
    this.status = 'available',
    this.isActive = true,
    this.building,
    this.facilities = const [],
  });

  final String id;
  final String name;
  final int capacityMin;
  final int capacityMax;
  final String imagePath;

  final int? backendId;
  final int? buildingId;
  final String? roomCode;
  final String floor;
  final String? description;
  final String? imageUrl;
  final String status;
  final bool isActive;
  final Building? building;
  final List<RoomFacilityItem> facilities;

  int get numericId => backendId ?? (int.tryParse(id) ?? 0);

  String get effectiveImage =>
      (imageUrl != null && imageUrl!.trim().isNotEmpty)
          ? imageUrl!.trim()
          : imagePath;

  String get capacityLabel => 'Kapasitas $capacityMin - $capacityMax orang';

  String get floorDisplayLabel {
    final f = floor.trim();
    if (f.isEmpty) return '-';
    if (f.toLowerCase() == 'basement' || f.toLowerCase().startsWith('lantai')) {
      return f;
    }
    return 'Lantai $f';
  }

  factory Room.fromJson(Map<String, dynamic> json) {
    final numericId = (json['id'] as num?)?.toInt() ?? 0;
    final rawBuilding = json['building'];
    final building = rawBuilding is Map<String, dynamic>
        ? Building.fromJson(rawBuilding)
        : null;

    final rawFacilities = json['roomFacilities'];
    final facilities = <RoomFacilityItem>[];
    if (rawFacilities is List) {
      for (final item in rawFacilities) {
        if (item is Map<String, dynamic>) {
          final parsed = RoomFacilityItem.fromJson(item);
          if (parsed.name.isNotEmpty) {
            facilities.add(parsed);
          }
        }
      }
    }

    final rawImg = (json['imageUrl'] as String?)?.trim();
    final imageUrl = (rawImg != null && rawImg.isNotEmpty) ? rawImg : null;

    return Room(
      id: numericId.toString(),
      backendId: numericId,
      buildingId: (json['buildingId'] as num?)?.toInt() ?? building?.id,
      roomCode: (json['roomCode'] as String?)?.trim(),
      name: (json['name'] as String?)?.trim() ?? '',
      floor: json['floor']?.toString().trim() ?? '',
      capacityMin: (json['capacityMin'] as num?)?.toInt() ?? 1,
      capacityMax: (json['capacityMax'] as num?)?.toInt() ?? 1,
      description: (json['description'] as String?)?.trim(),
      imageUrl: imageUrl,
      imagePath: imageUrl ?? '',
      status: (json['status'] as String?)?.trim() ?? 'available',
      isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
      building: building,
      facilities: facilities,
    );
  }
}

enum RoomSlotStatus { available, booked, past }

class RoomSlotAvailability {
  const RoomSlotAvailability({
    required this.startAt,
    required this.endAt,
    required this.status,
    required this.hour,
  });

  final String startAt;
  final String endAt;
  final RoomSlotStatus status;
  final int hour;

  bool get isAvailable => status == RoomSlotStatus.available;

  factory RoomSlotAvailability.fromJson(Map<String, dynamic> json) {
    final startAt = (json['startAt'] as String?)?.trim() ?? '';
    final endAt = (json['endAt'] as String?)?.trim() ?? '';
    final rawStatus = (json['status'] as String?)?.trim().toLowerCase();

    final status = switch (rawStatus) {
      'booked' => RoomSlotStatus.booked,
      'past' => RoomSlotStatus.past,
      _ => RoomSlotStatus.available,
    };

    return RoomSlotAvailability(
      startAt: startAt,
      endAt: endAt,
      status: status,
      hour: extractHourFromIsoSlot(startAt),
    );
  }
}

class RoomAvailabilityDay {
  const RoomAvailabilityDay({
    required this.roomId,
    required this.date,
    required this.bookable,
    required this.slots,
  });

  final int roomId;
  final String date;
  final bool bookable;
  final List<RoomSlotAvailability> slots;

  factory RoomAvailabilityDay.fromJson(Map<String, dynamic> json) {
    final rawSlots = json['slots'];
    final slots = <RoomSlotAvailability>[];
    if (rawSlots is List) {
      for (final item in rawSlots) {
        if (item is Map<String, dynamic>) {
          slots.add(RoomSlotAvailability.fromJson(item));
        }
      }
    }

    return RoomAvailabilityDay(
      roomId: (json['roomId'] as num?)?.toInt() ?? 0,
      date: (json['date'] as String?)?.trim() ?? '',
      bookable: json['bookable'] is bool ? json['bookable'] as bool : true,
      slots: slots,
    );
  }
}

enum RoomMonthDayStatus { open, limited, full, past }

class RoomMonthDay {
  const RoomMonthDay({
    required this.date,
    required this.totalSlots,
    required this.bookedCount,
    required this.availableCount,
    required this.status,
  });

  final String date;
  final int totalSlots;
  final int bookedCount;
  final int availableCount;
  final RoomMonthDayStatus status;

  factory RoomMonthDay.fromJson(Map<String, dynamic> json) {
    final rawStatus = (json['status'] as String?)?.trim().toLowerCase();
    final status = switch (rawStatus) {
      'past' => RoomMonthDayStatus.past,
      'full' => RoomMonthDayStatus.full,
      'limited' => RoomMonthDayStatus.limited,
      _ => RoomMonthDayStatus.open,
    };

    return RoomMonthDay(
      date: (json['date'] as String?)?.trim() ?? '',
      totalSlots: (json['totalSlots'] as num?)?.toInt() ?? 12,
      bookedCount: (json['bookedCount'] as num?)?.toInt() ?? 0,
      availableCount: (json['availableCount'] as num?)?.toInt() ?? 0,
      status: status,
    );
  }
}

class RoomMonthAvailability {
  const RoomMonthAvailability({
    required this.roomId,
    required this.month,
    required this.bookable,
    required this.days,
  });

  final int roomId;
  final String month;
  final bool bookable;
  final List<RoomMonthDay> days;

  factory RoomMonthAvailability.fromJson(Map<String, dynamic> json) {
    final rawDays = json['days'];
    final days = <RoomMonthDay>[];
    if (rawDays is List) {
      for (final item in rawDays) {
        if (item is Map<String, dynamic>) {
          days.add(RoomMonthDay.fromJson(item));
        }
      }
    }

    return RoomMonthAvailability(
      roomId: (json['roomId'] as num?)?.toInt() ?? 0,
      month: (json['month'] as String?)?.trim() ?? '',
      bookable: json['bookable'] is bool ? json['bookable'] as bool : true,
      days: days,
    );
  }
}

class RoomBookingRequest {
  const RoomBookingRequest({
    required this.roomId,
    required this.activityName,
    this.activityDescription,
    required this.organizer,
    required this.participantCount,
    required this.picName,
    required this.picPhone,
    required this.slots,
  });

  final int roomId;
  final String activityName;
  final String? activityDescription;
  final String organizer;
  final int participantCount;
  final String picName;
  final String picPhone;

  /// Setiap elemen berbentuk "YYYY-MM-DDTHH:mm" (WIB, tanpa "Z").
  final List<String> slots;

  Map<String, dynamic> toJson() => {
        'roomId': roomId,
        'activityName': activityName.trim(),
        'activityDescription':
            (activityDescription?.trim().isEmpty ?? true)
                ? null
                : activityDescription!.trim(),
        'organizer': organizer.trim(),
        'participantCount': participantCount,
        'picName': picName.trim(),
        'picPhone': picPhone.trim(),
        'slots': slots.map((s) => {'startAt': s}).toList(),
      };
}

class RoomBookingSlotResult {
  const RoomBookingSlotResult({
    required this.startAt,
    required this.endAt,
    this.timeStatus,
  });

  final String startAt;
  final String endAt;
  final String? timeStatus;

  factory RoomBookingSlotResult.fromJson(Map<String, dynamic> json) {
    return RoomBookingSlotResult(
      startAt: (json['startAt'] as String?)?.trim() ?? '',
      endAt: (json['endAt'] as String?)?.trim() ?? '',
      timeStatus: (json['timeStatus'] as String?)?.trim(),
    );
  }
}

class RoomBookingResult {
  const RoomBookingResult({
    required this.id,
    required this.bookingCode,
    required this.roomId,
    required this.activityName,
    this.activityDescription,
    required this.organizer,
    required this.participantCount,
    required this.picName,
    required this.picPhone,
    required this.status,
    this.timeStatus,
    this.room,
    this.slots = const [],
  });

  final int id;
  final String bookingCode;
  final int roomId;
  final String activityName;
  final String? activityDescription;
  final String organizer;
  final int participantCount;
  final String picName;
  final String picPhone;
  final String status;
  final String? timeStatus;
  final Room? room;
  final List<RoomBookingSlotResult> slots;

  factory RoomBookingResult.fromJson(Map<String, dynamic> json) {
    final rawSlots = json['slots'];
    final slots = <RoomBookingSlotResult>[];
    if (rawSlots is List) {
      for (final s in rawSlots) {
        if (s is Map<String, dynamic>) {
          slots.add(RoomBookingSlotResult.fromJson(s));
        }
      }
    }

    final rawRoom = json['room'];
    return RoomBookingResult(
      id: (json['id'] as num?)?.toInt() ?? 0,
      bookingCode: (json['bookingCode'] as String?)?.trim() ?? '',
      roomId: (json['roomId'] as num?)?.toInt() ?? 0,
      activityName: (json['activityName'] as String?)?.trim() ?? '',
      activityDescription: (json['activityDescription'] as String?)?.trim(),
      organizer: (json['organizer'] as String?)?.trim() ?? '',
      participantCount: (json['participantCount'] as num?)?.toInt() ?? 0,
      picName: (json['picName'] as String?)?.trim() ?? '',
      picPhone: (json['picPhone'] as String?)?.trim() ?? '',
      status: (json['status'] as String?)?.trim() ?? 'booked',
      timeStatus: (json['timeStatus'] as String?)?.trim(),
      room: rawRoom is Map<String, dynamic> ? Room.fromJson(rawRoom) : null,
      slots: slots,
    );
  }
}
