
import 'package:flutter/foundation.dart';

import '../models/room_recomendation.dart';
import '../repositories/room_recomendation_service.dart';

class RoomRecommendationViewModel extends ChangeNotifier {
  final RoomRecommendationService _service =
      RoomRecommendationService();

  List<RoomRecommendation> _recommendations = [];

  List<RoomRecommendation> get recommendations =>
      List.unmodifiable(_recommendations);

  bool _hasSearched = false;

  bool get hasSearched => _hasSearched;

  void findRecommendations(int participants) {
    _recommendations = _service.recommend(
      participants: participants,
    );

    _hasSearched = true;
    notifyListeners();
  }
}
