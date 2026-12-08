import '../../inventory/models/inventory_item.dart';
import '../../room/models/room.dart';

class FavoriteRoom {
  const FavoriteRoom({
    required this.room,
    this.bookingCount = 0,
  });

  final Room room;
  final int bookingCount;

  factory FavoriteRoom.fromJson(Map<String, dynamic> json) {
    return FavoriteRoom(
      room: Room.fromJson(json),
      bookingCount: (json['bookingCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class FavoriteItem {
  const FavoriteItem({
    required this.item,
    this.borrowCount = 0,
  });

  final InventoryItem item;
  final int borrowCount;

  factory FavoriteItem.fromJson(Map<String, dynamic> json) {
    return FavoriteItem(
      item: InventoryItem.fromJson(json),
      borrowCount: (json['borrowCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class HomeFavorites {
  const HomeFavorites({
    this.rooms = const [],
    this.items = const [],
  });

  final List<FavoriteRoom> rooms;
  final List<FavoriteItem> items;

  bool get hasRankedRooms => rooms.any((r) => r.bookingCount > 0);

  bool get hasRankedItems => items.any((i) => i.borrowCount > 0);

  factory HomeFavorites.fromJson(Map<String, dynamic> json) {
    final rawRooms = json['rooms'];
    final rooms = <FavoriteRoom>[];
    if (rawRooms is List) {
      for (final r in rawRooms) {
        if (r is Map<String, dynamic>) {
          rooms.add(FavoriteRoom.fromJson(r));
        }
      }
    }

    final rawItems = json['items'];
    final items = <FavoriteItem>[];
    if (rawItems is List) {
      for (final i in rawItems) {
        if (i is Map<String, dynamic>) {
          items.add(FavoriteItem.fromJson(i));
        }
      }
    }

    return HomeFavorites(rooms: rooms, items: items);
  }
}
