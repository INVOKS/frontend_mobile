import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart' hide SearchController;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fe_mobile/core/network/api_client.dart';
import 'package:fe_mobile/core/network/api_exception.dart';
import 'package:fe_mobile/features/home/views/screens/homepage.dart';
import 'package:fe_mobile/features/inventory/views/screens/inventory_detail.dart';
import 'package:fe_mobile/features/room/views/screens/room_detail.dart';
import 'package:fe_mobile/features/search/models/search_result.dart';
import 'package:fe_mobile/features/search/repositories/search_repository.dart';
import 'package:fe_mobile/features/search/viewmodels/search_controller.dart';
import 'package:fe_mobile/features/search/views/screens/search_page.dart';
import 'package:fe_mobile/features/search/views/widgets/search_result_tile.dart';

import 'fixtures/dummy_repositories.dart';

Map<String, dynamic> _sampleRoomJson({
  Map<String, dynamic>? building = const {
    'id': 3,
    'name': 'Dieng',
    'code': 'DNG',
    'isActive': true,
  },
  String? imageUrl = 'https://res.cloudinary.com/demo/image/upload/x.jpg',
}) =>
    {
      'id': 12,
      'buildingId': 3,
      'roomCode': 'DIENG-01',
      'name': 'dieng 01',
      'floor': '1',
      'capacityMin': 18,
      'capacityMax': 18,
      'description': 'Ruang kuliah',
      'imageUrl': imageUrl,
      'status': 'available',
      'isActive': true,
      'building': building,
      'roomFacilities': [
        {
          'id': 4,
          'quantity': 1,
          'facility': {'id': 2, 'name': 'kursi'},
        },
      ],
    };

Map<String, dynamic> _sampleItemJson({
  Map<String, dynamic>? category = const {
    'id': 2,
    'name': 'Furnitur',
    'slug': 'furnitur',
  },
  String? imageUrl = 'https://res.cloudinary.com/demo/image/upload/y.png',
}) =>
    {
      'id': 16,
      'categoryId': 2,
      'name': 'Kursi Lipat',
      'description': 'Kursi lipat acara',
      'specifications': {'bahan': 'besi'},
      'imageUrl': imageUrl,
      'isActive': true,
      'category': category,
      'totalUnits': 3,
      'availableUnits': 3,
    };

class _ControlledSearchRepository implements SearchRepository {
  final List<String> recordedQueries = [];
  final Map<String, Completer<SearchOutcome>> completers = {};

  @override
  Future<SearchOutcome> search({
    required String query,
    SearchFilter filter = SearchFilter.all,
  }) {
    recordedQueries.add(query);
    final completer = Completer<SearchOutcome>();
    completers[query] = completer;
    return completer.future;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SearchResult JSON Parsing', () {
    test('fromRoomJson parses full payload and nullable fields safely', () {
      final full = SearchResult.fromRoomJson(_sampleRoomJson());
      expect(full.type, SearchResultType.room);
      expect(full.id, 12);
      expect(full.title, 'dieng 01');
      expect(full.subtitle, 'Dieng • Lantai 1');
      expect(full.imageUrl, 'https://res.cloudinary.com/demo/image/upload/x.jpg');
      expect(full.status, 'available');
      expect(full.capacityMin, 18);
      expect(full.capacityMax, 18);

      final nullable = SearchResult.fromRoomJson(
        _sampleRoomJson(building: null, imageUrl: null),
      );
      expect(nullable.subtitle, 'Lantai 1');
      expect(nullable.imageUrl, isNull);
    });

    test('fromItemJson parses full payload and nullable fields safely', () {
      final full = SearchResult.fromItemJson(_sampleItemJson());
      expect(full.type, SearchResultType.item);
      expect(full.id, 16);
      expect(full.title, 'Kursi Lipat');
      expect(full.subtitle, 'Furnitur');
      expect(full.imageUrl, 'https://res.cloudinary.com/demo/image/upload/y.png');
      expect(full.availableUnits, 3);
      expect(full.totalUnits, 3);

      final nullable = SearchResult.fromItemJson(
        _sampleItemJson(category: null, imageUrl: null),
      );
      expect(nullable.subtitle, 'Barang');
      expect(nullable.imageUrl, isNull);
    });
  });

  group('ApiClient & ApiSearchRepository', () {
    test('sends Authorization header and properly encodes query parameters',
        () async {
      SharedPreferences.setMockInitialValues({'invoks_token': 'jwt-secret-123'});

      Uri? capturedUri;
      String? capturedAuth;

      final mockHttp = MockClient((request) async {
        capturedUri = request.url;
        capturedAuth = request.headers['Authorization'];
        return http.Response(
          jsonEncode({'success': true, 'message': 'OK', 'data': []}),
          200,
        );
      });

      final client = ApiClient(
        client: mockHttp,
        baseUrl: 'http://10.0.2.2:5000/api',
      );
      await client.get('/rooms', queryParameters: {'q': 'lab a'});

      expect(capturedAuth, 'Bearer jwt-secret-123');
      expect(capturedUri?.path, '/api/rooms');
      expect(capturedUri?.queryParameters['q'], 'lab a');
      expect(
        capturedUri.toString(),
        anyOf(
          contains('q=lab%20a'),
          contains('q=lab+a'),
        ),
      );
    });

    test('both endpoints succeed -> combines rooms and items', () async {
      final mockHttp = MockClient((request) async {
        if (request.url.path.endsWith('/rooms')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': [_sampleRoomJson()],
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': [_sampleItemJson()],
          }),
          200,
        );
      });

      final repo = ApiSearchRepository(
        apiClient: ApiClient(client: mockHttp, baseUrl: 'http://localhost:5000/api'),
      );
      final outcome = await repo.search(query: 'dieng');

      expect(outcome.rooms.length, 1);
      expect(outcome.items.length, 1);
      expect(outcome.roomsError, isNull);
      expect(outcome.itemsError, isNull);
      expect(outcome.hasPartialError, isFalse);
    });

    test('one endpoint fails -> keeps other results and sets error', () async {
      final mockHttp = MockClient((request) async {
        if (request.url.path.endsWith('/rooms')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': [_sampleRoomJson()],
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({'success': false, 'message': 'Server error barang'}),
          500,
        );
      });

      final repo = ApiSearchRepository(
        apiClient: ApiClient(client: mockHttp, baseUrl: 'http://localhost:5000/api'),
      );
      final outcome = await repo.search(query: 'dieng');

      expect(outcome.rooms.length, 1);
      expect(outcome.items, isEmpty);
      expect(outcome.roomsError, isNull);
      expect(outcome.itemsError, 'Server error barang');
      expect(outcome.hasPartialError, isTrue);
    });

    test('both endpoints fail -> throws ApiException', () async {
      final mockHttp = MockClient((_) async {
        return http.Response(
          jsonEncode({'success': false, 'message': 'Token kedaluwarsa'}),
          401,
        );
      });

      final repo = ApiSearchRepository(
        apiClient: ApiClient(client: mockHttp, baseUrl: 'http://localhost:5000/api'),
      );

      await expectLater(
        repo.search(query: 'dieng'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue),
        ),
      );
    });
  });

  group('InvoksSearchController Debounce, Min Length & Stale Response', () {
    testWidgets('debounces rapid typing and ignores < 2 chars', (tester) async {
      final repo = _ControlledSearchRepository();
      final controller = InvoksSearchController(repository: repo);
      addTearDown(controller.dispose);

      // Kurang dari 2 karakter -> tetap idle, tidak memanggil repo
      controller.updateQuery('a');
      await tester.pump(const Duration(milliseconds: 500));
      expect(repo.recordedQueries, isEmpty);
      expect(controller.state, SearchState.idle);

      // Ketikan cepat beruntun -> hanya 1 panggilan setelah 400ms
      controller.updateQuery('la');
      await tester.pump(const Duration(milliseconds: 150));
      controller.updateQuery('lab');
      await tester.pump(const Duration(milliseconds: 150));
      controller.updateQuery('lab k');
      await tester.pump(const Duration(milliseconds: 350));
      expect(repo.recordedQueries, isEmpty);

      await tester.pump(const Duration(milliseconds: 100));
      expect(repo.recordedQueries, ['lab k']);

      repo.completers['lab k']!.complete(
        SearchOutcome(
          rooms: [SearchResult.fromRoomJson(_sampleRoomJson())],
          items: const [],
        ),
      );
      await tester.pump();
      expect(controller.state, SearchState.success);
      expect(controller.rooms.length, 1);
    });

    testWidgets('ignores stale response when newer query finishes first',
        (tester) async {
      final repo = _ControlledSearchRepository();
      final controller = InvoksSearchController(repository: repo);
      addTearDown(controller.dispose);

      controller.updateQuery('di');
      await tester.pump(const Duration(milliseconds: 450));
      expect(repo.recordedQueries, ['di']);

      controller.updateQuery('kursi');
      await tester.pump(const Duration(milliseconds: 450));
      expect(repo.recordedQueries, ['di', 'kursi']);

      // Respons baru ('kursi') selesai lebih dulu
      repo.completers['kursi']!.complete(
        SearchOutcome(
          rooms: const [],
          items: [SearchResult.fromItemJson(_sampleItemJson())],
        ),
      );
      await tester.pump();
      expect(controller.items.length, 1);
      expect(controller.items.first.title, 'Kursi Lipat');

      // Respons lama ('di') selesai belakangan -> wajib diabaikan
      repo.completers['di']!.complete(
        SearchOutcome(
          rooms: [SearchResult.fromRoomJson(_sampleRoomJson())],
          items: const [],
        ),
      );
      await tester.pump();
      expect(controller.rooms, isEmpty);
      expect(controller.items.length, 1);
      expect(controller.items.first.title, 'Kursi Lipat');
    });
  });

  group('DummySearchRepository & SearchPage Widget Tests', () {
    test('DummySearchRepository filters rooms and inventory by query and type',
        () async {
      final repo = DummySearchRepository();

      final allResults = await repo.search(query: '');
      expect(allResults.all, isNotEmpty);

      final roomResults = await repo.search(
        query: 'BNI',
        filter: SearchFilter.room,
      );
      expect(roomResults.rooms, isNotEmpty);
      expect(roomResults.items, isEmpty);

      final itemResults = await repo.search(
        query: 'Proyektor',
        filter: SearchFilter.inventory,
      );
      expect(itemResults.items.length, 1);
      expect(itemResults.items.first.type, SearchResultType.item);
      expect(itemResults.items.first.title, 'Proyektor');
    });

    testWidgets('Tapping search icon on HomeScreen opens SearchPage',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: HomeScreen()),
      );

      await tester.tap(find.byTooltip('Cari'));
      await tester.pumpAndSettle();

      expect(find.byType(SearchPage), findsOneWidget);
      expect(find.text('Cari ruangan atau barang...'), findsOneWidget);
    });

    testWidgets('SearchPage with DummySearchRepository navigates to details',
        (tester) async {
      final controller = InvoksSearchController(
        repository: DummySearchRepository(),
        debounceDuration: Duration.zero,
      );
      await tester.pumpWidget(
        MaterialApp(home: SearchPage(controller: controller)),
      );

      await tester.enterText(find.byType(TextField), 'Proyektor');
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(find.text('Barang'), findsWidgets);
      expect(find.byType(SearchResultTile), findsOneWidget);

      await tester.tap(find.byType(SearchResultTile).first);
      await tester.pumpAndSettle();

      expect(find.byType(InventoryDetailScreen), findsOneWidget);
    });

    testWidgets('SearchPage with DummySearchRepository navigates to room detail',
        (tester) async {
      final controller = InvoksSearchController(
        repository: DummySearchRepository(),
        debounceDuration: Duration.zero,
      );
      await tester.pumpWidget(
        MaterialApp(home: SearchPage(controller: controller)),
      );

      await tester.enterText(find.byType(TextField), 'BNI');
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(find.text('Ruangan'), findsWidgets);
      await tester.tap(find.textContaining('BNI • Ruang').first);
      await tester.pumpAndSettle();

      expect(find.byType(RoomDetailScreen), findsOneWidget);
    });
  });
}
