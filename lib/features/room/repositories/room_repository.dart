import 'dart:math';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/services/dummy_data.dart' as dummy;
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

class DummyRoomRepository implements RoomRepository {
  @override
  Future<List<Building>> fetchBuildings() async {
    return List<Building>.generate(
      dummy.buildingNames.length,
      (i) => Building(id: i + 1, name: dummy.buildingNames[i]),
    );
  }

  @override
  Future<List<Room>> fetchRooms({
    int? buildingId,
    String? floor,
    String? q,
  }) async {
    final buildings = await fetchBuildings();
    final targetBuilding = buildingId != null
        ? buildings.where((b) => b.id == buildingId).firstOrNull
        : null;

    final results = <Room>[];
    final targetNames = targetBuilding != null
        ? [targetBuilding.name]
        : dummy.buildingNames;

    for (final bName in targetNames) {
      final bObj = buildings.firstWhere((b) => b.name == bName);
      final floors = dummy.roomsByFloor(bName);
      for (final entry in floors.entries) {
        if (floor != null && entry.key != floor) continue;
        for (final r in entry.value) {
          if (q != null &&
              q.trim().isNotEmpty &&
              !r.name.toLowerCase().contains(q.trim().toLowerCase())) {
            continue;
          }
          results.add(
            Room(
              id: r.id,
              name: r.name,
              capacityMin: r.capacityMin,
              capacityMax: r.capacityMax,
              imagePath: r.imagePath,
              buildingId: bObj.id,
              building: bObj,
              floor: entry.key,
            ),
          );
        }
      }
    }
    return results;
  }

  @override
  Future<Room> fetchRoomById(int id) async {
    final all = await fetchRooms();
    return all.firstWhere(
      (r) => r.numericId == id,
      orElse: () => all.first,
    );
  }

  @override
  Future<RoomAvailabilityDay> fetchDayAvailability(
    int roomId,
    String date,
  ) async {
    final slots = List<RoomSlotAvailability>.generate(12, (i) {
      final h = 7 + i;
      final start = '${date}T${h.toString().padLeft(2, '0')}:00:00+07:00';
      final end = '${date}T${(h + 1).toString().padLeft(2, '0')}:00:00+07:00';
      return RoomSlotAvailability(
        startAt: start,
        endAt: end,
        status: RoomSlotStatus.available,
        hour: h,
      );
    });
    return RoomAvailabilityDay(
      roomId: roomId,
      date: date,
      bookable: true,
      slots: slots,
    );
  }

  @override
  Future<RoomMonthAvailability> fetchMonthAvailability(
    int roomId,
    String month,
  ) async {
    return RoomMonthAvailability(
      roomId: roomId,
      month: month,
      bookable: true,
      days: const [],
    );
  }

  @override
  Future<RoomBookingResult> createBooking(
    RoomBookingRequest request, {
    String? idempotencyKey,
  }) async {
    return RoomBookingResult(
      id: 1,
      bookingCode: 'RB-DUMMY-0001',
      roomId: request.roomId,
      activityName: request.activityName,
      activityDescription: request.activityDescription,
      organizer: request.organizer,
      participantCount: request.participantCount,
      picName: request.picName,
      picPhone: request.picPhone,
      status: 'booked',
      slots: request.slots
          .map(
            (s) => RoomBookingSlotResult(
              startAt: '$s:00+07:00',
              endAt: '$s:00+07:00',
            ),
          )
          .toList(),
    );
  }
}
