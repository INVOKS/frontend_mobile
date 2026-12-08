import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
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
