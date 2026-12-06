import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fe_mobile/features/home/views/screens/homepage.dart';
import 'package:fe_mobile/features/inventory/views/screens/inventory_detail.dart';
import 'package:fe_mobile/features/room/views/screens/room_detail.dart';
import 'package:fe_mobile/features/search/models/search_result.dart';
import 'package:fe_mobile/features/search/repositories/search_repository.dart';
import 'package:fe_mobile/features/search/viewmodels/search_controller.dart';
import 'package:fe_mobile/features/search/views/screens/search_page.dart';
import 'package:fe_mobile/features/search/views/widgets/search_item_card.dart';
import 'package:fe_mobile/features/search/views/widgets/search_room_card.dart';

void main() {
  group('Search Feature Unit & Widget Tests', () {
    test('DummySearchRepository returns empty on empty query and filters results',
        () async {
      final repo = DummySearchRepository();

      final initialResults = await repo.search(query: '');
      expect(initialResults, isEmpty);

      final roomResults = await repo.search(query: 'Ruang B0');
      expect(roomResults, isNotEmpty);
      expect(
        roomResults.every((r) => r.type == SearchResultType.room),
        isTrue,
      );

      final itemResults = await repo.search(query: 'Proyektor');
      expect(itemResults.length, 1);
      expect(itemResults.first.type, SearchResultType.inventory);
      expect(itemResults.first.title, 'Proyektor');
    });

    test('InvoksSearchController updates results and clears properly', () async {
      final controller = InvoksSearchController();
      expect(controller.hasQuery, isFalse);
      expect(controller.results, isEmpty);

      await controller.updateQuery('Proyektor');
      expect(controller.hasQuery, isTrue);
      expect(controller.results.length, 1);
      expect(controller.results.first.title, 'Proyektor');

      await controller.clearQuery();
      expect(controller.hasQuery, isFalse);
      expect(controller.results, isEmpty);
    });

    testWidgets(
        'SearchPage shows initial prompt, item grid result, and opens InventoryDetailScreen',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: HomeScreen()),
      );

      await tester.tap(find.byTooltip('Cari'));
      await tester.pumpAndSettle();

      expect(find.byType(SearchPage), findsOneWidget);
      expect(
        find.text('Barang/ruangan yang Anda cari\nakan muncul disini'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField), 'Proyektor');
      await tester.pumpAndSettle();

      expect(find.text('1 hasil'), findsOneWidget);
      expect(find.byType(SearchItemCard), findsOneWidget);
      expect(find.text('Proyektor'), findsWidgets);

      await tester.tap(find.byType(SearchItemCard));
      await tester.pumpAndSettle();

      expect(find.byType(InventoryDetailScreen), findsOneWidget);
    });

    testWidgets(
        'SearchPage shows room card results and opens RoomDetailScreen',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: SearchPage()),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Ruang B0');
      await tester.pumpAndSettle();

      expect(find.textContaining('hasil'), findsOneWidget);
      expect(find.byType(SearchRoomCard), findsWidgets);

      await tester.tap(find.byType(SearchRoomCard).first);
      await tester.pumpAndSettle();

      expect(find.byType(RoomDetailScreen), findsOneWidget);
    });
  });
}
