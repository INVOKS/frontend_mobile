import 'package:flutter/material.dart';

class RoomSearchRequest {
  final String activityType; // Seminar, Kuliah, Rapat, Sidang
  final int participants;
  final DateTime date;
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final bool needsItems;

  const RoomSearchRequest({
    required this.activityType,
    required this.participants,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.needsItems,
  });

  RoomSearchRequest copyWith({
    String? activityType,
    int? participants,
    DateTime? date,
    TimeOfDay? startTime,
    TimeOfDay? endTime,
    bool? needsItems,
  }) {
    return RoomSearchRequest(
      activityType: activityType ?? this.activityType,
      participants: participants ?? this.participants,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      needsItems: needsItems ?? this.needsItems,
    );
  }
}
