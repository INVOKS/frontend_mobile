import 'package:flutter_test/flutter_test.dart';

import 'package:fe_mobile/features/room/models/room_recomendation.dart';
import 'package:fe_mobile/features/room/repositories/room_recomendation_service.dart';
import 'package:fe_mobile/features/room/viewmodels/room_recomendation_viewmodel.dart';

void main() {
  group('RoomRecommendation Tests', () {
    test('Service mengembalikan list rekomendasi sesuai jumlah peserta', () {
      final service = RoomRecommendationService();

      final result = service.recommend(
        participants: 30,
      );

      for (final item in result) {
        expect(item.room.name, isNotEmpty);
        expect(item.score, greaterThan(0));
      }
    });

    test('ViewModel memperbarui state recommendations dan hasSearched', () {
      final viewModel = RoomRecommendationViewModel();

      expect(viewModel.hasSearched, isFalse);
      expect(viewModel.recommendations, isEmpty);

      viewModel.findRecommendations(30);

      expect(viewModel.hasSearched, isTrue);
      expect(viewModel.recommendations, isA<List<RoomRecommendation>>());
    });
  });
}