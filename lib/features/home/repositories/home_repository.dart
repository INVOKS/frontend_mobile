import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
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
