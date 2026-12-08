import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../models/ai_chat_response.dart';
import '../models/ai_message.dart';
import '../models/room_recommendation.dart';
import '../models/room_search_request.dart';
import '../repositories/invoks_ai_repository.dart';

class InvoksAiController extends ChangeNotifier {
  final InvoksAiRepository repository;

  InvoksAiController({InvoksAiRepository? repository})
      : repository = repository ?? ApiInvoksAiRepository() {
    _initWelcome();
  }

  final List<AiMessage> _messages = [];
  List<AiMessage> get messages => List.unmodifiable(_messages);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isTextInputDisabled = false;
  bool get isTextInputDisabled => _isTextInputDisabled;

  bool _disposed = false;
  int _requestSeq = 0;

  RoomSearchRequest? _lastRequest;
  RoomSearchRequest? get lastRequest => _lastRequest;

  AiDraftState? _currentDraft;
  AiDraftState? get currentDraft => _currentDraft;

  List<AiRoomRecommendation> _lastRecommendations = [];
  List<AiRoomRecommendation> get lastRecommendations => _lastRecommendations;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _initWelcome() {
    _messages.add(
      AiMessage(
        id: 'msg-welcome',
        sender: AiSender.assistant,
        text: 'Halo! Lagi cari ruangan? 👋\n\n'
            'Aku bantu carikan ruangan yang sesuai kegiatan, jumlah peserta, dan jadwalmu.',
        timestamp: DateTime.now(),
      ),
    );

    _messages.add(
      AiMessage(
        id: 'msg-form',
        sender: AiSender.assistant,
        text: '',
        type: AiMessageType.roomSearchForm,
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<void> submitSearchRequest(RoomSearchRequest request) async {
    if (_disposed || _isLoading) return;
    final seq = ++_requestSeq;
    _lastRequest = request;

    final dateStr =
        '${request.date.day} ${_monthName(request.date.month)} ${request.date.year}';
    final startStr =
        '${request.startTime.hour.toString().padLeft(2, '0')}.${request.startTime.minute.toString().padLeft(2, '0')}';
    final endStr =
        '${request.endTime.hour.toString().padLeft(2, '0')}.${request.endTime.minute.toString().padLeft(2, '0')}';

    final userSummary =
        'Aku butuh ruangan untuk ${request.activityType.toLowerCase()} ${request.participants} orang. '
        'Tanggal $dateStr, pukul $startStr–$endStr.'
        '${request.needsItems ? '\nMembutuhkan barang inventaris tambahan.' : ''}';

    _messages.add(
      AiMessage(
        id: 'user-${DateTime.now().millisecondsSinceEpoch}',
        sender: AiSender.user,
        text: userSummary,
        timestamp: DateTime.now(),
      ),
    );

    _isLoading = true;
    _safeNotify();

    try {
      final response = await repository.chatForm(request);
      if (_disposed || seq != _requestSeq) return;
      _handleChatResponse(response, needsItems: request.needsItems);
    } catch (e) {
      if (_disposed || seq != _requestSeq) return;
      _handleError(e);
    } finally {
      if (!_disposed && seq == _requestSeq) {
        _isLoading = false;
        _safeNotify();
      }
    }
  }

  void showSearchFormAgain() {
    if (_disposed) return;
    _messages.add(
      AiMessage(
        id: 'msg-form-${DateTime.now().millisecondsSinceEpoch}',
        sender: AiSender.assistant,
        text: '',
        type: AiMessageType.roomSearchForm,
        timestamp: DateTime.now(),
      ),
    );
    _safeNotify();
  }

  Future<void> sendUserMessage(String text) async {
    final trimmed = text.trim();
    if (_disposed || _isLoading || _isTextInputDisabled || trimmed.isEmpty) {
      return;
    }
    final seq = ++_requestSeq;

    _messages.add(
      AiMessage(
        id: 'user-${DateTime.now().millisecondsSinceEpoch}',
        sender: AiSender.user,
        text: trimmed,
        timestamp: DateTime.now(),
      ),
    );

    _isLoading = true;
    _safeNotify();

    try {
      final response = await repository.chatText(
        trimmed,
        draft: _currentDraft,
      );
      if (_disposed || seq != _requestSeq) return;
      _handleChatResponse(response);
    } catch (e) {
      if (_disposed || seq != _requestSeq) return;
      _handleError(e);
    } finally {
      if (!_disposed && seq == _requestSeq) {
        _isLoading = false;
        _safeNotify();
      }
    }
  }

  void _handleChatResponse(
    AiChatResponse response, {
    bool needsItems = false,
  }) {
    final now = DateTime.now();
    final ts = now.millisecondsSinceEpoch;

    switch (response.status) {
      case 'ok':
        _currentDraft = null;
        _lastRecommendations = response.recommendations;

        if (response.recommendations.isEmpty) {
          _messages.add(
            AiMessage(
              id: 'ai-$ts',
              sender: AiSender.assistant,
              text:
                  'Mohon maaf, belum ada ruangan yang sesuai dengan kriteria yang dicari.\n\n'
                  'Kamu bisa coba menyesuaikan tanggal, jam, atau jumlah peserta.',
              timestamp: now,
            ),
          );
          return;
        }

        var assistantMsg = 'Ini ruangan yang cocok buatmu.';
        if (needsItems) {
          assistantMsg +=
              '\n\nCatatan: Kebutuhan barang inventaris tambahan dapat diajukan lebih lanjut melalui fitur Peminjaman Barang INVOKS.';
        }

        _messages.add(
          AiMessage(
            id: 'ai-text-$ts',
            sender: AiSender.assistant,
            text: assistantMsg,
            timestamp: now,
          ),
        );

        _messages.add(
          AiMessage(
            id: 'ai-result-$ts',
            sender: AiSender.assistant,
            text: '',
            type: AiMessageType.roomRecommendationResult,
            timestamp: now,
            data: response.recommendations,
          ),
        );

      case 'no_match':
        _currentDraft = null;
        final msg = (response.message != null && response.message!.isNotEmpty)
            ? response.message!
            : 'Mohon maaf, belum ada ruangan yang sesuai dengan kriteria yang dicari.';
        _messages.add(
          AiMessage(
            id: 'ai-$ts',
            sender: AiSender.assistant,
            text: msg,
            timestamp: now,
          ),
        );

      case 'need_more_info':
        _currentDraft = response.draft;
        final msg = (response.message != null && response.message!.isNotEmpty)
            ? response.message!
            : 'Mohon lengkapi informasi tanggal, jam, atau jumlah peserta.';
        _messages.add(
          AiMessage(
            id: 'ai-$ts',
            sender: AiSender.assistant,
            text: msg,
            timestamp: now,
          ),
        );

      case 'ai_unavailable':
        final msg = (response.message != null && response.message!.isNotEmpty)
            ? response.message!
            : 'Layanan asisten AI sedang tidak tersedia. Silakan gunakan formulir manual untuk mencari rekomendasi ruangan.';
        _messages.add(
          AiMessage(
            id: 'ai-$ts',
            sender: AiSender.assistant,
            text: msg,
            timestamp: now,
          ),
        );

      default:
        final msg = (response.message != null && response.message!.isNotEmpty)
            ? response.message!
            : 'Respons asisten AI tidak dikenali.';
        _messages.add(
          AiMessage(
            id: 'ai-$ts',
            sender: AiSender.assistant,
            text: msg,
            timestamp: now,
          ),
        );
    }
  }

  void _handleError(Object error) {
    if (error is ApiException && error.statusCode == 429) {
      _isTextInputDisabled = true;
    }

    _messages.add(
      AiMessage(
        id: 'ai-err-${DateTime.now().millisecondsSinceEpoch}',
        sender: AiSender.assistant,
        text: _extractErrorMessage(error),
        timestamp: DateTime.now(),
      ),
    );
  }

  static String _extractErrorMessage(Object error) {
    if (error is ApiException) {
      final errors = error.errors;
      if (errors != null && errors.isNotEmpty) {
        for (final value in errors.values) {
          if (value is String && value.trim().isNotEmpty) {
            return value.trim();
          }
          if (value is List && value.isNotEmpty) {
            final first = value.first?.toString().trim() ?? '';
            if (first.isNotEmpty) return first;
          }
        }
      }
      if (error.message.trim().isNotEmpty) {
        return error.message.trim();
      }
    }
    return 'Terjadi kendala saat mencari rekomendasi ruangan. Silakan coba sesaat lagi.';
  }

  static String _monthName(int month) {
    const months = [
      '',
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember'
    ];
    if (month >= 1 && month <= 12) return months[month];
    return '';
  }
}
