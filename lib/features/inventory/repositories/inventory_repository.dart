import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/repositories/inventory_dummy.dart' as dummy;
import '../models/inventory_item.dart';

export '../../room/repositories/room_repository.dart' show generateIdempotencyKey;

abstract class InventoryRepository {
  Future<List<ItemCategory>> fetchCategories();

  Future<List<InventoryItem>> fetchItems({
    int? categoryId,
    String? q,
  });

  Future<InventoryItem> fetchItemById(int id);

  Future<ItemUnitAvailabilityDay> fetchUnitDayAvailability(
    int unitId,
    String date,
  );

  Future<ItemUnitMonthAvailability> fetchUnitMonthAvailability(
    int unitId,
    String month,
  );

  Future<ItemBorrowingResult> createBorrowing(
    ItemBorrowingRequest request, {
    String? idempotencyKey,
  });
}

class ApiInventoryRepository implements InventoryRepository {
  ApiInventoryRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  @override
  Future<List<ItemCategory>> fetchCategories() async {
    final data = await _apiClient.get('/item-categories');
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(ItemCategory.fromJson)
        .toList();
  }

  @override
  Future<List<InventoryItem>> fetchItems({
    int? categoryId,
    String? q,
  }) async {
    final query = <String, dynamic>{
      'categoryId': ?categoryId,
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
    };

    final data = await _apiClient.get('/items', queryParameters: query);
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(InventoryItem.fromJson)
        .toList();
  }

  @override
  Future<InventoryItem> fetchItemById(int id) async {
    final data = await _apiClient.get('/items/$id');
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Data detail barang tidak valid.');
    }
    return InventoryItem.fromJson(data);
  }

  @override
  Future<ItemUnitAvailabilityDay> fetchUnitDayAvailability(
    int unitId,
    String date,
  ) async {
    final data = await _apiClient.get(
      '/item-units/$unitId/availability',
      queryParameters: {'date': date},
    );
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Data ketersediaan harian unit tidak valid.');
    }
    return ItemUnitAvailabilityDay.fromJson(data);
  }

  @override
  Future<ItemUnitMonthAvailability> fetchUnitMonthAvailability(
    int unitId,
    String month,
  ) async {
    final data = await _apiClient.get(
      '/item-units/$unitId/availability',
      queryParameters: {'month': month},
    );
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Data ketersediaan bulanan unit tidak valid.');
    }
    return ItemUnitMonthAvailability.fromJson(data);
  }

  @override
  Future<ItemBorrowingResult> createBorrowing(
    ItemBorrowingRequest request, {
    String? idempotencyKey,
  }) async {
    final headers = <String, String>{
      if (idempotencyKey != null && idempotencyKey.trim().isNotEmpty)
        'Idempotency-Key': idempotencyKey.trim(),
    };

    final data = await _apiClient.post(
      '/item-borrowings',
      body: request.toJson(),
      headers: headers.isEmpty ? null : headers,
    );
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Response peminjaman barang tidak valid.');
    }
    return ItemBorrowingResult.fromJson(data);
  }
}

class DummyInventoryRepository implements InventoryRepository {
  @override
  Future<List<ItemCategory>> fetchCategories() async {
    return const [
      ItemCategory(id: 1, name: 'Furnitur', slug: 'furnitur'),
      ItemCategory(id: 2, name: 'Elektronik', slug: 'elektronik'),
    ];
  }

  @override
  Future<List<InventoryItem>> fetchItems({
    int? categoryId,
    String? q,
  }) async {
    final all = categoryId == 1
        ? dummy.furnitureItems
        : categoryId == 2
            ? dummy.electronicItems
            : [...dummy.furnitureItems, ...dummy.electronicItems];

    if (q == null || q.trim().isEmpty) return all;
    final lower = q.trim().toLowerCase();
    return all.where((i) => i.name.toLowerCase().contains(lower)).toList();
  }

  @override
  Future<InventoryItem> fetchItemById(int id) async {
    final all = [...dummy.furnitureItems, ...dummy.electronicItems];
    final found = all.where((i) => i.numericId == id || i.id == '$id');
    if (found.isNotEmpty) return found.first;
    throw const ApiException('Barang tidak ditemukan.', statusCode: 404);
  }

  @override
  Future<ItemUnitAvailabilityDay> fetchUnitDayAvailability(
    int unitId,
    String date,
  ) async {
    throw const ApiException('Dummy tidak mendukung availability API.');
  }

  @override
  Future<ItemUnitMonthAvailability> fetchUnitMonthAvailability(
    int unitId,
    String month,
  ) async {
    throw const ApiException('Dummy tidak mendukung availability API.');
  }

  @override
  Future<ItemBorrowingResult> createBorrowing(
    ItemBorrowingRequest request, {
    String? idempotencyKey,
  }) async {
    throw const ApiException('Dummy tidak mendukung submit peminjaman.');
  }
}
