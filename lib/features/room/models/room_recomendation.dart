
import 'room.dart';

class RoomRecommendation {
  final Room room;
  final String buildingName;
  final String floorName;
  final double score;

  const RoomRecommendation({
    required this.room,
    required this.buildingName,
    required this.floorName,
    required this.score,
  });
}
