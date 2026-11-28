import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fe_mobile/features/invoks_ai/models/room_search_request.dart';
import 'package:fe_mobile/features/invoks_ai/repositories/invoks_ai_repository.dart';
import 'package:fe_mobile/features/invoks_ai/viewmodels/invoks_ai_controller.dart';
import 'package:fe_mobile/features/invoks_ai/views/screens/invoks_ai_page.dart';
import 'package:fe_mobile/features/home/views/screens/homepage.dart';
import 'package:fe_mobile/features/home/views/widgets/floating_ai_button.dart';

void main() {
  group('INVOKS AI Unit & Widget Tests', () {
    test('InvoksAiRepository returns filtered and sorted recommendations', () async {
      final repo = DummyInvoksAiRepository();
      final request = RoomSearchRequest(
        activityType: 'Seminar',
        participants: 25,
        date: DateTime.now().add(const Duration(days: 1)),
        startTime: const TimeOfDay(hour: 9, minute: 0),
        endTime: const TimeOfDay(hour: 11, minute: 0),
        needsItems: true,
      );

      final results = await repo.getRecommendations(request);

      expect(results, isNotEmpty);
      expect(results.first.isBestMatch, isTrue);
      expect(results.first.room.capacityMax, greaterThanOrEqualTo(25));
      expect(results.first.reasons, isNotEmpty);
    });

    test('InvoksAiController initial state has welcome and form message', () {
      final controller = InvoksAiController();

      expect(controller.messages.length, 2);
      expect(controller.messages.first.text, contains('Halo! Lagi cari ruangan?'));
      expect(controller.messages.last.type.name, 'roomSearchForm');
    });

    testWidgets('Homepage renders FloatingAiButton and navigates to INVOKS AI',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: const HomeScreen(),
          routes: {
            '/invoks-ai': (context) => const InvoksAiPage(),
          },
        ),
      );

      // Verify Floating AI Button is present
      expect(find.byType(FloatingAiButton), findsOneWidget);
      expect(find.text('Invoks AI'), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome), findsWidgets);

      // Tap on the AI button
      await tester.tap(find.byType(FloatingAiButton));
      await tester.pumpAndSettle();

      // Verify navigated to InvoksAiPage
      expect(find.byType(InvoksAiPage), findsOneWidget);
      expect(find.text('Asisten rekomendasi ruangan'), findsOneWidget);
      expect(find.text('Cari Ruangan yang Cocok'), findsOneWidget);
    });
  });
}
