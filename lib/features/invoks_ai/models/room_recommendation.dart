import '../../room/models/room.dart';

class AiRoomRecommendation {
  final Room room;
  final String buildingName;
  final String floorName;
  final bool isBestMatch;
  final List<String> reasons;
  final List<String> facilities;

  const AiRoomRecommendation({
    required this.room,
    required this.buildingName,
    required this.floorName,
    this.isBestMatch = false,
    required this.reasons,
    required this.facilities,
  });
}
