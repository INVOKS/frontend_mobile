import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fe_mobile/core/network/api_client.dart';
import 'package:fe_mobile/features/home/models/home_favorites.dart';
import 'package:fe_mobile/features/home/repositories/home_repository.dart';
import 'package:fe_mobile/features/home/viewmodels/home_controller.dart';
import 'package:fe_mobile/features/home/views/screens/homepage.dart';
import 'package:fe_mobile/features/home/views/widgets/rank_badge.dart';
import 'package:fe_mobile/features/inventory/views/screens/inventory_detail.dart';
import 'package:fe_mobile/features/room/views/screens/room_detail.dart';

Map<String, dynamic> _sampleFavRoomJson({
  int id = 12,
  String name = 'dieng 01',
  String? imageUrl = 'https://res.cloudinary.com/demo/room.jpg',
  Map<String, dynamic>? building = const {
    'id': 3,
    'name': 'Dieng',
    'code': 'DNG',
    'isActive': true,
  },
  int? bookingCount = 0,
}) =>
    {
      'id': id,
      'buildingId': 3,
      'roomCode': 'DIENG-01',
      'name': name,
      'floor': '1',
      'capacityMin': 18,
      'capacityMax': 18,
      'description': 'Ruang kelas',
      'imageUrl': imageUrl,
      'status': 'available',
      'isActive': true,
      'building': building,
      'roomFacilities': [],
      'bookingCount': bookingCount,
    };

Map<String, dynamic> _sampleFavItemJson({
  int id = 16,
  String name = 'Kursi Lipat',
  String? imageUrl = 'https://res.cloudinary.com/demo/kursi.png',
  int? borrowCount = 0,
}) =>
    {
      'id': id,
      'categoryId': 2,
      'name': name,
      'description': 'Kursi',
      'specifications': {'bahan': 'besi'},
      'imageUrl': imageUrl,
      'isActive': true,
      'category': {'id': 2, 'name': 'Furnitur', 'slug': 'furnitur'},
      'totalUnits': 3,
      'availableUnits': 3,
      'borrowCount': borrowCount,
    };

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'invoks_token': 'jwt-token'});
    ApiClient.globalOnUnauthorized = null;
  });

  group('HomeFavorites Model & ApiHomeRepository', () {
    test('parses real payload including null fields and zero counts', () {
      final parsed = HomeFavorites.fromJson({
        'rooms': [
          _sampleFavRoomJson(
            imageUrl: null,
            building: null,
            bookingCount: null,
          ),
        ],
        'items': [
          _sampleFavItemJson(imageUrl: null, borrowCount: 0),
        ],
      });

      expect(parsed.rooms.length, 1);
      expect(parsed.rooms.first.room.imageUrl, isNull);
      expect(parsed.rooms.first.room.building, isNull);
      expect(parsed.rooms.first.bookingCount, 0);
      expect(parsed.hasRankedRooms, isFalse);

      expect(parsed.items.length, 1);
      expect(parsed.items.first.item.imageUrl, isNull);
      expect(parsed.items.first.borrowCount, 0);
      expect(parsed.hasRankedItems, isFalse);
    });

    test('triggers globalOnUnauthorized on authenticated 401', () async {
      var unauthorizedCalled = false;
      ApiClient.globalOnUnauthorized = () async {
        unauthorizedCalled = true;
      };

      final mockClient = MockClient(
        (_) async => http.Response(
          jsonEncode({'success': false, 'message': 'Token kedaluwarsa'}),
          401,
        ),
      );
      final repo = ApiHomeRepository(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000/api',
          client: mockClient,
        ),
      );
      final controller = HomeController(repository: repo);
      await controller.loadFavorites();

      expect(unauthorizedCalled, isTrue);
      expect(controller.roomState, HomeSectionState.error);
    });

    test('ignores stale responses', () async {
      final c1 = Completer<http.Response>();
      final c2 = Completer<http.Response>();
      var call = 0;

      final mockClient = MockClient((_) {
        call++;
        return call == 1 ? c1.future : c2.future;
      });
      final repo = ApiHomeRepository(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000/api',
          client: mockClient,
        ),
      );
      final controller = HomeController(repository: repo);

      final f1 = controller.loadFavorites();
      await Future<void>.delayed(Duration.zero);
      final f2 = controller.loadFavorites();
      await Future<void>.delayed(Duration.zero);

      c2.complete(http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'rooms': [_sampleFavRoomJson(id: 99, name: 'Room New')],
            'items': [],
          },
        }),
        200,
      ));
      await f2;

      c1.complete(http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'rooms': [_sampleFavRoomJson(id: 1, name: 'Room Old')],
            'items': [_sampleFavItemJson()],
          },
        }),
        200,
      ));
      await f1;

      expect(controller.rooms.single.room.name, 'Room New');
      expect(controller.itemState, HomeSectionState.empty);
    });
  });

  group('HomeScreen UI Rules & Navigation', () {
    testWidgets(
        'hides RankBadge and shows Pilihan titles when all counts are 0, and handles partial empty',
        (tester) async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'rooms': [_sampleFavRoomJson(bookingCount: 0)],
              'items': <Map<String, dynamic>>[],
            },
          }),
          200,
        );
      });
      final controller = HomeController(
        repository: ApiHomeRepository(
          apiClient: ApiClient(
            baseUrl: 'http://localhost:5000/api',
            client: mockClient,
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(home: HomeScreen(controller: controller)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ruangan Pilihan'), findsOneWidget);
      expect(find.text('Barang Pilihan'), findsOneWidget);
      expect(find.text('Top 3 Ruangan Favorit'), findsNothing);
      expect(find.text('Top 3 Barang Favorit'), findsNothing);
      expect(find.byType(RankBadge), findsNothing);
      expect(find.text('dieng 01'), findsOneWidget);
      expect(find.text('Belum ada barang aktif.'), findsOneWidget);
    });

    testWidgets(
        'shows RankBadge and Top 3 titles when counts > 0, and navigates to detail by id',
        (tester) async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/home/favorites') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'rooms': [_sampleFavRoomJson(id: 12, bookingCount: 4)],
                'items': [_sampleFavItemJson(id: 16, borrowCount: 2)],
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({'success': false, 'message': 'Not found'}),
          404,
        );
      });

      final controller = HomeController(
        repository: ApiHomeRepository(
          apiClient: ApiClient(
            baseUrl: 'http://localhost:5000/api',
            client: mockClient,
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(home: HomeScreen(controller: controller)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Top 3 Ruangan Favorit'), findsOneWidget);
      expect(find.text('Top 3 Barang Favorit'), findsOneWidget);
      expect(find.byType(RankBadge), findsNWidgets(2));

      // Tap room -> RoomDetailScreen
      await tester.tap(find.text('dieng 01'));
      await tester.pumpAndSettle();
      expect(find.byType(RoomDetailScreen), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // Tap item -> InventoryDetailScreen
      await tester.tap(find.text('Kursi Lipat'));
      await tester.pumpAndSettle();
      expect(find.byType(InventoryDetailScreen), findsOneWidget);
    });
  });
}
