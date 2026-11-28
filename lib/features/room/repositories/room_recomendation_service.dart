import '../../../data/services/dummy_data.dart';
import '../models/room_recomendation.dart';

class RoomRecommendationService {
  List<RoomRecommendation> recommend({
    required int participants,
  }) {
    if (participants <= 0) {
      return [];
    }

    final results = <RoomRecommendation>[];

    // Ambil seluruh gedung dari data INVOKS.
    for (final building in buildingNames) {
      final roomsMap = roomsByFloor(building);

      // Ambil seluruh lantai pada gedung.
      for (final entry in roomsMap.entries) {
        final floor = entry.key;
        final rooms = entry.value;

        for (final room in rooms) {
          // Kapasitas maksimum harus mencukupi.
          if (room.capacityMax < participants) {
            continue;
          }

          // Skor lebih tinggi jika kapasitas
          // mendekati jumlah peserta.
          final score =
              participants / room.capacityMax;

          results.add(
            RoomRecommendation(
              room: room,
              buildingName: building,
              floorName: floor,
              score: score,
            ),
          );
        }
      }
    }

    // Urutkan dari skor tertinggi.
    results.sort((a, b) {
      final comparison = b.score.compareTo(a.score);

      if (comparison != 0) {
        return comparison;
      }

      return a.room.name.compareTo(b.room.name);
    });

    return results;
  }
}
