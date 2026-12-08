import 'dart:math';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/room.dart';

String generateIdempotencyKey() {
  final rand = Random.secure();
  final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return 'rb-$hex';
}

abstract class RoomRepository {
  Future<List<Building>> fetchBuildings();

  Future<List<Room>> fetchRooms({
    int? buildingId,
    String? floor,
    String? q,
  });

  Future<Room> fetchRoomById(int id);

  Future<RoomAvailabilityDay> fetchDayAvailability(int roomId, String date);

  Future<RoomMonthAvailability> fetchMonthAvailability(int roomId, String month);

  Future<RoomBookingResult> createBooking(
    RoomBookingRequest request, {
    String? idempotencyKey,
  });
}

class ApiRoomRepository implements RoomRepository {
  ApiRoomRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  @override
  Future<List<Building>> fetchBuildings() async {
    final data = await _apiClient.get('/buildings');
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(Building.fromJson)
        .toList();
  }

  @override
  Future<List<Room>> fetchRooms({
    int? buildingId,
    String? floor,
    String? q,
  }) async {
    final query = <String, dynamic>{
      if (buildingId != null) 'buildingId': buildingId,
      if (floor != null && floor.trim().isNotEmpty) 'floor': floor.trim(),
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
    };

    final data = await _apiClient.get('/rooms', queryParameters: query);
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(Room.fromJson)
        .toList();
  }

  @override
  Future<Room> fetchRoomById(int id) async {
    final data = await _apiClient.get('/rooms/$id');
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Data detail ruangan tidak valid.');
    }
    return Room.fromJson(data);
  }

  @override
  Future<RoomAvailabilityDay> fetchDayAvailability(
    int roomId,
    String date,
  ) async {
    final data = await _apiClient.get(
      '/rooms/$roomId/availability',
      queryParameters: {'date': date},
    );
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Data ketersediaan harian tidak valid.');
    }
    return RoomAvailabilityDay.fromJson(data);
  }

  @override
  Future<RoomMonthAvailability> fetchMonthAvailability(
    int roomId,
    String month,
  ) async {
    final data = await _apiClient.get(
      '/rooms/$roomId/availability',
      queryParameters: {'month': month},
    );
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Data ketersediaan bulanan tidak valid.');
    }
    return RoomMonthAvailability.fromJson(data);
  }

  @override
  Future<RoomBookingResult> createBooking(
    RoomBookingRequest request, {
    String? idempotencyKey,
  }) async {
    final data = await _apiClient.post(
      '/room-bookings',
      body: request.toJson(),
      headers: {
        if (idempotencyKey != null && idempotencyKey.trim().isNotEmpty)
          'Idempotency-Key': idempotencyKey.trim(),
      },
    );

    if (data is! Map<String, dynamic>) {
      throw const ApiException('Respons pemesanan ruangan tidak valid.');
    }
    return RoomBookingResult.fromJson(data);
  }
}
