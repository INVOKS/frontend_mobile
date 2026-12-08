import 'room_recommendation.dart';

class AiDraftState {
  final int? participantCount;
  final String? date;
  final String? startTime;
  final String? endTime;
  final String? activityType;
  final List<String> facilities;

  const AiDraftState({
    this.participantCount,
    this.date,
    this.startTime,
    this.endTime,
    this.activityType,
    this.facilities = const [],
  });

  factory AiDraftState.fromJson(Map<String, dynamic> json) {
    final rawFacilities = json['facilities'];
    final facilities = <String>[];
    if (rawFacilities is List) {
      for (final f in rawFacilities) {
        final s = f?.toString().trim() ?? '';
        if (s.isNotEmpty) facilities.add(s);
      }
    }

    return AiDraftState(
      participantCount: (json['participantCount'] as num?)?.toInt(),
      date: (json['date'] as String?)?.trim(),
      startTime: (json['startTime'] as String?)?.trim(),
      endTime: (json['endTime'] as String?)?.trim(),
      activityType: (json['activityType'] as String?)?.trim(),
      facilities: facilities,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'participantCount': participantCount,
      'date': date,
      'startTime': startTime,
      'endTime': endTime,
      'activityType': activityType,
      'facilities': facilities,
    };
  }
}

class AiUnderstoodParameters {
  final int? participantCount;
  final String? date;
  final String? startTime;
  final String? endTime;
  final String? activityType;
  final List<String> facilities;

  const AiUnderstoodParameters({
    this.participantCount,
    this.date,
    this.startTime,
    this.endTime,
    this.activityType,
    this.facilities = const [],
  });

  factory AiUnderstoodParameters.fromJson(Map<String, dynamic> json) {
    final rawFacilities = json['facilities'];
    final facilities = <String>[];
    if (rawFacilities is List) {
      for (final f in rawFacilities) {
        final s = f?.toString().trim() ?? '';
        if (s.isNotEmpty) facilities.add(s);
      }
    }

    return AiUnderstoodParameters(
      participantCount: (json['participantCount'] as num?)?.toInt(),
      date: (json['date'] as String?)?.trim(),
      startTime: (json['startTime'] as String?)?.trim(),
      endTime: (json['endTime'] as String?)?.trim(),
      activityType: (json['activityType'] as String?)?.trim(),
      facilities: facilities,
    );
  }
}

class AiChatResponse {
  final String status;
  final List<String> slots;
  final List<AiRoomRecommendation> recommendations;
  final String? message;
  final List<String> missing;
  final AiDraftState? draft;
  final AiUnderstoodParameters? understood;

  const AiChatResponse({
    required this.status,
    this.slots = const [],
    this.recommendations = const [],
    this.message,
    this.missing = const [],
    this.draft,
    this.understood,
  });

  factory AiChatResponse.fromJson(Map<String, dynamic> json) {
    final status = (json['status'] as String?)?.trim() ?? 'ok';

    final rawSlots = json['slots'];
    final slots = <String>[];
    if (rawSlots is List) {
      for (final s in rawSlots) {
        final val = s?.toString().trim() ?? '';
        if (val.isNotEmpty) slots.add(val);
      }
    }

    final rawRecs = json['recommendations'];
    final recommendations = <AiRoomRecommendation>[];
    if (rawRecs is List) {
      for (final item in rawRecs) {
        if (item is Map<String, dynamic>) {
          recommendations.add(AiRoomRecommendation.fromJson(item));
        }
      }
    }

    final rawMissing = json['missing'];
    final missing = <String>[];
    if (rawMissing is List) {
      for (final m in rawMissing) {
        final val = m?.toString().trim() ?? '';
        if (val.isNotEmpty) missing.add(val);
      }
    }

    final rawDraft = json['draft'];
    final draft = rawDraft is Map<String, dynamic>
        ? AiDraftState.fromJson(rawDraft)
        : null;

    final rawUnderstood = json['understood'];
    final understood = rawUnderstood is Map<String, dynamic>
        ? AiUnderstoodParameters.fromJson(rawUnderstood)
        : null;

    return AiChatResponse(
      status: status,
      slots: slots,
      recommendations: recommendations,
      message: (json['message'] as String?)?.trim(),
      missing: missing,
      draft: draft,
      understood: understood,
    );
  }
}
