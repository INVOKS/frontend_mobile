import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fe_mobile/core/network/api_client.dart';
import 'package:fe_mobile/features/room/models/room.dart';
import 'package:fe_mobile/features/room/repositories/room_repository.dart';
import 'package:fe_mobile/features/room/viewmodels/room_controller.dart';
import 'package:fe_mobile/features/room/views/widgets/floor_dropdown.dart';

Map<String, dynamic> _sampleRoomJson({
  int id = 12,
  Map<String, dynamic>? building = const {
    'id': 3,
    'name': 'Dieng',
    'code': 'DNG',
    'isActive': true,
  },
  String? imageUrl = 'https://res.cloudinary.com/demo/room.jpg',
  String? description = 'Ruang kuliah lantai 1',
  String floor = '1',
}) =>
    {
      'id': id,
      'buildingId': 3,
      'roomCode': 'DIENG-01',
      'name': 'dieng 01',
      'floor': floor,
      'capacityMin': 18,
      'capacityMax': 30,
      'description': description,
      'imageUrl': imageUrl,
      'status': 'available',
      'isActive': true,
      'building': building,
      'roomFacilities': [
        {
          'id': 4,
          'quantity': 2,
          'facility': {'id': 2, 'name': 'kursi', 'icon': null},
        },
        {
          'id': 5,
          'quantity': 1,
          'facility': {'id': 3, 'name': 'proyektor', 'icon': null},
        },
      ],
    };

Map<String, dynamic> _sampleBookingResponseJson({
  int id = 44,
  String bookingCode = 'RB-20261126-0001',
}) =>
    {
      'id': id,
      'bookingCode': bookingCode,
      'userId': 10,
      'roomId': 12,
      'activityName': 'Rapat Koordinasi',
      'activityDescription': null,
      'organizer': 'BEM FILKOM',
      'participantCount': 15,
      'picName': 'Budi',
      'picPhone': '08123456789',
      'status': 'pending',
      'timeStatus': 'upcoming',
      'room': _sampleRoomJson(),
      'slots': [
        {
          'id': 101,
          'startAt': '2026-11-26T09:00:00+07:00',
          'endAt': '2026-11-26T10:00:00+07:00',
          'timeStatus': 'upcoming',
        },
        {
          'id': 102,
          'startAt': '2026-11-26T10:00:00+07:00',
          'endAt': '2026-11-26T11:00:00+07:00',
          'timeStatus': 'upcoming',
        },
      ],
    };

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'invoks_token': 'valid-jwt-token',
    });
    ApiClient.globalOnUnauthorized = null;
  });

  group('Room Models & Timezone Helpers', () {
    test('extractHourFromIsoSlot uses substring and ignores offset/Z', () {
      expect(extractHourFromIsoSlot('2026-11-26T07:00:00+07:00'), 7);
      expect(extractHourFromIsoSlot('2026-11-26T09:00:00+07:00'), 9);
      expect(extractHourFromIsoSlot('2026-11-26T18:00:00+07:00'), 18);
      expect(extractHourFromIsoSlot('2026-11-26T14:00:00Z'), 14);
      expect(extractDateFromIsoSlot('2026-11-26T09:00:00+07:00'), '2026-11-26');
    });

    test('Room.fromJson parses full payload and nullable fields safely', () {
      final full = Room.fromJson(_sampleRoomJson());
      expect(full.numericId, 12);
      expect(full.buildingId, 3);
      expect(full.roomCode, 'DIENG-01');
      expect(full.name, 'dieng 01');
      expect(full.floor, '1');
      expect(full.capacityMin, 18);
      expect(full.capacityMax, 30);
      expect(full.building?.name, 'Dieng');
      expect(full.facilities.length, 2);
      expect(full.facilities.first.name, 'kursi');
      expect(full.facilities.first.quantity, 2);
      expect(full.effectiveImage, 'https://res.cloudinary.com/demo/room.jpg');

      final nullable = Room.fromJson(
        _sampleRoomJson(building: null, imageUrl: null, description: null),
      );
      expect(nullable.building, isNull);
      expect(nullable.imageUrl, isNull);
      expect(nullable.description, isNull);
    });

    test('RoomAvailabilityDay.fromJson parses backend day availability shape',
        () {
      final day = RoomAvailabilityDay.fromJson({
        'roomId': 12,
        'date': '2026-11-26',
        'bookable': true,
        'slots': [
          {
            'startAt': '2026-11-26T07:00:00+07:00',
            'endAt': '2026-11-26T08:00:00+07:00',
            'status': 'past',
          },
          {
            'startAt': '2026-11-26T09:00:00+07:00',
            'endAt': '2026-11-26T10:00:00+07:00',
            'status': 'booked',
          },
          {
            'startAt': '2026-11-26T10:00:00+07:00',
            'endAt': '2026-11-26T11:00:00+07:00',
            'status': 'available',
          },
        ],
      });

      expect(day.roomId, 12);
      expect(day.date, '2026-11-26');
      expect(day.bookable, isTrue);
      expect(day.slots.length, 3);
      expect(day.slots[0].status, RoomSlotStatus.past);
      expect(day.slots[0].hour, 7);
      expect(day.slots[1].status, RoomSlotStatus.booked);
      expect(day.slots[1].hour, 9);
      expect(day.slots[2].status, RoomSlotStatus.available);
      expect(day.slots[2].isAvailable, isTrue);
      expect(day.slots[2].hour, 10);
    });

    test(
        'RoomMonthAvailability.fromJson parses backend month availability shape',
        () {
      final month = RoomMonthAvailability.fromJson({
        'roomId': 12,
        'month': '2026-11',
        'bookable': false,
        'days': [
          {
            'date': '2026-11-25',
            'totalSlots': 12,
            'bookedCount': 0,
            'availableCount': 0,
            'status': 'past',
          },
          {
            'date': '2026-11-26',
            'totalSlots': 12,
            'bookedCount': 12,
            'availableCount': 0,
            'status': 'full',
          },
          {
            'date': '2026-11-27',
            'totalSlots': 12,
            'bookedCount': 4,
            'availableCount': 8,
            'status': 'limited',
          },
          {
            'date': '2026-11-28',
            'totalSlots': 12,
            'bookedCount': 0,
            'availableCount': 12,
            'status': 'open',
          },
        ],
      });

      expect(month.roomId, 12);
      expect(month.month, '2026-11');
      expect(month.bookable, isFalse);
      expect(month.days.length, 4);
      expect(month.days[0].status, RoomMonthDayStatus.past);
      expect(month.days[1].status, RoomMonthDayStatus.full);
      expect(month.days[2].status, RoomMonthDayStatus.limited);
      expect(month.days[3].status, RoomMonthDayStatus.open);
    });

    test('RoomBookingRequest.toJson sends per-hour startAt without Z', () {
      const req = RoomBookingRequest(
        roomId: 12,
        activityName: 'Seminar AI',
        activityDescription: '   ',
        organizer: 'HMIF',
        participantCount: 25,
        picName: 'Siti',
        picPhone: '081234567890',
        slots: ['2026-11-26T09:00', '2026-11-26T10:00'],
      );

      final json = req.toJson();
      expect(json['roomId'], 12);
      expect(json['activityName'], 'Seminar AI');
      expect(json['activityDescription'], isNull);
      final slots = json['slots'] as List;
      expect(slots, [
        {'startAt': '2026-11-26T09:00'},
        {'startAt': '2026-11-26T10:00'},
      ]);
      for (final slot in slots) {
        final startAt = (slot as Map)['startAt'] as String;
        expect(startAt.endsWith('Z'), isFalse);
        expect(RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:00$').hasMatch(startAt), isTrue);
      }
    });
  });

  group('ApiRoomRepository', () {
    test('fetchRooms sends buildingId and floor query params and auth header',
        () async {
      Uri? capturedUri;
      String? capturedAuth;

      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        capturedAuth = request.headers['Authorization'];
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': [_sampleRoomJson()],
          }),
          200,
        );
      });

      final repo = ApiRoomRepository(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000/api',
          client: mockClient,
        ),
      );

      final rooms = await repo.fetchRooms(buildingId: 3, floor: '1');
      expect(capturedUri?.path, '/api/rooms');
      expect(capturedUri?.queryParameters['buildingId'], '3');
      expect(capturedUri?.queryParameters['floor'], '1');
      expect(capturedAuth, 'Bearer valid-jwt-token');
      expect(rooms.length, 1);
      expect(rooms.first.roomCode, 'DIENG-01');
    });
  });

  group('RoomBookingController Idempotency & Error Handling', () {
    const baseRequest = RoomBookingRequest(
      roomId: 12,
      activityName: 'Rapat Koordinasi',
      organizer: 'BEM FILKOM',
      participantCount: 15,
      picName: 'Budi',
      picPhone: '08123456789',
      slots: ['2026-11-26T09:00', '2026-11-26T10:00'],
    );

    test(
        'reuses Idempotency-Key on network/5xx retry and resets after success or payload change',
        () async {
      final capturedKeys = <String?>[];
      var attempt = 0;

      final mockClient = MockClient((request) async {
        capturedKeys.add(request.headers['Idempotency-Key']);
        attempt++;
        if (attempt == 1) {
          throw const SocketException('Network unreachable');
        }
        if (attempt == 2) {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Internal server error'}),
            500,
          );
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Pemesanan berhasil dibuat',
            'data': _sampleBookingResponseJson(),
          }),
          201,
        );
      });

      final repo = ApiRoomRepository(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000/api',
          client: mockClient,
        ),
      );
      final controller = RoomBookingController(repository: repo);

      // 1st attempt: network error -> key preserved
      final res1 = await controller.submitBooking(baseRequest);
      expect(res1, isNull);
      expect(controller.currentIdempotencyKey, isNotNull);

      // 2nd attempt: 500 error -> same key reused
      final res2 = await controller.submitBooking(baseRequest);
      expect(res2, isNull);
      expect(capturedKeys[1], capturedKeys[0]);
      expect(controller.currentIdempotencyKey, capturedKeys[0]);

      // 3rd attempt: 201 success -> same key reused, then reset
      final res3 = await controller.submitBooking(baseRequest);
      expect(res3, isNotNull);
      expect(res3!.bookingCode, 'RB-20261126-0001');
      expect(capturedKeys[2], capturedKeys[0]);
      expect(controller.currentIdempotencyKey, isNull);

      // Next booking with different payload gets a fresh key
      final modifiedRequest = const RoomBookingRequest(
        roomId: 12,
        activityName: 'Rapat Baru',
        organizer: 'BEM FILKOM',
        participantCount: 15,
        picName: 'Budi',
        picPhone: '08123456789',
        slots: ['2026-11-26T11:00'],
      );
      final res4 = await controller.submitBooking(modifiedRequest);
      expect(res4, isNotNull);
      expect(capturedKeys[3], isNotNull);
      expect(capturedKeys[3], isNot(capturedKeys[0]));
    });

    test('generates a new Idempotency-Key when payload changes after error',
        () async {
      final capturedKeys = <String?>[];
      final mockClient = MockClient((request) async {
        capturedKeys.add(request.headers['Idempotency-Key']);
        return http.Response(
          jsonEncode({'success': false, 'message': 'Server busy'}),
          503,
        );
      });

      final repo = ApiRoomRepository(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000/api',
          client: mockClient,
        ),
      );
      final controller = RoomBookingController(repository: repo);

      await controller.submitBooking(baseRequest);
      final firstKey = capturedKeys[0];
      expect(firstKey, isNotNull);

      const changedRequest = RoomBookingRequest(
        roomId: 12,
        activityName: 'Rapat Koordinasi (Revisi)',
        organizer: 'BEM FILKOM',
        participantCount: 15,
        picName: 'Budi',
        picPhone: '08123456789',
        slots: ['2026-11-26T09:00', '2026-11-26T10:00'],
      );
      await controller.submitBooking(changedRequest);
      final secondKey = capturedKeys[1];
      expect(secondKey, isNotNull);
      expect(secondKey, isNot(firstKey));
    });

    test('maps 409 conflict and 400 validation errors and resets 4xx key',
        () async {
      var mode = '409';
      final mockClient = MockClient((request) async {
        if (mode == '409') {
          return http.Response(
            jsonEncode({
              'success': false,
              'message': 'Slot 09:00 sudah dipesan oleh pengguna lain',
            }),
            409,
          );
        }
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'Validasi data gagal',
            'errors': {
              'participantCount': 'Jumlah peserta melebihi kapasitas maksimal',
            },
          }),
          400,
        );
      });

      final repo = ApiRoomRepository(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000/api',
          client: mockClient,
        ),
      );
      final controller = RoomBookingController(repository: repo);

      final res409 = await controller.submitBooking(baseRequest);
      expect(res409, isNull);
      expect(controller.isConflictError, isTrue);
      expect(controller.errorMessage, contains('sudah dipesan'));
      expect(controller.currentIdempotencyKey, isNull);

      mode = '400';
      final res400 = await controller.submitBooking(baseRequest);
      expect(res400, isNull);
      expect(controller.isConflictError, isFalse);
      expect(
        controller.errorMessage,
        'Jumlah peserta melebihi kapasitas maksimal',
      );
      expect(controller.currentIdempotencyKey, isNull);
    });
  });

  group('RoomScheduleController', () {
    test(
        'enforces max 50 slots, prevents duplicates, and blocks booked/past slots',
        () async {
      final mockClient = MockClient((request) async {
        if (request.url.queryParameters.containsKey('month')) {
          final month = request.url.queryParameters['month']!;
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': {
                'roomId': 12,
                'month': month,
                'bookable': true,
                'days': [
                  for (var d = 1; d <= 6; d++)
                    {
                      'date': '2026-11-${d.toString().padLeft(2, '0')}',
                      'totalSlots': 12,
                      'bookedCount': 0,
                      'availableCount': 12,
                      'status': 'open',
                    },
                ],
              },
            }),
            200,
          );
        }

        final date = request.url.queryParameters['date']!;
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': {
              'roomId': 12,
              'date': date,
              'bookable': true,
              'slots': [
                {
                  'startAt': '${date}T07:00:00+07:00',
                  'endAt': '${date}T08:00:00+07:00',
                  'status': 'past',
                },
                {
                  'startAt': '${date}T08:00:00+07:00',
                  'endAt': '${date}T09:00:00+07:00',
                  'status': 'booked',
                },
                for (var h = 9; h <= 18; h++)
                  {
                    'startAt':
                        '${date}T${h.toString().padLeft(2, '0')}:00:00+07:00',
                    'endAt':
                        '${date}T${(h + 1).toString().padLeft(2, '0')}:00:00+07:00',
                    'status': 'available',
                  },
              ],
            },
          }),
          200,
        );
      });

      final repo = ApiRoomRepository(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000/api',
          client: mockClient,
        ),
      );
      final controller = RoomScheduleController(repository: repo);
      await controller.loadMonth(12, DateTime(2026, 11, 1));

      for (var d = 1; d <= 6; d++) {
        controller.toggleDate(DateTime(2026, 11, d));
      }
      await controller.loadSelectedDatesAvailability(12);

      // Cannot select past (7) or booked (8)
      expect(controller.toggleHour(DateTime(2026, 11, 1), 7), isNull);
      expect(controller.toggleHour(DateTime(2026, 11, 1), 8), isNull);
      expect(controller.totalSelectedSlots, 0);

      // Select 50 available slots across 5 days (10 slots per day: 9..18)
      for (var d = 1; d <= 5; d++) {
        for (var h = 9; h <= 18; h++) {
          final err = controller.toggleHour(DateTime(2026, 11, d), h);
          expect(err, isNull);
        }
      }
      expect(controller.totalSelectedSlots, 50);

      // 51st slot is rejected
      final limitErr = controller.toggleHour(DateTime(2026, 11, 6), 9);
      expect(limitErr, isNotNull);
      expect(controller.totalSelectedSlots, 50);

      final slotStrings = controller.buildSlotStrings();
      expect(slotStrings.length, 50);
      expect(slotStrings.toSet().length, 50);
      expect(slotStrings.first, '2026-11-01T09:00');
    });
  });

  group('RoomListController & FloorDropdown Semua Lantai', () {
    test('RoomListController filters by floor, restores all floors with null, and resets on building switch',
        () async {
      final capturedFloors = <String?>[];
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/buildings') {
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': [
                {'id': 1, 'name': 'BNI', 'code': 'BNI', 'isActive': true},
                {'id': 2, 'name': 'KP', 'code': 'KP', 'isActive': true},
              ],
            }),
            200,
          );
        }

        final buildingId = int.parse(request.url.queryParameters['buildingId']!);
        final floor = request.url.queryParameters['floor'];
        capturedFloors.add(floor);

        final allRooms = buildingId == 1
            ? [
                _sampleRoomJson(
                  id: 1,
                  floor: 'Basement',
                  building: {'id': 1, 'name': 'BNI', 'code': 'BNI', 'isActive': true},
                ),
                _sampleRoomJson(
                  id: 2,
                  floor: '1',
                  building: {'id': 1, 'name': 'BNI', 'code': 'BNI', 'isActive': true},
                ),
              ]
            : [
                _sampleRoomJson(
                  id: 3,
                  floor: '2',
                  building: {'id': 2, 'name': 'KP', 'code': 'KP', 'isActive': true},
                ),
              ];

        final filtered = floor == null
            ? allRooms
            : allRooms.where((r) => r['floor'] == floor).toList();

        return http.Response(
          jsonEncode({'success': true, 'message': 'OK', 'data': filtered}),
          200,
        );
      });

      final controller = RoomListController(
        repository: ApiRoomRepository(
          apiClient: ApiClient(
            baseUrl: 'http://localhost:5000/api',
            client: mockClient,
          ),
        ),
      );

      await controller.loadInitial();
      expect(controller.selectedFloor, isNull);
      expect(controller.availableFloors, ['Basement', '1']);
      expect(controller.rooms.length, 2);

      // Pilih lantai spesifik
      await controller.selectFloor('1');
      expect(controller.selectedFloor, '1');
      expect(controller.rooms.length, 1);
      expect(controller.rooms.first.floor, '1');

      // Kembalikan ke "Semua Lantai" (null)
      await controller.selectFloor(null);
      expect(controller.selectedFloor, isNull);
      expect(controller.rooms.length, 2);

      // Pilih lantai lalu pindah tab gedung -> reset ke null
      await controller.selectFloor('Basement');
      expect(controller.selectedFloor, 'Basement');
      await controller.selectBuilding(2);
      expect(controller.selectedBuildingId, 2);
      expect(controller.selectedFloor, isNull);
      expect(controller.availableFloors, ['2']);
      expect(capturedFloors.last, isNull);
    });

    testWidgets('FloorDropdown includes Semua Lantai option and selects null cleanly',
        (tester) async {
      String? selected = '1';
      final changes = <String?>[];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return FloorDropdown(
                  value: selected,
                  items: const ['Basement', '1', '2'],
                  onChanged: (val) {
                    changes.add(val);
                    setState(() => selected = val);
                  },
                );
              },
            ),
          ),
        ),
      );

      // Buka dropdown dan pilih "Semua Lantai"
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      expect(find.text('Semua Lantai'), findsWidgets);

      await tester.tap(find.text('Semua Lantai').last);
      await tester.pumpAndSettle();
      expect(changes.last, isNull);
      expect(selected, isNull);
    });
  });
}
