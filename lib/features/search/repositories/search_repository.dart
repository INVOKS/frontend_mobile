import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/repositories/inventory_dummy.dart';
import '../../../data/services/dummy_data.dart';
import '../../inventory/models/inventory_item.dart';
import '../models/search_result.dart';

class SearchOutcome {
  const SearchOutcome({
    required this.rooms,
    required this.items,
    this.roomsError,
    this.itemsError,
  });

  final List<SearchResult> rooms;
  final List<SearchResult> items;
  final String? roomsError;
  final String? itemsError;

  bool get hasPartialError =>
      (roomsError != null && itemsError == null) ||
      (roomsError == null && itemsError != null);

  bool get isEmpty => rooms.isEmpty && items.isEmpty;

  List<SearchResult> get all => [...rooms, ...items];
}

abstract class SearchRepository {
  Future<SearchOutcome> search({
    required String query,
    SearchFilter filter = SearchFilter.all,
  });
}

class ApiSearchRepository implements SearchRepository {
  ApiSearchRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  @override
  Future<SearchOutcome> search({
    required String query,
    SearchFilter filter = SearchFilter.all,
  }) async {
    final normalized = query.trim();
    if (normalized.isEmpty) {
      return const SearchOutcome(rooms: [], items: []);
    }

    if (filter == SearchFilter.room) {
      final rooms = await _fetchRooms(normalized);
      return SearchOutcome(rooms: rooms, items: const []);
    }

    if (filter == SearchFilter.inventory) {
      final items = await _fetchItems(normalized);
      return SearchOutcome(rooms: const [], items: items);
    }

    // SearchFilter.all: panggil /rooms?q= dan /items?q= secara paralel
    List<SearchResult> rooms = const [];
    List<SearchResult> items = const [];
    Object? roomsException;
    Object? itemsException;

    await Future.wait([
      () async {
        try {
          rooms = await _fetchRooms(normalized);
        } catch (e) {
          roomsException = e;
        }
      }(),
      () async {
        try {
          items = await _fetchItems(normalized);
        } catch (e) {
          itemsException = e;
        }
      }(),
    ]);

    if (roomsException != null && itemsException != null) {
      if (roomsException is ApiException &&
          (roomsException as ApiException).isUnauthorized) {
        throw roomsException!;
      }
      if (itemsException is ApiException &&
          (itemsException as ApiException).isUnauthorized) {
        throw itemsException!;
      }
      throw roomsException!;
    }

    return SearchOutcome(
      rooms: rooms,
      items: items,
      roomsError: roomsException != null ? _extractMessage(roomsException!) : null,
      itemsError: itemsException != null ? _extractMessage(itemsException!) : null,
    );
  }

  Future<List<SearchResult>> _fetchRooms(String query) async {
    final data = await _apiClient.get(
      '/rooms',
      queryParameters: {'q': query},
    );
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(SearchResult.fromRoomJson)
        .toList();
  }

  Future<List<SearchResult>> _fetchItems(String query) async {
    final data = await _apiClient.get(
      '/items',
      queryParameters: {'q': query},
    );
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(SearchResult.fromItemJson)
        .toList();
  }

  String _extractMessage(Object err) {
    if (err is ApiException) return err.message;
    return 'Gagal memuat sebagian hasil.';
  }
}

class DummySearchRepository implements SearchRepository {
  @override
  Future<SearchOutcome> search({
    required String query,
    SearchFilter filter = SearchFilter.all,
  }) async {
    final normalizedQuery = query.trim().toLowerCase();
    final rooms = <SearchResult>[];
    final items = <SearchResult>[];

    if (filter == SearchFilter.all || filter == SearchFilter.room) {
      for (final building in buildingNames) {
        final floors = roomsByFloor(building);
        for (final floorEntry in floors.entries) {
          final floorName = floorEntry.key;
          for (final room in floorEntry.value) {
            final fullName = '$building ${room.name}'.toLowerCase();
            final searchable =
                '$fullName $floorName ${room.capacityLabel}'.toLowerCase();

            if (normalizedQuery.isEmpty ||
                searchable.contains(normalizedQuery)) {
              rooms.add(
                SearchResult(
                  type: SearchResultType.room,
                  id: int.tryParse(room.id) ?? room.id.hashCode,
                  title: '$building • ${room.name}',
                  subtitle: '$floorName • ${room.capacityLabel}',
                  imagePath: room.imagePath,
                  categoryLabel: 'Ruangan',
                  room: room,
                  buildingName: building,
                  floorName: floorName,
                ),
              );
            }
          }
        }
      }
    }

    if (filter == SearchFilter.all || filter == SearchFilter.inventory) {
      void collectItems(List<InventoryItem> source, String category) {
        for (final item in source) {
          final unitCodes = item.units.map((u) => u.code).join(' ');
          final searchable = '${item.name} $category $unitCodes'.toLowerCase();

          if (normalizedQuery.isEmpty ||
              searchable.contains(normalizedQuery)) {
            items.add(
              SearchResult(
                type: SearchResultType.item,
                id: int.tryParse(item.id) ?? item.id.hashCode,
                title: item.name,
                subtitle:
                    '$category • ${item.availableUnits}/${item.totalUnits} unit tersedia',
                imagePath: item.imagePath,
                categoryLabel: category,
                availableUnits: item.availableUnits,
                totalUnits: item.totalUnits,
                inventoryItem: item,
              ),
            );
          }
        }
      }

      collectItems(electronicItems, 'Elektronik');
      collectItems(furnitureItems, 'Furnitur');
    }

    return SearchOutcome(rooms: rooms, items: items);
  }
}
