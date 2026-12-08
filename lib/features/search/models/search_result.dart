import '../../inventory/models/inventory_item.dart';
import '../../room/models/room.dart';

enum SearchResultType { room, item }

enum SearchFilter {
  all('Semua'),
  room('Ruangan'),
  inventory('Barang');

  const SearchFilter(this.label);

  final String label;
}

class SearchResult {
  const SearchResult({
    required this.type,
    required this.id,
    required this.title,
    required this.subtitle,
    this.imageUrl,
    this.imagePath,
    required this.categoryLabel,
    this.status,
    this.capacityMin,
    this.capacityMax,
    this.roomCode,
    this.buildingName,
    this.floorName,
    this.availableUnits,
    this.totalUnits,
    this.room,
    this.inventoryItem,
  });

  final SearchResultType type;
  final int id;
  final String title;
  final String subtitle;
  final String? imageUrl;
  final String? imagePath;
  final String categoryLabel;

  // Info tambahan ruangan
  final String? status;
  final int? capacityMin;
  final int? capacityMax;
  final String? roomCode;
  final String? buildingName;
  final String? floorName;

  // Info tambahan barang
  final int? availableUnits;
  final int? totalUnits;

  // Referensi opsional untuk navigasi detail (legacy/dummy)
  final Room? room;
  final InventoryItem? inventoryItem;

  factory SearchResult.fromRoomJson(Map<String, dynamic> json) {
    final id = (json['id'] as num?)?.toInt() ?? 0;
    final rawName = (json['name'] as String?)?.trim();
    final roomCode = (json['roomCode'] as String?)?.trim();
    final title = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : (roomCode != null && roomCode.isNotEmpty ? roomCode : 'Ruangan');

    final buildingMap = json['building'] is Map<String, dynamic>
        ? json['building'] as Map<String, dynamic>
        : null;
    final buildingName = (buildingMap?['name'] as String?)?.trim();
    final floor = json['floor']?.toString().trim();

    String subtitle;
    if (buildingName != null &&
        buildingName.isNotEmpty &&
        floor != null &&
        floor.isNotEmpty) {
      subtitle = '$buildingName • Lantai $floor';
    } else if (buildingName != null && buildingName.isNotEmpty) {
      subtitle = buildingName;
    } else if (floor != null && floor.isNotEmpty) {
      subtitle = 'Lantai $floor';
    } else if (roomCode != null && roomCode.isNotEmpty) {
      subtitle = roomCode;
    } else {
      subtitle = 'Ruangan';
    }

    final rawImageUrl = (json['imageUrl'] as String?)?.trim();

    return SearchResult(
      type: SearchResultType.room,
      id: id,
      title: title,
      subtitle: subtitle,
      imageUrl: (rawImageUrl != null && rawImageUrl.isNotEmpty)
          ? rawImageUrl
          : null,
      categoryLabel: 'Ruangan',
      status: json['status'] as String?,
      capacityMin: (json['capacityMin'] as num?)?.toInt(),
      capacityMax: (json['capacityMax'] as num?)?.toInt(),
      roomCode: roomCode,
      buildingName: buildingName,
      floorName: floor,
    );
  }

  factory SearchResult.fromItemJson(Map<String, dynamic> json) {
    final id = (json['id'] as num?)?.toInt() ?? 0;
    final rawName = (json['name'] as String?)?.trim();
    final title = (rawName != null && rawName.isNotEmpty) ? rawName : 'Barang';

    final categoryMap = json['category'] is Map<String, dynamic>
        ? json['category'] as Map<String, dynamic>
        : null;
    final categoryName = (categoryMap?['name'] as String?)?.trim();
    final subtitle = (categoryName != null && categoryName.isNotEmpty)
        ? categoryName
        : 'Barang';

    final rawImageUrl = (json['imageUrl'] as String?)?.trim();

    return SearchResult(
      type: SearchResultType.item,
      id: id,
      title: title,
      subtitle: subtitle,
      imageUrl: (rawImageUrl != null && rawImageUrl.isNotEmpty)
          ? rawImageUrl
          : null,
      categoryLabel: subtitle,
      availableUnits: (json['availableUnits'] as num?)?.toInt(),
      totalUnits: (json['totalUnits'] as num?)?.toInt(),
    );
  }
}
