import '../../room/models/room.dart';

export '../../room/models/room.dart'
    show
        extractHourFromIsoSlot,
        extractDateFromIsoSlot,
        RoomSlotStatus,
        RoomSlotAvailability,
        RoomMonthDayStatus,
        RoomMonthDay;

class ItemCategory {
  const ItemCategory({
    required this.id,
    required this.name,
    this.slug = '',
  });

  final int id;
  final String name;
  final String slug;

  factory ItemCategory.fromJson(Map<String, dynamic> json) {
    return ItemCategory(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?)?.trim() ?? '',
      slug: (json['slug'] as String?)?.trim() ?? '',
    );
  }
}

class InventoryUnit {
  const InventoryUnit({
    this.id = 0,
    this.itemId = 0,
    String? inventoryCode,
    String? code,
    this.condition = 'good',
    this.isActive = true,
    this.notes,
    this.isBooked = false,
  }) : inventoryCode = inventoryCode ?? code ?? '';

  final int id;
  final int itemId;
  final String inventoryCode;
  final String condition;
  final bool isActive;
  final String? notes;
  final bool isBooked;

  String get code => inventoryCode;

  bool get isGood => condition == 'good';

  bool get isSelectable => isActive && isGood && !isBooked;

  factory InventoryUnit.fromJson(Map<String, dynamic> json) {
    return InventoryUnit(
      id: (json['id'] as num?)?.toInt() ?? 0,
      itemId: (json['itemId'] as num?)?.toInt() ?? 0,
      inventoryCode: (json['inventoryCode'] as String?)?.trim() ?? '',
      condition: (json['condition'] as String?)?.trim() ?? 'good',
      isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
      notes: (json['notes'] as String?)?.trim(),
    );
  }
}

class InventoryItem {
  const InventoryItem({
    required this.id,
    required this.name,
    this.imagePath = '',
    this.units = const [],
    this.numericId = 0,
    this.categoryId = 0,
    this.description,
    this.specifications,
    this.imageUrl,
    this.isActive = true,
    this.category,
    int? totalUnits,
    int? availableUnits,
  })  : _totalUnits = totalUnits,
        _availableUnits = availableUnits;

  final String id;
  final int numericId;
  final int categoryId;
  final String name;
  final String? description;
  final Map<String, dynamic>? specifications;
  final String imagePath;
  final String? imageUrl;
  final bool isActive;
  final ItemCategory? category;
  final List<InventoryUnit> units;
  final int? _totalUnits;
  final int? _availableUnits;

  int get totalUnits => _totalUnits ?? units.length;

  int get availableUnits =>
      _availableUnits ??
      units.where((unit) => !unit.isBooked && unit.isActive && unit.isGood).length;

  int get bookedUnits => units.where((unit) => unit.isBooked).length;

  String get effectiveImage {
    final remote = imageUrl?.trim();
    if (remote != null && remote.isNotEmpty) return remote;
    return imagePath;
  }

  bool get isNetworkImage {
    final img = effectiveImage;
    return img.startsWith('http://') || img.startsWith('https://');
  }

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    final numericId = (json['id'] as num?)?.toInt() ?? 0;
    final rawDesc = (json['description'] as String?)?.trim();
    final rawImageUrl = (json['imageUrl'] as String?)?.trim();

    Map<String, dynamic>? specs;
    if (json['specifications'] is Map) {
      specs = Map<String, dynamic>.from(json['specifications'] as Map);
    }

    ItemCategory? category;
    if (json['category'] is Map<String, dynamic>) {
      category =
          ItemCategory.fromJson(json['category'] as Map<String, dynamic>);
    }

    final parsedUnits = <InventoryUnit>[];
    final rawUnits = json['units'];
    if (rawUnits is List) {
      for (final u in rawUnits) {
        if (u is Map<String, dynamic>) {
          parsedUnits.add(InventoryUnit.fromJson(u));
        }
      }
    }

    return InventoryItem(
      id: numericId > 0 ? numericId.toString() : '',
      numericId: numericId,
      categoryId: (json['categoryId'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?)?.trim() ?? '',
      description: (rawDesc != null && rawDesc.isNotEmpty) ? rawDesc : null,
      specifications: specs,
      imageUrl: (rawImageUrl != null && rawImageUrl.isNotEmpty)
          ? rawImageUrl
          : null,
      isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
      category: category,
      totalUnits: (json['totalUnits'] as num?)?.toInt(),
      availableUnits: (json['availableUnits'] as num?)?.toInt(),
      units: parsedUnits,
    );
  }
}

class ItemUnitAvailabilityDay {
  const ItemUnitAvailabilityDay({
    required this.itemUnitId,
    required this.inventoryCode,
    required this.date,
    required this.bookable,
    required this.slots,
  });

  final int itemUnitId;
  final String inventoryCode;
  final String date;
  final bool bookable;
  final List<RoomSlotAvailability> slots;

  factory ItemUnitAvailabilityDay.fromJson(Map<String, dynamic> json) {
    final rawSlots = json['slots'];
    final slots = <RoomSlotAvailability>[];
    if (rawSlots is List) {
      for (final item in rawSlots) {
        if (item is Map<String, dynamic>) {
          slots.add(RoomSlotAvailability.fromJson(item));
        }
      }
    }

    return ItemUnitAvailabilityDay(
      itemUnitId: (json['itemUnitId'] as num?)?.toInt() ?? 0,
      inventoryCode: (json['inventoryCode'] as String?)?.trim() ?? '',
      date: (json['date'] as String?)?.trim() ?? '',
      bookable: json['bookable'] is bool ? json['bookable'] as bool : true,
      slots: slots,
    );
  }
}

class ItemUnitMonthAvailability {
  const ItemUnitMonthAvailability({
    required this.itemUnitId,
    required this.inventoryCode,
    required this.month,
    required this.bookable,
    required this.days,
  });

  final int itemUnitId;
  final String inventoryCode;
  final String month;
  final bool bookable;
  final List<RoomMonthDay> days;

  factory ItemUnitMonthAvailability.fromJson(Map<String, dynamic> json) {
    final rawDays = json['days'];
    final days = <RoomMonthDay>[];
    if (rawDays is List) {
      for (final item in rawDays) {
        if (item is Map<String, dynamic>) {
          days.add(RoomMonthDay.fromJson(item));
        }
      }
    }

    return ItemUnitMonthAvailability(
      itemUnitId: (json['itemUnitId'] as num?)?.toInt() ?? 0,
      inventoryCode: (json['inventoryCode'] as String?)?.trim() ?? '',
      month: (json['month'] as String?)?.trim() ?? '',
      bookable: json['bookable'] is bool ? json['bookable'] as bool : true,
      days: days,
    );
  }
}

class ItemBorrowingUnitRequest {
  const ItemBorrowingUnitRequest({
    required this.itemUnitId,
    required this.slots,
  });

  final int itemUnitId;

  /// Setiap elemen berbentuk "YYYY-MM-DDTHH:mm" (WIB, tanpa "Z").
  final List<String> slots;

  Map<String, dynamic> toJson() => {
        'itemUnitId': itemUnitId,
        'slots': slots.map((s) => {'startAt': s}).toList(),
      };
}

class ItemBorrowingRequest {
  const ItemBorrowingRequest({
    required this.activityName,
    required this.picName,
    required this.picPhone,
    required this.units,
  });

  final String activityName;
  final String picName;
  final String picPhone;
  final List<ItemBorrowingUnitRequest> units;

  Map<String, dynamic> toJson() => {
        'activityName': activityName.trim(),
        'picName': picName.trim(),
        'picPhone': picPhone.trim(),
        'units': units.map((u) => u.toJson()).toList(),
      };
}

class ItemBorrowingSlotResult {
  const ItemBorrowingSlotResult({
    required this.startAt,
    required this.endAt,
    this.timeStatus,
  });

  final String startAt;
  final String endAt;
  final String? timeStatus;

  factory ItemBorrowingSlotResult.fromJson(Map<String, dynamic> json) {
    return ItemBorrowingSlotResult(
      startAt: (json['startAt'] as String?)?.trim() ?? '',
      endAt: (json['endAt'] as String?)?.trim() ?? '',
      timeStatus: (json['timeStatus'] as String?)?.trim(),
    );
  }
}

class ItemBorrowingUnitResult {
  const ItemBorrowingUnitResult({
    required this.id,
    required this.itemUnitId,
    required this.inventoryCode,
    this.itemName,
    this.itemImageUrl,
    this.returnStatus,
    this.isOverdue = false,
    this.slots = const [],
  });

  final int id;
  final int itemUnitId;
  final String inventoryCode;
  final String? itemName;
  final String? itemImageUrl;
  final String? returnStatus;
  final bool isOverdue;
  final List<ItemBorrowingSlotResult> slots;

  factory ItemBorrowingUnitResult.fromJson(Map<String, dynamic> json) {
    final itemMap = json['item'] is Map<String, dynamic>
        ? json['item'] as Map<String, dynamic>
        : null;

    final rawSlots = json['slots'];
    final slots = <ItemBorrowingSlotResult>[];
    if (rawSlots is List) {
      for (final s in rawSlots) {
        if (s is Map<String, dynamic>) {
          slots.add(ItemBorrowingSlotResult.fromJson(s));
        }
      }
    }

    return ItemBorrowingUnitResult(
      id: (json['id'] as num?)?.toInt() ?? 0,
      itemUnitId: (json['itemUnitId'] as num?)?.toInt() ?? 0,
      inventoryCode: (json['inventoryCode'] as String?)?.trim() ?? '',
      itemName: (itemMap?['name'] as String?)?.trim(),
      itemImageUrl: (itemMap?['imageUrl'] as String?)?.trim(),
      returnStatus: (json['returnStatus'] as String?)?.trim(),
      isOverdue: json['isOverdue'] is bool ? json['isOverdue'] as bool : false,
      slots: slots,
    );
  }
}

class ItemBorrowingResult {
  const ItemBorrowingResult({
    required this.id,
    required this.borrowingCode,
    required this.activityName,
    required this.picName,
    required this.picPhone,
    required this.status,
    this.timeStatus,
    this.hasOverdueUnits = false,
    this.units = const [],
  });

  final int id;
  final String borrowingCode;
  final String activityName;
  final String picName;
  final String picPhone;
  final String status;
  final String? timeStatus;
  final bool hasOverdueUnits;
  final List<ItemBorrowingUnitResult> units;

  factory ItemBorrowingResult.fromJson(Map<String, dynamic> json) {
    final rawUnits = json['units'];
    final units = <ItemBorrowingUnitResult>[];
    if (rawUnits is List) {
      for (final u in rawUnits) {
        if (u is Map<String, dynamic>) {
          units.add(ItemBorrowingUnitResult.fromJson(u));
        }
      }
    }

    return ItemBorrowingResult(
      id: (json['id'] as num?)?.toInt() ?? 0,
      borrowingCode: (json['borrowingCode'] as String?)?.trim() ?? '',
      activityName: (json['activityName'] as String?)?.trim() ?? '',
      picName: (json['picName'] as String?)?.trim() ?? '',
      picPhone: (json['picPhone'] as String?)?.trim() ?? '',
      status: (json['status'] as String?)?.trim() ?? 'booked',
      timeStatus: (json['timeStatus'] as String?)?.trim(),
      hasOverdueUnits: json['hasOverdueUnits'] is bool
          ? json['hasOverdueUnits'] as bool
          : false,
      units: units,
    );
  }
}
