import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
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
