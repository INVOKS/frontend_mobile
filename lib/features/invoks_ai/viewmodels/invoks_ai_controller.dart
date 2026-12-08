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

  AiUnderstoodParameters? _lastUnderstood;
  AiUnderstoodParameters? get lastUnderstood => _lastUnderstood;

  String? _lastUserText;
  List<String> _lastMissing = const [];
  List<String> get missingFields => List.unmodifiable(_lastMissing);

  List<AiRoomRecommendation> _lastRecommendations = [];
  List<AiRoomRecommendation> get lastRecommendations => _lastRecommendations;

  List<String> get suggestionChips {
    if (_isLoading || _isTextInputDisabled) return const [];

    final hasUserMsg = _messages.any((m) => m.isUser);
    if (!hasUserMsg) {
      return const [
        'Rapat 20 orang besok jam 09:00 sampai 11:00 butuh proyektor',
        'Rapat 15 orang hari lusa jam 10:00-12:00',
        'Seminar 50 orang hari ini jam 13:00-15:00',
        'Sidang 10 orang besok jam 10:00 sampai 12:00',
      ];
    }

    if (_lastMissing.isNotEmpty) {
      final chips = <String>[];
      if (_lastMissing.contains('date')) {
        chips.addAll(const ['Hari ini', 'Besok', 'Hari lusa']);
      }
      if (_lastMissing.contains('startTime') ||
          _lastMissing.contains('endTime')) {
        chips.addAll(const ['09:00-11:00', '13:00-15:00']);
      }
      if (_lastMissing.contains('participantCount')) {
        chips.addAll(const ['10 orang', '20 orang', '50 orang']);
      }
      final d = _currentDraft;
      if (d != null &&
          (d.participantCount != null ||
              d.date != null ||
              d.startTime != null ||
              d.endTime != null)) {
        chips.add('Ulang');
      }
      return chips;
    }

    return const [];
  }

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
        initialFormRequest: _buildPrefillRequest(),
      ),
    );
    _safeNotify();
  }

  Future<void> retryLastTextMessage([String? overrideText]) async {
    final target = (overrideText ?? _lastUserText)?.trim();
    if (target == null || target.isEmpty) return;
    await sendUserMessage(target, isRetry: true);
  }

  Future<void> sendUserMessage(String text, {bool isRetry = false}) async {
    final trimmed = text.trim();
    if (_disposed || _isLoading || _isTextInputDisabled || trimmed.isEmpty) {
      return;
    }
    final seq = ++_requestSeq;
    _lastUserText = trimmed;

    if (!isRetry) {
      _messages.add(
        AiMessage(
          id: 'user-${DateTime.now().millisecondsSinceEpoch}',
          sender: AiSender.user,
          text: trimmed,
          timestamp: DateTime.now(),
        ),
      );
    }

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
        _lastMissing = const [];
        _lastUnderstood = response.understood;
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
              showFormAction: true,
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
            searchSummary: _buildSearchSummary(response),
          ),
        );

      case 'no_match':
        if (response.draft != null) {
          _currentDraft = response.draft;
        }
        _lastUnderstood = response.understood;
        _lastMissing = const [];
        final msg = (response.message != null && response.message!.isNotEmpty)
            ? response.message!
            : 'Mohon maaf, belum ada ruangan yang sesuai dengan kriteria yang dicari.';
        _messages.add(
          AiMessage(
            id: 'ai-$ts',
            sender: AiSender.assistant,
            text: msg,
            timestamp: now,
            showFormAction: true,
          ),
        );

      case 'need_more_info':
        _currentDraft = response.draft;
        _lastMissing = response.missing;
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
            showRetryAction: _lastUserText != null,
            retryText: _lastUserText,
            showFormAction: true,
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
    final isRateLimited = error is ApiException && error.statusCode == 429;
    if (isRateLimited) {
      _isTextInputDisabled = true;
    }

    _messages.add(
      AiMessage(
        id: 'ai-err-${DateTime.now().millisecondsSinceEpoch}',
        sender: AiSender.assistant,
        text: _extractErrorMessage(error),
        timestamp: DateTime.now(),
        showRetryAction: !isRateLimited && _lastUserText != null,
        retryText: _lastUserText,
        showFormAction: true,
      ),
    );
  }

  RoomSearchRequest? _buildPrefillRequest() {
    final u = _lastUnderstood;
    final d = _currentDraft;
    final activityRaw = u?.activityType ?? d?.activityType;
    final participants = u?.participantCount ?? d?.participantCount;
    final dateStr = u?.date ?? d?.date;
    final startStr = u?.startTime ?? d?.startTime;
    final endStr = u?.endTime ?? d?.endTime;

    if (participants != null ||
        dateStr != null ||
        startStr != null ||
        endStr != null ||
        activityRaw != null) {
      final parsedDate = dateStr != null ? DateTime.tryParse(dateStr) : null;
      final parsedStart = _parseTimeOfDay(startStr);
      final parsedEnd = _parseTimeOfDay(endStr);
      final activity = _capitalizeActivity(activityRaw) ??
          _lastRequest?.activityType ??
          'Seminar';

      return RoomSearchRequest(
        activityType: activity,
        participants: participants ?? _lastRequest?.participants ?? 25,
        date: parsedDate ??
            _lastRequest?.date ??
            DateTime.now().add(const Duration(days: 2)),
        startTime: parsedStart ??
            _lastRequest?.startTime ??
            const TimeOfDay(hour: 9, minute: 0),
        endTime: parsedEnd ??
            _lastRequest?.endTime ??
            const TimeOfDay(hour: 11, minute: 0),
        needsItems: _lastRequest?.needsItems ?? false,
      );
    }

    return _lastRequest;
  }

  String? _buildSearchSummary(AiChatResponse response) {
    final u = response.understood;
    if (u != null &&
        u.participantCount != null &&
        u.date != null &&
        u.startTime != null &&
        u.endTime != null) {
      final dt = DateTime.tryParse(u.date!);
      final dateLabel = dt != null
          ? '${dt.day} ${_monthName(dt.month)} ${dt.year}'
          : u.date!;
      final s = u.startTime!.replaceAll(':', '.');
      final e = u.endTime!.replaceAll(':', '.');
      return '${u.participantCount} peserta • $dateLabel • $s–$e WIB';
    }
    final req = _lastRequest;
    if (req != null) {
      final dateLabel =
          '${req.date.day} ${_monthName(req.date.month)} ${req.date.year}';
      final s =
          '${req.startTime.hour.toString().padLeft(2, '0')}.${req.startTime.minute.toString().padLeft(2, '0')}';
      final e =
          '${req.endTime.hour.toString().padLeft(2, '0')}.${req.endTime.minute.toString().padLeft(2, '0')}';
      return '${req.participants} peserta • $dateLabel • $s–$e WIB';
    }
    return null;
  }

  static TimeOfDay? _parseTimeOfDay(String? hhmm) {
    if (hhmm == null || hhmm.trim().isEmpty) return null;
    final parts = hhmm.trim().split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return TimeOfDay(hour: h, minute: m);
  }

  static String? _capitalizeActivity(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    switch (raw.trim().toLowerCase()) {
      case 'seminar':
        return 'Seminar';
      case 'kuliah':
        return 'Kuliah';
      case 'rapat':
        return 'Rapat';
      case 'sidang':
        return 'Sidang';
      default:
        return null;
    }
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
