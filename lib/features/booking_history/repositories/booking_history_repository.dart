import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/repositories/booking_history_dummy.dart';
import '../../../data/repositories/item_booking_history_dummy.dart';
import '../models/booking_history.dart';
import '../models/item_booking_history.dart';

abstract class BookingHistoryRepository {
  Future<List<BookingHistory>> fetchRoomBookings();

  Future<BookingHistory> fetchRoomBookingById(int id);

  Future<BookingHistory> cancelRoomBooking(int id);

  Future<List<ItemBookingHistory>> fetchItemBorrowings();

  Future<ItemBookingHistory> fetchItemBorrowingById(int id);

  Future<ItemBookingHistory> cancelItemBorrowing(int id);
}

class ApiBookingHistoryRepository implements BookingHistoryRepository {
  ApiBookingHistoryRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  @override
  Future<List<BookingHistory>> fetchRoomBookings() async {
    final data = await _apiClient.get('/room-bookings/me');
    if (data is! List) return const [];
    final list = data
        .whereType<Map<String, dynamic>>()
        .map(BookingHistory.fromJson)
        .toList();
    list.sort((a, b) {
      if (a.createdAt != null && b.createdAt != null) {
        return b.createdAt!.compareTo(a.createdAt!);
      }
      return b.id.compareTo(a.id);
    });
    return list;
  }

  @override
  Future<BookingHistory> fetchRoomBookingById(int id) async {
    final data = await _apiClient.get('/room-bookings/$id');
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Data detail peminjaman ruangan tidak valid.');
    }
    return BookingHistory.fromJson(data);
  }

  @override
  Future<BookingHistory> cancelRoomBooking(int id) async {
    final data = await _apiClient.patch('/room-bookings/$id/cancel');
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Response pembatalan ruangan tidak valid.');
    }
    return BookingHistory.fromJson(data);
  }

  @override
  Future<List<ItemBookingHistory>> fetchItemBorrowings() async {
    final data = await _apiClient.get('/item-borrowings/me');
    if (data is! List) return const [];
    final list = data
        .whereType<Map<String, dynamic>>()
        .map(ItemBookingHistory.fromJson)
        .toList();
    list.sort((a, b) {
      if (a.createdAt != null && b.createdAt != null) {
        return b.createdAt!.compareTo(a.createdAt!);
      }
      return b.id.compareTo(a.id);
    });
    return list;
  }

  @override
  Future<ItemBookingHistory> fetchItemBorrowingById(int id) async {
    final data = await _apiClient.get('/item-borrowings/$id');
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Data detail peminjaman barang tidak valid.');
    }
    return ItemBookingHistory.fromJson(data);
  }

  @override
  Future<ItemBookingHistory> cancelItemBorrowing(int id) async {
    final data = await _apiClient.patch('/item-borrowings/$id/cancel');
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Response pembatalan barang tidak valid.');
    }
    return ItemBookingHistory.fromJson(data);
  }
}

class DummyBookingHistoryRepository implements BookingHistoryRepository {
  final List<BookingHistory> _rooms = List<BookingHistory>.from(
    roomBookingHistoryDummy,
  );
  final List<ItemBookingHistory> _items = List<ItemBookingHistory>.from(
    itemBookingHistoryDummy,
  );

  @override
  Future<List<BookingHistory>> fetchRoomBookings() async {
    return List<BookingHistory>.unmodifiable(_rooms);
  }

  @override
  Future<BookingHistory> fetchRoomBookingById(int id) async {
    final found = _rooms.where((b) => b.id == id);
    if (found.isNotEmpty) return found.first;
    throw const ApiException('Riwayat ruangan tidak ditemukan.', statusCode: 404);
  }

  @override
  Future<BookingHistory> cancelRoomBooking(int id) async {
    final idx = _rooms.indexWhere((b) => b.id == id);
    if (idx < 0) {
      throw const ApiException('Peminjaman ruangan tidak ditemukan', statusCode: 404);
    }
    if (_rooms[idx].isCancelled) {
      throw const ApiException('Peminjaman ruangan sudah dibatalkan', statusCode: 400);
    }
    final updated = _rooms[idx].copyWith(
      status: BookingStatus.completed,
      rawStatus: 'cancelled',
      timeStatus: 'cancelled',
      slots: const [],
      mergedSchedules: const [],
    );
    _rooms[idx] = updated;
    return updated;
  }

  @override
  Future<List<ItemBookingHistory>> fetchItemBorrowings() async {
    return List<ItemBookingHistory>.unmodifiable(_items);
  }

  @override
  Future<ItemBookingHistory> fetchItemBorrowingById(int id) async {
    final found = _items.where((b) => b.id == id);
    if (found.isNotEmpty) return found.first;
    throw const ApiException('Riwayat barang tidak ditemukan.', statusCode: 404);
  }

  @override
  Future<ItemBookingHistory> cancelItemBorrowing(int id) async {
    final idx = _items.indexWhere((b) => b.id == id);
    if (idx < 0) {
      throw const ApiException('Peminjaman barang tidak ditemukan', statusCode: 404);
    }
    if (_items[idx].isCancelled) {
      throw const ApiException('Peminjaman barang sudah dibatalkan', statusCode: 400);
    }
    final updatedUnits = _items[idx]
        .items
        .map(
          (u) => u.copyWith(
            headerStatus: 'cancelled',
            isOverdue: false,
            slots: const [],
            mergedSchedules: const [],
          ),
        )
        .toList();
    final updated = _items[idx].copyWith(
      status: BookingStatus.completed,
      rawStatus: 'cancelled',
      timeStatus: 'cancelled',
      hasOverdueUnits: false,
      items: updatedUnits,
      mergedSchedules: const [],
    );
    _items[idx] = updated;
    return updated;
  }
}
