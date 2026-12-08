import '../../room/models/room.dart';

class AiRoomRecommendation {
  final Room room;
  final String buildingName;
  final String floorName;
  final bool isBestMatch;
  final int rank;
  final String label;
  final List<String> reasons;
  final List<String> facilities;
  final String note;
  final String explanation;
  final String explanationSource;
  final String availabilityStatus;

  const AiRoomRecommendation({
    required this.room,
    required this.buildingName,
    this.floorName = '',
    this.isBestMatch = false,
    this.rank = 1,
    this.label = '',
    required this.reasons,
    required this.facilities,
    this.note = '',
    this.explanation = '',
    this.explanationSource = 'template',
    this.availabilityStatus = '',
  });

  bool get isTemplateExplanation => explanationSource == 'template';

  factory AiRoomRecommendation.fromJson(Map<String, dynamic> json) {
    final roomId = (json['roomId'] as num?)?.toInt() ?? 0;
    final rank = (json['rank'] as num?)?.toInt() ?? 1;
    final label = (json['label'] as String?)?.trim() ?? '';
    final isBestMatch =
        label.toLowerCase() == 'paling sesuai' || (label.isEmpty && rank == 1);

    final rawFacilities = json['facilities'];
    final facilities = <String>[];
    if (rawFacilities is List) {
      for (final f in rawFacilities) {
        final s = f?.toString().trim() ?? '';
        if (s.isNotEmpty) facilities.add(s);
      }
    }

    final rawReasons = json['reasons'];
    final reasons = <String>[];
    if (rawReasons is List) {
      for (final r in rawReasons) {
        final s = r?.toString().trim() ?? '';
        if (s.isNotEmpty) reasons.add(s);
      }
    }

    final buildingName = (json['buildingName'] as String?)?.trim() ?? '';
    final floorName = (json['floorName'] as String?)?.trim() ??
        (json['floor'] as String?)?.trim() ??
        '';
    final rawImageUrl = (json['imageUrl'] as String?)?.trim();
    final imageUrl =
        (rawImageUrl != null && rawImageUrl.isNotEmpty) ? rawImageUrl : null;

    final room = Room(
      id: roomId.toString(),
      backendId: roomId,
      roomCode: (json['roomCode'] as String?)?.trim(),
      name: (json['name'] as String?)?.trim() ?? '',
      floor: floorName,
      capacityMin: (json['capacityMin'] as num?)?.toInt() ?? 0,
      capacityMax: (json['capacityMax'] as num?)?.toInt() ?? 0,
      imageUrl: imageUrl,
      building: buildingName.isNotEmpty
          ? Building(id: 0, name: buildingName)
          : null,
    );

    return AiRoomRecommendation(
      room: room,
      buildingName: buildingName,
      floorName: floorName,
      isBestMatch: isBestMatch,
      rank: rank,
      label: label.isNotEmpty
          ? label
          : (isBestMatch ? 'Paling sesuai' : 'Alternatif'),
      reasons: reasons,
      facilities: facilities,
      note: (json['note'] as String?)?.trim() ?? '',
      explanation: (json['explanation'] as String?)?.trim() ?? '',
      explanationSource:
          (json['explanationSource'] as String?)?.trim() ?? 'template',
      availabilityStatus:
          (json['availabilityStatus'] as String?)?.trim() ?? '',
    );
  }
}
