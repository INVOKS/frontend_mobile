import '../../inventory/models/inventory_item.dart';
import '../../room/models/room.dart';

enum SearchResultType { room, inventory }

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
    required this.imagePath,
    required this.categoryLabel,
    this.room,
    this.buildingName,
    this.floorName,
    this.inventoryItem,
  });

  final SearchResultType type;
  final String id;
  final String title;
  final String subtitle;
  final String imagePath;
  final String categoryLabel;
  final Room? room;
  final String? buildingName;
  final String? floorName;
  final InventoryItem? inventoryItem;
}
