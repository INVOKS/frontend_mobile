import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fe_mobile/core/network/api_client.dart';
import 'package:fe_mobile/features/booking_history/models/booking_history.dart';
import 'package:fe_mobile/features/booking_history/models/item_booking_history.dart';
import 'package:fe_mobile/features/booking_history/repositories/booking_history_repository.dart';
import 'package:fe_mobile/features/booking_history/viewmodels/booking_history_controller.dart';
import 'package:fe_mobile/features/booking_history/views/screens/booking_history_detail.dart';
import 'package:fe_mobile/features/booking_history/views/widgets/booking_card.dart';
import 'package:fe_mobile/features/booking_history/views/widgets/booking_filter_dropdown.dart';
import 'package:fe_mobile/features/booking_history/views/widgets/item_booking_card.dart';

import 'fixtures/dummy_repositories.dart';

Map<String, dynamic> _sampleRoomBookingJson({
  int id = 10,
  String bookingCode = 'RB-20261208-ABCD',
  String status = 'booked',
  String timeStatus = 'upcoming',
  bool nullRoom = false,
}) =>
    {
      'id': id,
      'bookingCode': bookingCode,
      'userId': 5,
      'roomId': 12,
      'activityName': 'Seminar Teknologi',
      'activityDescription': null,
      'organizer': 'BEM',
      'participantCount': 20,
      'picName': 'Andi',
      'picPhone': '081234567890',
      'status': status,
      'timeStatus': timeStatus,
      'createdAt': '2026-12-06T03:00:00.000Z',
      'updatedAt': '2026-12-06T03:00:00.000Z',
      'room': nullRoom
          ? null
          : {
              'id': 12,
              'roomCode': 'DIENG-01',
              'name': 'dieng 01',
              'floor': '1',
              'capacityMax': 30,
              'building': {'id': 3, 'name': 'Dieng', 'code': 'DNG'},
            },
      'slots': [
        {
          'id': 1,
          'startAt': '2026-12-08T13:00:00+07:00',
          'endAt': '2026-12-08T14:00:00+07:00',
          'timeStatus': 'upcoming',
        },
        {
          'id': 2,
          'startAt': '2026-12-08T14:00:00+07:00',
          'endAt': '2026-12-08T15:00:00+07:00',
          'timeStatus': 'upcoming',
        },
      ],
    };

Map<String, dynamic> _sampleItemBorrowingJson({
  int id = 20,
  String borrowingCode = 'IB-20261208-XYZ1',
  String status = 'booked',
  String timeStatus = 'ongoing',
  bool hasOverdueUnits = false,
  bool nullItem = false,
}) =>
    {
      'id': id,
      'borrowingCode': borrowingCode,
      'userId': 5,
      'activityName': 'Praktikum',
      'picName': 'Budi',
      'picPhone': '081234567890',
      'status': status,
      'timeStatus': timeStatus,
      'hasOverdueUnits': hasOverdueUnits,
      'createdAt': '2026-12-06T03:00:00.000Z',
      'units': [
        {
          'id': 101,
          'itemBorrowingId': id,
          'itemUnitId': 17,
          'inventoryCode': 'KRS-01',
          'returnStatus': status == 'completed' ? 'returned' : 'borrowed',
          'isOverdue': hasOverdueUnits,
          'item': nullItem
              ? null
              : {
                  'id': 16,
                  'name': 'Kursi Lipat',
                  'imageUrl': 'https://res.cloudinary.com/demo/k.png',
                },
          'slots': [
            {
              'id': 301,
              'startAt': '2026-12-08T08:00:00+07:00',
              'endAt': '2026-12-08T09:00:00+07:00',
              'timeStatus': timeStatus,
            },
            {
              'id': 302,
              'startAt': '2026-12-08T10:00:00+07:00',
              'endAt': '2026-12-08T11:00:00+07:00',
              'timeStatus': timeStatus,
            },
          ],
        },
      ],
    };

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'invoks_token': 'jwt-token'});
    ApiClient.globalOnUnauthorized = null;
  });

  group('Booking History Models, Schedule Merge & Status Mapping', () {
    test('parses room booking and handles null room safely', () {
      final full = BookingHistory.fromJson(_sampleRoomBookingJson());
      expect(full.id, 10);
      expect(full.bookingId, 'RB-20261208-ABCD');
      expect(full.building, 'Dieng');
      expect(full.room, 'dieng 01');
      expect(full.floor, '1');
      expect(full.capacity, 30);
      expect(full.mergedSchedules.length, 1);
      expect(full.mergedSchedules.first.dateDisplay, '08/12/2026');
      expect(full.mergedSchedules.first.timeRangeDisplay, '13.00 - 15.00');

      final nullRoom =
          BookingHistory.fromJson(_sampleRoomBookingJson(nullRoom: true));
      expect(nullRoom.building, '-');
      expect(nullRoom.room, '-');
    });

    test('parses item borrowing and handles null item safely', () {
      final full = ItemBookingHistory.fromJson(_sampleItemBorrowingJson());
      expect(full.id, 20);
      expect(full.bookingId, 'IB-20261208-XYZ1');
      expect(full.items.length, 1);
      expect(full.items.first.name, 'Kursi Lipat');
      expect(full.items.first.unitCode, 'KRS-01');
      expect(full.items.first.mergedSchedules.first.timeRangeDisplay,
          '08.00 - 09.00, 10.00 - 11.00');

      final nullItem =
          ItemBookingHistory.fromJson(_sampleItemBorrowingJson(nullItem: true));
      expect(nullItem.items.first.name, 'KRS-01');
    });

    test('mergeIsoSlotsByDate merges consecutive hours and ignores timezone Z',
        () {
      final merged = mergeIsoSlotsByDate([
        '2026-12-08T13:00:00+07:00',
        '2026-12-08T14:00:00Z',
        '2026-12-08T15:00:00+07:00',
        '2026-12-08T16:00:00+07:00',
      ]);
      expect(merged.length, 1);
      expect(merged.first.dateDisplay, '08/12/2026');
      expect(merged.first.timeRangeDisplay, '13.00 - 17.00');
    });

    test('mapBookingStatus & mapItemUnitStatus cover all combinations', () {
      expect(
        mapBookingStatus(status: 'cancelled', timeStatus: 'cancelled').label,
        'Dibatalkan',
      );
      expect(
        mapBookingStatus(status: 'booked', timeStatus: 'upcoming').label,
        'Akan datang',
      );
      expect(
        mapBookingStatus(status: 'booked', timeStatus: 'ongoing').label,
        'Berlangsung',
      );
      expect(
        mapBookingStatus(status: 'booked', timeStatus: 'completed').label,
        'Selesai',
      );

      expect(
        mapBookingStatus(
                status: 'booked', timeStatus: 'upcoming', isItemBorrowing: true)
            .label,
        'Akan datang',
      );
      expect(
        mapBookingStatus(
                status: 'booked', timeStatus: 'ongoing', isItemBorrowing: true)
            .label,
        'Dipinjam',
      );
      expect(
        mapBookingStatus(
          status: 'booked',
          timeStatus: 'completed',
          hasOverdueUnits: true,
          isItemBorrowing: true,
        ).label,
        'Terlambat',
      );
      expect(
        mapBookingStatus(
                status: 'completed',
                timeStatus: 'completed',
                isItemBorrowing: true)
            .label,
        'Dikembalikan',
      );

      expect(
        mapItemUnitStatus(returnStatus: 'returned', isOverdue: false),
        'Dikembalikan',
      );
      expect(
        mapItemUnitStatus(returnStatus: 'borrowed', isOverdue: true),
        'Terlambat dikembalikan',
      );
      expect(
        mapItemUnitStatus(returnStatus: 'borrowed', isOverdue: false),
        'Dipinjam',
      );
    });
  });

  group('BookingHistoryController', () {
    test('lazy loads per tab, refreshes, filters, and handles error/retry',
        () async {
      var roomCalls = 0;
      var itemCalls = 0;
      var failRoomOnce = true;

      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/room-bookings/me') {
          roomCalls++;
          if (failRoomOnce) {
            failRoomOnce = false;
            return http.Response(
              jsonEncode({'success': false, 'message': 'Server error'}),
              500,
            );
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                _sampleRoomBookingJson(id: 1, timeStatus: 'upcoming'),
                _sampleRoomBookingJson(id: 2, timeStatus: 'completed'),
              ],
            }),
            200,
          );
        }
        if (request.url.path == '/api/item-borrowings/me') {
          itemCalls++;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                _sampleItemBorrowingJson(id: 20, status: 'booked'),
              ],
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final repo = ApiBookingHistoryRepository(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000/api',
          client: mockClient,
        ),
      );
      final controller = BookingHistoryController(repository: repo);

      // Error then retry on room tab
      await controller.loadRooms();
      expect(controller.roomState, BookingHistoryLoadState.error);
      expect(itemCalls, 0);

      await controller.loadRooms(force: true);
      expect(controller.roomState, BookingHistoryLoadState.success);
      expect(controller.filteredRooms.length, 2);

      // Filter client-side
      controller.setFilter(BookingHistoryFilter.upcoming);
      expect(controller.filteredRooms.length, 1);
      expect(controller.filteredRooms.first.id, 1);

      controller.setFilter(BookingHistoryFilter.completed);
      expect(controller.filteredRooms.length, 1);
      expect(controller.filteredRooms.first.id, 2);

      // Lazy load item tab
      await controller.selectTab(1);
      expect(itemCalls, 1);
      expect(controller.itemState, BookingHistoryLoadState.success);
      expect(controller.filteredItems.length, 1);

      // Refresh current tab (item)
      await controller.refreshCurrentTab();
      expect(itemCalls, 2);
      expect(roomCalls, 2);
    });

    test('ignores stale room responses', () async {
      final c1 = Completer<http.Response>();
      final c2 = Completer<http.Response>();
      var call = 0;

      final mockClient = MockClient((request) {
        call++;
        return call == 1 ? c1.future : c2.future;
      });

      final repo = ApiBookingHistoryRepository(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000/api',
          client: mockClient,
        ),
      );
      final controller = BookingHistoryController(repository: repo);

      final f1 = controller.loadRooms(force: true);
      await Future<void>.delayed(Duration.zero);
      final f2 = controller.loadRooms(force: true);
      await Future<void>.delayed(Duration.zero);

      c2.complete(http.Response(
        jsonEncode({
          'success': true,
          'data': [_sampleRoomBookingJson(id: 99, bookingCode: 'RB-NEW')],
        }),
        200,
      ));
      await f2;

      c1.complete(http.Response(
        jsonEncode({
          'success': true,
          'data': [_sampleRoomBookingJson(id: 1, bookingCode: 'RB-OLD')],
        }),
        200,
      ));
      await f1;

      expect(controller.rooms.length, 1);
      expect(controller.rooms.first.bookingId, 'RB-NEW');
    });
  });

  group('Booking Cancellation Logic & UI', () {
    test('canCancel evaluates all room and item status combinations accurately',
        () {
      // Room combinations
      expect(
        BookingHistory.fromJson(
          _sampleRoomBookingJson(status: 'booked', timeStatus: 'upcoming'),
        ).canCancel,
        isTrue,
      );
      expect(
        BookingHistory.fromJson(
          _sampleRoomBookingJson(status: 'booked', timeStatus: 'ongoing'),
        ).canCancel,
        isFalse,
      );
      expect(
        BookingHistory.fromJson(
          _sampleRoomBookingJson(status: 'booked', timeStatus: 'completed'),
        ).canCancel,
        isFalse,
      );
      expect(
        BookingHistory.fromJson(
          _sampleRoomBookingJson(status: 'cancelled', timeStatus: 'cancelled'),
        ).canCancel,
        isFalse,
      );

      // Item combinations
      expect(
        ItemBookingHistory.fromJson(
          _sampleItemBorrowingJson(status: 'booked', timeStatus: 'upcoming'),
        ).canCancel,
        isTrue,
      );
      expect(
        ItemBookingHistory.fromJson(
          _sampleItemBorrowingJson(status: 'booked', timeStatus: 'ongoing'),
        ).canCancel,
        isFalse,
      );
      expect(
        ItemBookingHistory.fromJson(
          _sampleItemBorrowingJson(status: 'completed', timeStatus: 'completed'),
        ).canCancel,
        isFalse,
      );
      expect(
        ItemBookingHistory.fromJson(
          _sampleItemBorrowingJson(
              status: 'cancelled', timeStatus: 'cancelled'),
        ).canCancel,
        isFalse,
      );

      // Partial return blocks canCancel
      final partialJson =
          _sampleItemBorrowingJson(status: 'booked', timeStatus: 'upcoming');
      ((partialJson['units'] as List).first as Map)['returnStatus'] =
          'returned';
      expect(ItemBookingHistory.fromJson(partialJson).canCancel, isFalse);
    });

    test(
        'cancelled item borrowing forces unit label Dibatalkan even with returnStatus borrowed and never Terlambat',
        () {
      final raw = _sampleItemBorrowingJson(
        status: 'cancelled',
        timeStatus: 'cancelled',
        hasOverdueUnits: true,
      );
      // Backend keeps returnStatus = borrowed and slots = [] on cancelled borrowing
      final u0 = (raw['units'] as List).first as Map<String, dynamic>;
      u0['returnStatus'] = 'borrowed';
      u0['isOverdue'] = true;
      u0['slots'] = <Map<String, dynamic>>[];

      final parsed = ItemBookingHistory.fromJson(raw);
      expect(parsed.isCancelled, isTrue);
      expect(parsed.statusInfo.label, 'Dibatalkan');
      expect(parsed.statusInfo.isUpcomingBucket, isFalse);
      expect(parsed.effectiveHasOverdueUnits, isFalse);
      expect(parsed.items.first.unitStatusLabel, 'Dibatalkan');
      expect(parsed.items.first.effectiveIsOverdue, isFalse);

      expect(
        mapBookingStatus(
          status: 'cancelled',
          timeStatus: 'completed',
          hasOverdueUnits: true,
          isItemBorrowing: true,
        ).label,
        'Dibatalkan',
      );
      expect(
        mapItemUnitStatus(
          headerStatus: 'cancelled',
          returnStatus: 'borrowed',
          isOverdue: true,
        ),
        'Dibatalkan',
      );
    });

    test(
        'cancel success updates detail & list, prevents double-tap, and 400/403 maps backend message',
        () async {
      final patchCompleter = Completer<http.Response>();
      var patchCalls = 0;
      var mode = 'success';

      final mockClient = MockClient((request) async {
        if (request.method == 'GET' &&
            request.url.path == '/api/room-bookings/me') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                _sampleRoomBookingJson(
                    id: 10, status: 'booked', timeStatus: 'upcoming'),
              ],
            }),
            200,
          );
        }
        if (request.method == 'GET' &&
            request.url.path == '/api/room-bookings/10') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': _sampleRoomBookingJson(
                id: 10,
                status: mode == '400' ? 'booked' : 'cancelled',
                timeStatus: mode == '400' ? 'ongoing' : 'cancelled',
              ),
            }),
            200,
          );
        }
        if (request.method == 'PATCH' &&
            request.url.path == '/api/room-bookings/10/cancel') {
          patchCalls++;
          if (mode == 'success') {
            return patchCompleter.future;
          }
          if (mode == '403') {
            return http.Response(
              jsonEncode({
                'success': false,
                'message':
                    'Anda tidak memiliki akses untuk membatalkan peminjaman ini',
              }),
              403,
            );
          }
          return http.Response(
            jsonEncode({
              'success': false,
              'message':
                  'Peminjaman ruangan yang sudah berlangsung atau selesai tidak dapat dibatalkan',
            }),
            400,
          );
        }
        return http.Response('Not found', 404);
      });

      final repo = ApiBookingHistoryRepository(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000/api',
          client: mockClient,
        ),
      );
      final listCtrl = BookingHistoryController(repository: repo);
      await listCtrl.loadRooms();
      expect(listCtrl.rooms.first.isCancelled, isFalse);

      final detailCtrl = BookingHistoryDetailController(repository: repo);
      await detailCtrl.loadRoomBooking(10, initial: listCtrl.rooms.first);

      // Double-tap: second call returns null immediately without second HTTP call
      final f1 = detailCtrl.cancelRoomBooking(
        10,
        onUpdated: listCtrl.updateRoomInList,
      );
      await Future<void>.delayed(Duration.zero);
      final f2 = detailCtrl.cancelRoomBooking(
        10,
        onUpdated: listCtrl.updateRoomInList,
      );
      expect(await f2, isNull);

      final cancelledJson = _sampleRoomBookingJson(
        id: 10,
        status: 'cancelled',
        timeStatus: 'cancelled',
      )..['slots'] = <Map<String, dynamic>>[];

      patchCompleter.complete(
        http.Response(
          jsonEncode({
            'success': true,
            'message': 'Peminjaman ruangan berhasil dibatalkan',
            'data': cancelledJson,
          }),
          200,
        ),
      );

      final msg = await f1;
      expect(msg, 'Peminjaman ruangan berhasil dibatalkan');
      expect(patchCalls, 1);
      expect(detailCtrl.roomBooking?.isCancelled, isTrue);
      expect(listCtrl.rooms.first.isCancelled, isTrue);

      // 403 error message
      mode = '403';
      final res403 = await detailCtrl.cancelRoomBooking(10);
      expect(res403, isNull);
      expect(
        detailCtrl.cancelError,
        'Anda tidak memiliki akses untuk membatalkan peminjaman ini',
      );

      // 400 error message & reloads latest status (ongoing -> canCancel false)
      mode = '400';
      final res400 = await detailCtrl.cancelRoomBooking(10);
      expect(res400, isNull);
      expect(
        detailCtrl.cancelError,
        'Peminjaman ruangan yang sudah berlangsung atau selesai tidak dapat dibatalkan',
      );
      expect(detailCtrl.roomBooking?.timeStatus, 'ongoing');
      expect(detailCtrl.canCancel, isFalse);
    });

    testWidgets(
        'renders cancelled room and item bookings with empty slots safely',
        (tester) async {
      final cancelledRoom = BookingHistory.fromJson(
        _sampleRoomBookingJson(
          id: 50,
          status: 'cancelled',
          timeStatus: 'cancelled',
        )..['slots'] = <Map<String, dynamic>>[],
      );

      final rawCancelledItem = _sampleItemBorrowingJson(
        id: 60,
        status: 'cancelled',
        timeStatus: 'cancelled',
      );
      ((rawCancelledItem['units'] as List).first as Map)['slots'] =
          <Map<String, dynamic>>[];
      final cancelledItem = ItemBookingHistory.fromJson(rawCancelledItem);

      final dummyCtrl = BookingHistoryDetailController(
        repository: DummyBookingHistoryRepository(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  BookingCard(booking: cancelledRoom),
                  ItemBookingCard(booking: cancelledItem),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.text('Dibatalkan'), findsWidgets);
      expect(find.text('Jadwal dilepas karena dibatalkan'), findsNWidgets(2));
      expect(find.text('Terlambat dikembalikan'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          home: BookingHistoryDetailScreen.room(
            roomBookingId: 0,
            initialRoomBooking: cancelledRoom,
            controller: dummyCtrl,
          ),
        ),
      );
      expect(find.text('Dibatalkan'), findsOneWidget);
      expect(find.text('Jadwal dilepas karena dibatalkan'), findsOneWidget);
      expect(find.text('Batalkan'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          home: BookingHistoryDetailScreen.item(
            key: const ValueKey('item-detail'),
            itemBorrowingId: 0,
            initialItemBorrowing: cancelledItem,
            controller: BookingHistoryDetailController(
              repository: DummyBookingHistoryRepository(),
            ),
          ),
        ),
      );
      expect(find.text('Dibatalkan'), findsWidgets);
      expect(find.text('Jadwal dilepas karena dibatalkan'), findsOneWidget);
      expect(find.text('Batalkan'), findsNothing);
    });
  });
}
