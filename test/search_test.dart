import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fe_mobile/features/home/views/screens/homepage.dart';
import 'package:fe_mobile/features/inventory/views/screens/inventory_detail.dart';
import 'package:fe_mobile/features/room/views/screens/room_detail.dart';
import 'package:fe_mobile/features/search/models/search_result.dart';
import 'package:fe_mobile/features/search/repositories/search_repository.dart';
import 'package:fe_mobile/features/search/viewmodels/search_controller.dart';
import 'package:fe_mobile/features/search/views/screens/search_page.dart';

void main() {
  group('Search Feature Unit & Widget Tests', () {
    test('DummySearchRepository filters rooms and inventory by query and type',
        () async {
      final repo = DummySearchRepository();

      final allResults = await repo.search(query: '');
      expect(allResults, isNotEmpty);

      final roomResults = await repo.search(
        query: 'BNI',
        filter: SearchFilter.room,
      );
      expect(roomResults, isNotEmpty);
      expect(
        roomResults.every((r) => r.type == SearchResultType.room),
        isTrue,
      );

      final itemResults = await repo.search(
        query: 'Proyektor',
        filter: SearchFilter.inventory,
      );
      expect(itemResults.length, 1);
      expect(itemResults.first.type, SearchResultType.inventory);
      expect(itemResults.first.title, 'Proyektor');
    });

    test('InvoksSearchController updates results on query and filter changes',
        () async {
      final controller = InvoksSearchController();
      await controller.initialize();

      expect(controller.results, isNotEmpty);

      await controller.updateQuery('Sofa');
      expect(controller.results.length, 1);
      expect(controller.results.first.title, 'Sofa');

      await controller.updateFilter(SearchFilter.room);
      expect(controller.results, isEmpty);

      await controller.clearQuery();
      expect(controller.results, isNotEmpty);
      expect(
        controller.results.every((r) => r.type == SearchResultType.room),
        isTrue,
      );
    });

    testWidgets('Tapping search icon on HomeScreen opens SearchPage and navigates',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: HomeScreen()),
      );

      await tester.tap(find.byTooltip('Cari'));
      await tester.pumpAndSettle();

      expect(find.byType(SearchPage), findsOneWidget);
      expect(find.text('Cari ruangan atau barang...'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Proyektor');
      await tester.pumpAndSettle();

      expect(find.text('Proyektor'), findsWidgets);

      await tester.tap(find.text('Proyektor').last);
      await tester.pumpAndSettle();

      expect(find.byType(InventoryDetailScreen), findsOneWidget);
    });

    testWidgets('SearchPage opens RoomDetailScreen when tapping a room result',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: SearchPage()),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'BNI');
      await tester.pumpAndSettle();

      expect(find.textContaining('BNI • Ruang'), findsWidgets);

      await tester.tap(find.textContaining('BNI • Ruang').first);
      await tester.pumpAndSettle();

      expect(find.byType(RoomDetailScreen), findsOneWidget);
    });
  });
}
