import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fe_mobile/core/network/api_client.dart';
import 'package:fe_mobile/features/inventory/models/inventory_item.dart';
import 'package:fe_mobile/features/inventory/repositories/inventory_repository.dart';
import 'package:fe_mobile/features/inventory/viewmodels/inventory_cart_controller.dart';
import 'package:fe_mobile/features/inventory/viewmodels/inventory_controller.dart';

Map<String, dynamic> _sampleItemJson({
  int id = 16,
  Map<String, dynamic>? category = const {
    'id': 2,
    'name': 'Furnitur',
    'slug': 'furnitur',
  },
  String? imageUrl = 'https://res.cloudinary.com/demo/kursi.png',
  bool withUnits = true,
}) =>
    {
      'id': id,
      'categoryId': 2,
      'name': 'Kursi Lipat',
      'imageUrl': imageUrl,
      'isActive': true,
      'category': category,
      'totalUnits': 3,
      'availableUnits': 2,
      if (withUnits)
        'units': [
          {
            'id': 101,
            'itemId': id,
            'inventoryCode': 'KRS-01',
            'condition': 'good',
            'isActive': true,
            'notes': null,
          },
          {
            'id': 102,
            'itemId': id,
            'inventoryCode': 'KRS-02',
            'condition': 'good',
            'isActive': true,
            'notes': 'Baru',
          },
        ],
    };

Map<String, dynamic> _sampleBorrowingResponseJson({
  int id = 55,
  String borrowingCode = 'IB-20261126-0001',
}) =>
    {
      'id': id,
      'borrowingCode': borrowingCode,
      'userId': 10,
      'activityName': 'Seminar Nasional',
      'picName': 'Siti Rahma',
      'picPhone': '081234567890',
      'status': 'booked',
      'timeStatus': 'upcoming',
      'hasOverdueUnits': false,
      'units': [
        {
          'id': 201,
          'itemBorrowingId': id,
          'itemUnitId': 101,
          'inventoryCode': 'KRS-01',
          'returnStatus': 'borrowed',
          'isOverdue': false,
          'item': {
            'id': 16,
            'name': 'Kursi Lipat',
            'imageUrl': 'https://res.cloudinary.com/demo/kursi.png',
          },
          'slots': [
            {
              'id': 301,
              'startAt': '2026-11-26T09:00:00+07:00',
              'endAt': '2026-11-26T10:00:00+07:00',
              'timeStatus': 'upcoming',
            },
          ],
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

  group('Inventory Models & Timezone Helpers', () {
    test('InventoryItem.fromJson and InventoryUnit.fromJson parse safely', () {
      final full = InventoryItem.fromJson(_sampleItemJson());
      expect(full.numericId, 16);
      expect(full.id, '16');
      expect(full.categoryId, 2);
      expect(full.name, 'Kursi Lipat');
      expect(full.category?.name, 'Furnitur');
      expect(full.totalUnits, 3);
      expect(full.availableUnits, 2);
      expect(full.units.length, 2);
      expect(full.units.first.id, 101);
      expect(full.units.first.inventoryCode, 'KRS-01');
      expect(full.units.first.condition, 'good');
      expect(full.units.first.isSelectable, isTrue);

      final nullable = InventoryItem.fromJson(
        _sampleItemJson(
          category: null,
          imageUrl: null,
          withUnits: false,
        ),
      );
      expect(nullable.category, isNull);
      expect(nullable.imageUrl, isNull);
      expect(nullable.units, isEmpty);

      // Mengabaikan field lama (description/specifications) secara defensif tanpa error
      final legacy = InventoryItem.fromJson({
        ..._sampleItemJson(withUnits: false),
        'description': 'Deskripsi lama',
        'specifications': {'bahan': 'besi'},
      });
      expect(legacy.name, 'Kursi Lipat');
    });

    test('ItemUnitAvailabilityDay & Month parse backend shapes and hours', () {
      final day = ItemUnitAvailabilityDay.fromJson({
        'itemUnitId': 101,
        'inventoryCode': 'KRS-01',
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
            'startAt': '2026-11-26T13:00:00+07:00',
            'endAt': '2026-11-26T14:00:00+07:00',
            'status': 'available',
          },
        ],
      });

      expect(day.itemUnitId, 101);
      expect(day.inventoryCode, 'KRS-01');
      expect(day.bookable, isTrue);
      expect(day.slots[0].status, RoomSlotStatus.past);
      expect(day.slots[1].status, RoomSlotStatus.booked);
      expect(day.slots[2].status, RoomSlotStatus.available);
      expect(day.slots[2].hour, 13);
      expect(extractHourFromIsoSlot('2026-11-26T13:00:00Z'), 13);

      final month = ItemUnitMonthAvailability.fromJson({
        'itemUnitId': 101,
        'inventoryCode': 'KRS-01',
        'month': '2026-11',
        'bookable': false,
        'days': [
          {
            'date': '2026-11-26',
            'totalSlots': 12,
            'bookedCount': 12,
            'availableCount': 0,
            'status': 'full',
          },
        ],
      });
      expect(month.itemUnitId, 101);
      expect(month.bookable, isFalse);
      expect(month.days.single.status, RoomMonthDayStatus.full);
    });

    test('ItemBorrowingRequest.toJson sends itemUnitId & hourly startAt without Z',
        () {
      const req = ItemBorrowingRequest(
        activityName: 'Workshop Flutter',
        picName: 'Budi',
        picPhone: '081234567890',
        units: [
          ItemBorrowingUnitRequest(
            itemUnitId: 101,
            slots: ['2026-11-26T09:00', '2026-11-26T10:00'],
          ),
        ],
      );

      final json = req.toJson();
      expect(json['activityName'], 'Workshop Flutter');
      final units = json['units'] as List;
      expect(units.length, 1);
      expect((units.first as Map)['itemUnitId'], 101);
      final slots = (units.first as Map)['slots'] as List;
      expect(slots, [
        {'startAt': '2026-11-26T09:00'},
        {'startAt': '2026-11-26T10:00'},
      ]);
      for (final s in slots) {
        expect(((s as Map)['startAt'] as String).endsWith('Z'), isFalse);
      }
    });
  });

  group('ApiInventoryRepository', () {
    test('fetchItems encodes categoryId and q query params and sends token',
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
            'data': [_sampleItemJson()],
          }),
          200,
        );
      });

      final repo = ApiInventoryRepository(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000/api',
          client: mockClient,
        ),
      );

      final items = await repo.fetchItems(categoryId: 2, q: 'kursi lipat');
      expect(capturedUri?.path, '/api/items');
      expect(capturedUri?.queryParameters['categoryId'], '2');
      expect(capturedUri?.queryParameters['q'], 'kursi lipat');
      expect(capturedAuth, 'Bearer valid-jwt-token');
      expect(items.length, 1);
      expect(items.first.name, 'Kursi Lipat');
    });
  });

  group('InventoryBorrowingController Idempotency & Error Handling', () {
    const req = ItemBorrowingRequest(
      activityName: 'Seminar Nasional',
      picName: 'Siti Rahma',
      picPhone: '081234567890',
      units: [
        ItemBorrowingUnitRequest(
          itemUnitId: 101,
          slots: ['2026-11-26T09:00'],
        ),
      ],
    );

    test('reuses Idempotency-Key on network/5xx retry and resets on success',
        () async {
      final keys = <String?>[];
      var attempt = 0;

      final mockClient = MockClient((request) async {
        keys.add(request.headers['Idempotency-Key']);
        attempt++;
        if (attempt == 1) throw const SocketException('Timeout');
        if (attempt == 2) {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Server Error'}),
            500,
          );
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': _sampleBorrowingResponseJson(),
          }),
          201,
        );
      });

      final repo = ApiInventoryRepository(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000/api',
          client: mockClient,
        ),
      );
      final controller = InventoryBorrowingController(repository: repo);

      expect(await controller.submitBorrowing(req), isNull);
      expect(controller.currentIdempotencyKey, isNotNull);

      expect(await controller.submitBorrowing(req), isNull);
      expect(keys[1], keys[0]);

      final res = await controller.submitBorrowing(req);
      expect(res, isNotNull);
      expect(res!.borrowingCode, 'IB-20261126-0001');
      expect(keys[2], keys[0]);
      expect(controller.currentIdempotencyKey, isNull);
    });

    test('maps 409 overdue/conflict and 400 validation errors', () async {
      var mode = 'overdue';
      final mockClient = MockClient((request) async {
        if (mode == 'overdue') {
          return http.Response(
            jsonEncode({
              'success': false,
              'message':
                  'Unit barang KRS-01 belum dikembalikan dari peminjaman sebelumnya (terlambat)',
            }),
            409,
          );
        }
        if (mode == 'conflict') {
          return http.Response(
            jsonEncode({
              'success': false,
              'message': 'Beberapa slot waktu sudah terisi',
            }),
            409,
          );
        }
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'Validasi data gagal',
            'errors': {
              'units.0.slots.0.startAt': 'Slot waktu tidak boleh di masa lalu',
            },
          }),
          400,
        );
      });

      final repo = ApiInventoryRepository(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000/api',
          client: mockClient,
        ),
      );
      final controller = InventoryBorrowingController(repository: repo);

      await controller.submitBorrowing(req);
      expect(controller.isConflictError, isTrue);
      expect(controller.isOverdueConflict, isTrue);

      mode = 'conflict';
      await controller.submitBorrowing(req);
      expect(controller.isConflictError, isTrue);
      expect(controller.isOverdueConflict, isFalse);

      mode = '400';
      await controller.submitBorrowing(req);
      expect(controller.isConflictError, isFalse);
      expect(
        controller.errorMessage,
        'Slot waktu tidak boleh di masa lalu',
      );
    });
  });

  group('InventoryCartController & InventoryScheduleController', () {
    test(
        'cart enforces max 20 units, max 50 slots, no duplicates, allows different items, and clears',
        () {
      final cart = InventoryCartController.forTesting();
      const itemA = InventoryItem(id: '1', numericId: 1, name: 'Kursi');
      const itemB = InventoryItem(id: '2', numericId: 2, name: 'Proyektor');

      // Different items allowed
      expect(
        cart.addOrUpdate(
          item: itemA,
          unit: const InventoryUnit(id: 1, inventoryCode: 'K-01'),
          unitCode: 'K-01',
          schedule: {
            DateTime(2026, 12, 1): [9, 10],
          },
        ),
        isNull,
      );
      expect(
        cart.addOrUpdate(
          item: itemB,
          unit: const InventoryUnit(id: 2, inventoryCode: 'P-01'),
          unitCode: 'P-01',
          schedule: {
            DateTime(2026, 12, 1): [11],
          },
        ),
        isNull,
      );
      expect(cart.cart.count, 2);

      // Duplicate unitId updates existing entry instead of adding
      expect(
        cart.addOrUpdate(
          item: itemA,
          unit: const InventoryUnit(id: 1, inventoryCode: 'K-01'),
          unitCode: 'K-01',
          schedule: {
            DateTime(2026, 12, 1): [12],
          },
        ),
        isNull,
      );
      expect(cart.cart.count, 2);

      // > 50 slots rejected
      final fiftyOneSlots = <DateTime, List<int>>{
        for (var d = 1; d <= 5; d++)
          DateTime(2026, 12, d): [7, 8, 9, 10, 11, 12, 13, 14, 15, 16],
        DateTime(2026, 12, 6): [7],
      };
      expect(
        cart.addOrUpdate(
          item: itemA,
          unit: const InventoryUnit(id: 99, inventoryCode: 'K-99'),
          unitCode: 'K-99',
          schedule: fiftyOneSlots,
        ),
        isNotNull,
      );

      // Fill up to 20 units, 21st rejected
      for (var id = 3; id <= 20; id++) {
        expect(
          cart.addOrUpdate(
            item: itemB,
            unit: InventoryUnit(id: id, inventoryCode: 'U-$id'),
            unitCode: 'U-$id',
            schedule: {
              DateTime(2026, 12, 1): [9],
            },
          ),
          isNull,
        );
      }
      expect(cart.cart.count, 20);
      expect(
        cart.addOrUpdate(
          item: itemB,
          unit: const InventoryUnit(id: 21, inventoryCode: 'U-21'),
          unitCode: 'U-21',
          schedule: {
            DateTime(2026, 12, 1): [9],
          },
        ),
        isNotNull,
      );

      cart.clear();
      expect(cart.cart.isEmpty, isTrue);
    });

    test('schedule controller blocks booked and past slots', () async {
      final mockClient = MockClient((request) async {
        if (request.url.queryParameters.containsKey('month')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': {
                'itemUnitId': 101,
                'inventoryCode': 'KRS-01',
                'month': '2026-12',
                'bookable': true,
                'days': [
                  {
                    'date': '2026-12-01',
                    'totalSlots': 12,
                    'bookedCount': 1,
                    'availableCount': 10,
                    'status': 'limited',
                  },
                ],
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': {
              'itemUnitId': 101,
              'inventoryCode': 'KRS-01',
              'date': '2026-12-01',
              'bookable': true,
              'slots': [
                {
                  'startAt': '2026-12-01T07:00:00+07:00',
                  'endAt': '2026-12-01T08:00:00+07:00',
                  'status': 'past',
                },
                {
                  'startAt': '2026-12-01T08:00:00+07:00',
                  'endAt': '2026-12-01T09:00:00+07:00',
                  'status': 'booked',
                },
                {
                  'startAt': '2026-12-01T09:00:00+07:00',
                  'endAt': '2026-12-01T10:00:00+07:00',
                  'status': 'available',
                },
              ],
            },
          }),
          200,
        );
      });

      final repo = ApiInventoryRepository(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000/api',
          client: mockClient,
        ),
      );
      final controller = InventoryScheduleController(repository: repo);
      await controller.loadMonth(101, DateTime(2026, 12, 1));
      controller.toggleDate(DateTime(2026, 12, 1));
      await controller.loadSelectedDatesAvailability(101);

      expect(controller.toggleHour(DateTime(2026, 12, 1), 7), isNull);
      expect(controller.toggleHour(DateTime(2026, 12, 1), 8), isNull);
      expect(controller.totalSelectedSlots, 0);

      expect(controller.toggleHour(DateTime(2026, 12, 1), 9), isNull);
      expect(controller.totalSelectedSlots, 1);
    });
  });
}
