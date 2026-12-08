import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/services/dummy_data.dart';
import '../models/home_favorites.dart';

abstract class HomeRepository {
  Future<HomeFavorites> fetchFavorites({int limit = 3});
}

class ApiHomeRepository implements HomeRepository {
  ApiHomeRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  @override
  Future<HomeFavorites> fetchFavorites({int limit = 3}) async {
    final data = await _apiClient.get(
      '/home/favorites',
      queryParameters: {'limit': limit},
    );
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Data favorit beranda tidak valid.');
    }
    return HomeFavorites.fromJson(data);
  }
}

class DummyHomeRepository implements HomeRepository {
  @override
  Future<HomeFavorites> fetchFavorites({int limit = 3}) async {
    final rooms = <FavoriteRoom>[];
    for (var i = 0; i < topFavoriteRooms.length && i < limit; i++) {
      rooms.add(
        FavoriteRoom(
          room: topFavoriteRooms[i],
          bookingCount: limit - i,
        ),
      );
    }

    final items = <FavoriteItem>[];
    for (var i = 0; i < topFavoriteItems.length && i < limit; i++) {
      items.add(
        FavoriteItem(
          item: topFavoriteItems[i],
          borrowCount: limit - i,
        ),
      );
    }

    return HomeFavorites(rooms: rooms, items: items);
  }
}
