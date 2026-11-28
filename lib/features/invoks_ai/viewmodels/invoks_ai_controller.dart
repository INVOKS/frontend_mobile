import 'package:flutter/material.dart';

import '../models/ai_message.dart';
import '../models/room_recommendation.dart';
import '../models/room_search_request.dart';
import '../repositories/invoks_ai_repository.dart';

class InvoksAiController extends ChangeNotifier {
  final InvoksAiRepository repository;

  InvoksAiController({InvoksAiRepository? repository})
      : repository = repository ?? DummyInvoksAiRepository() {
    _initWelcome();
  }

  final List<AiMessage> _messages = [];
  List<AiMessage> get messages => List.unmodifiable(_messages);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  RoomSearchRequest? _lastRequest;
  RoomSearchRequest? get lastRequest => _lastRequest;

  List<AiRoomRecommendation> _lastRecommendations = [];
  List<AiRoomRecommendation> get lastRecommendations => _lastRecommendations;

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
    _lastRequest = request;

    // Format tanggal dan jam untuk chat bubble user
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

    // Tambah pesan user
    _messages.add(
      AiMessage(
        id: 'user-${DateTime.now().millisecondsSinceEpoch}',
        sender: AiSender.user,
        text: userSummary,
        timestamp: DateTime.now(),
      ),
    );

    _isLoading = true;
    notifyListeners();

    try {
      final recs = await repository.getRecommendations(request);
      _lastRecommendations = recs;

      if (recs.isEmpty) {
        _messages.add(
          AiMessage(
            id: 'ai-${DateTime.now().millisecondsSinceEpoch}',
            sender: AiSender.assistant,
            text:
                'Mohon maaf, belum ada ruangan yang sesuai dengan kriteria yang dicari.\n\n'
                'Kamu bisa coba menyesuaikan tanggal, jam, atau jumlah peserta.',
            timestamp: DateTime.now(),
          ),
        );
      } else {
        String assistantMsg = 'Ini ruangan yang cocok buatmu.';
        if (request.needsItems) {
          assistantMsg +=
              '\n\nCatatan: Kebutuhan barang inventaris tambahan dapat diajukan lebih lanjut melalui fitur Peminjaman Barang INVOKS.';
        }

        _messages.add(
          AiMessage(
            id: 'ai-text-${DateTime.now().millisecondsSinceEpoch}',
            sender: AiSender.assistant,
            text: assistantMsg,
            timestamp: DateTime.now(),
          ),
        );

        _messages.add(
          AiMessage(
            id: 'ai-result-${DateTime.now().millisecondsSinceEpoch}',
            sender: AiSender.assistant,
            text: '',
            type: AiMessageType.roomRecommendationResult,
            timestamp: DateTime.now(),
            data: recs,
          ),
        );
      }
    } catch (e) {
      _messages.add(
        AiMessage(
          id: 'ai-err-${DateTime.now().millisecondsSinceEpoch}',
          sender: AiSender.assistant,
          text:
              'Terjadi kendala saat mencari rekomendasi ruangan. Silakan coba sesaat lagi.',
          timestamp: DateTime.now(),
        ),
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void showSearchFormAgain() {
    _messages.add(
      AiMessage(
        id: 'msg-form-${DateTime.now().millisecondsSinceEpoch}',
        sender: AiSender.assistant,
        text: '',
        type: AiMessageType.roomSearchForm,
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  Future<void> sendUserMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    _messages.add(
      AiMessage(
        id: 'user-${DateTime.now().millisecondsSinceEpoch}',
        sender: AiSender.user,
        text: trimmed,
        timestamp: DateTime.now(),
      ),
    );

    _isLoading = true;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 700));

    final lower = trimmed.toLowerCase();

    // Deteksi pertanyaan kapasitas / proyektor / sesuaikan
    if (lower.contains('proyektor')) {
      _messages.add(
        AiMessage(
          id: 'ai-${DateTime.now().millisecondsSinceEpoch}',
          sender: AiSender.assistant,
          text:
              'Ya! Sebagian besar ruangan rekomendasi (seperti BNI 201 & Dieng 301) sudah dilengkapi proyektor dan layar presentasi.',
          timestamp: DateTime.now(),
        ),
      );
    } else if (lower.contains('sesuai') ||
        lower.contains('ubah') ||
        lower.contains('ganti') ||
        lower.contains('cari lagi')) {
      _messages.add(
        AiMessage(
          id: 'ai-${DateTime.now().millisecondsSinceEpoch}',
          sender: AiSender.assistant,
          text: 'Tentu! Silakan isi kembali formulir berikut:',
          timestamp: DateTime.now(),
        ),
      );
      showSearchFormAgain();
    } else if (lower.contains('kapasitas') || lower.contains('orang')) {
      // Coba ekstrak angka jika ada
      final match = RegExp(r'(\d+)\s*(?:orang)?').firstMatch(lower);
      if (match != null && _lastRequest != null) {
        final newCount = int.tryParse(match.group(1) ?? '');
        if (newCount != null && newCount > 0) {
          final updatedReq = _lastRequest!.copyWith(participants: newCount);
          _isLoading = false;
          await submitSearchRequest(updatedReq);
          return;
        }
      }

      _messages.add(
        AiMessage(
          id: 'ai-${DateTime.now().millisecondsSinceEpoch}',
          sender: AiSender.assistant,
          text:
              'Kamu bisa menekan tombol "Sesuaikan kebutuhan" atau sebutkan angka kapasitas yang diinginkan (misal: "Cari untuk 40 orang").',
          timestamp: DateTime.now(),
        ),
      );
    } else {
      _messages.add(
        AiMessage(
          id: 'ai-${DateTime.now().millisecondsSinceEpoch}',
          sender: AiSender.assistant,
          text:
              'Terima kasih informasinya. Apakah kamu ingin menyesuaikan parameter pencarian ruangan, atau langsung melihat jadwal ruangan yang tersedia?',
          timestamp: DateTime.now(),
        ),
      );
    }

    _isLoading = false;
    notifyListeners();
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
