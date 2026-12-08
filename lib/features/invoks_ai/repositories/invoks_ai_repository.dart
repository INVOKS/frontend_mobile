import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/services/dummy_data.dart';
import '../../room/models/room.dart';
import '../models/ai_chat_response.dart';
import '../models/room_recommendation.dart';
import '../models/room_search_request.dart';

abstract class InvoksAiRepository {
  Future<List<AiRoomRecommendation>> getRecommendations(
    RoomSearchRequest request,
  );

  Future<AiChatResponse> chatForm(RoomSearchRequest request);

  Future<AiChatResponse> chatText(
    String text, {
    AiDraftState? draft,
  });
}

class DummyInvoksAiRepository implements InvoksAiRepository {
  @override
  Future<List<AiRoomRecommendation>> getRecommendations(
    RoomSearchRequest request,
  ) async {
    // Simulasi delay response
    await Future.delayed(const Duration(milliseconds: 600));

    final participants = request.participants;
    final activity = request.activityType;

    // Ambil seluruh ruangan dari daftar gedung yang tersedia di data source
    final allRooms = <({Room room, String building, String floor})>[];

    for (final building in buildingNames) {
      final floors = roomsByFloor(building);
      for (final floorEntry in floors.entries) {
        final floor = floorEntry.key;
        for (final room in floorEntry.value) {
          allRooms.add((room: room, building: building, floor: floor));
        }
      }
    }

    // Filter ruangan yang kapasitas maksimumnya mencukupi peserta
    final qualified = allRooms.where((item) {
      return item.room.capacityMax >= participants;
    }).toList();

    if (qualified.isEmpty) {
      return [];
    }

    // Urutkan berdasarkan yang paling pas (fit) terhadap kapasitas
    // Ruangan yang kapasitas min <= participants <= max memiliki prioritas tertinggi
    qualified.sort((a, b) {
      final aDiff = (a.room.capacityMax - participants).abs();
      final bDiff = (b.room.capacityMax - participants).abs();
      return aDiff.compareTo(bDiff);
    });

    final results = <AiRoomRecommendation>[];

    // Ambil top 2-3 ruangan
    for (int i = 0; i < qualified.length && i < 3; i++) {
      final item = qualified[i];
      final isBest = (i == 0);

      final reasons = <String>[];
      if (item.room.capacityMin <= participants &&
          participants <= item.room.capacityMax) {
        reasons.add('Ideal untuk $participants peserta.');
      } else {
        reasons.add('Kapasitas fleksibel untuk kegiatan ini.');
      }

      reasons.add('Mendukung kegiatan $activity.');

      if (activity == 'Seminar' || activity == 'Sidang') {
        reasons.add('Dilengkapi proyektor dan sound system.');
      } else if (activity == 'Kuliah') {
        reasons.add('Dilengkapi papan tulis dan proyektor.');
      } else {
        reasons.add('Suasana kondusif dan meja rapat nyaman.');
      }

      if (!isBest && item.room.capacityMax > participants * 1.5) {
        reasons.insert(
          0,
          'Alternatif untuk kegiatan yang membutuhkan area lebih luas.',
        );
      }

      final facilities = <String>[
        'AC',
        'Proyektor',
        if (item.room.capacityMax >= 50) 'Sound System',
        if (activity == 'Kuliah') 'Whiteboard',
      ];

      results.add(
        AiRoomRecommendation(
          room: item.room,
          buildingName: item.building,
          floorName: item.floor,
          isBestMatch: isBest,
          reasons: reasons,
          facilities: facilities,
        ),
      );
    }

    return results;
  }

  @override
  Future<AiChatResponse> chatForm(RoomSearchRequest request) async {
    final recs = await getRecommendations(request);
    if (recs.isEmpty) {
      return const AiChatResponse(
        status: 'no_match',
        message:
            'Mohon maaf, belum ada ruangan yang sesuai dengan kriteria yang dicari.',
      );
    }
    return AiChatResponse(
      status: 'ok',
      recommendations: recs,
    );
  }

  @override
  Future<AiChatResponse> chatText(
    String text, {
    AiDraftState? draft,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return const AiChatResponse(
      status: 'ai_unavailable',
      message:
          'Silakan gunakan formulir pencarian ruangan untuk mendapatkan rekomendasi.',
    );
  }
}

class ApiInvoksAiRepository implements InvoksAiRepository {
  ApiInvoksAiRepository({
    ApiClient? apiClient,
    this.requestTimeout = const Duration(seconds: 45),
  }) : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;
  final Duration requestTimeout;

  @override
  Future<List<AiRoomRecommendation>> getRecommendations(
    RoomSearchRequest request,
  ) async {
    final response = await chatForm(request);
    return response.recommendations;
  }

  @override
  Future<AiChatResponse> chatForm(RoomSearchRequest request) async {
    final payload = <String, dynamic>{
      'mode': 'form',
      'activityType': request.activityType.toLowerCase(),
      'participantCount': request.participants,
      'date': _formatDate(request.date),
      'startTime': _formatTime(request.startTime),
      'endTime': _formatTime(request.endTime),
    };

    final data = await _apiClient.post(
      '/ai/chat',
      body: payload,
      timeout: requestTimeout,
    );

    if (data is! Map<String, dynamic>) {
      throw const ApiException('Format respons asisten AI tidak valid.');
    }
    return AiChatResponse.fromJson(data);
  }

  @override
  Future<AiChatResponse> chatText(
    String text, {
    AiDraftState? draft,
  }) async {
    final payload = <String, dynamic>{
      'mode': 'text',
      'text': text.trim(),
      if (draft != null) 'draft': draft.toJson(),
    };

    final data = await _apiClient.post(
      '/ai/chat',
      body: payload,
      timeout: requestTimeout,
    );

    if (data is! Map<String, dynamic>) {
      throw const ApiException('Format respons asisten AI tidak valid.');
    }
    return AiChatResponse.fromJson(data);
  }

  static String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String _formatTime(TimeOfDay time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
