import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import '../models/notification_model.dart';
import '../repositories/notification_repository.dart';

enum NotificationLoadState { idle, loading, success, empty, error }

enum NotificationFilter { all, unread }

final ValueNotifier<int> notificationUnreadCountNotifier = ValueNotifier<int>(0);

class NotificationController extends ChangeNotifier {
  NotificationController({NotificationRepository? repository})
      : _repository = repository ?? ApiNotificationRepository();

  static const int pageSize = 20;

  final NotificationRepository _repository;

  NotificationLoadState _state = NotificationLoadState.idle;
  NotificationLoadState get state => _state;

  NotificationFilter _filter = NotificationFilter.all;
  NotificationFilter get filter => _filter;

  List<InvoksNotification> _notifications = const [];
  List<InvoksNotification> get notifications =>
      List.unmodifiable(_notifications);

  int _total = 0;
  int get total => _total;

  bool get hasMore => _notifications.length < _total;

  bool _isLoadingMore = false;
  bool get isLoadingMore => _isLoadingMore;

  bool _isMarkingAll = false;
  bool get isMarkingAll => _isMarkingAll;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _actionError;
  String? get actionError => _actionError;

  int _requestSeq = 0;
  bool _disposed = false;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  static Future<void> refreshUnreadCount({
    NotificationRepository? repository,
    TokenStorage? tokenStorage,
  }) async {
    final storage = tokenStorage ?? TokenStorage();
    final token = await storage.getToken();
    if (token == null || token.trim().isEmpty) return;

    try {
      final repo = repository ?? ApiNotificationRepository();
      final res = await repo.fetch(limit: 1, offset: 0);
      notificationUnreadCountNotifier.value = res.unreadCount;
    } catch (_) {
      // Abaikan error sementara saat refresh badge di latar
    }
  }

  static void clearUnreadCount() {
    notificationUnreadCountNotifier.value = 0;
  }

  Future<void> loadInitial({bool force = false}) async {
    if (!force &&
        (_state == NotificationLoadState.loading ||
            _state == NotificationLoadState.success ||
            _state == NotificationLoadState.empty)) {
      return;
    }

    final seq = ++_requestSeq;
    _state = NotificationLoadState.loading;
    _errorMessage = null;
    _actionError = null;
    _safeNotify();

    try {
      final res = await _repository.fetch(
        isRead: _filter == NotificationFilter.unread ? false : null,
        limit: pageSize,
        offset: 0,
      );
      if (_disposed || seq != _requestSeq) return;

      _notifications = res.notifications;
      _total = res.pagination.total;
      notificationUnreadCountNotifier.value = res.unreadCount;
      _state = _notifications.isEmpty
          ? NotificationLoadState.empty
          : NotificationLoadState.success;
      _safeNotify();
    } on ApiException catch (e) {
      if (_disposed || seq != _requestSeq) return;
      _errorMessage = e.message;
      _state = NotificationLoadState.error;
      _safeNotify();
    } catch (_) {
      if (_disposed || seq != _requestSeq) return;
      _errorMessage = 'Gagal memuat notifikasi.';
      _state = NotificationLoadState.error;
      _safeNotify();
    }
  }

  Future<void> loadMore() async {
    if (_isLoadingMore || !hasMore || _state == NotificationLoadState.loading) {
      return;
    }

    final seq = _requestSeq;
    _isLoadingMore = true;
    _safeNotify();

    try {
      final res = await _repository.fetch(
        isRead: _filter == NotificationFilter.unread ? false : null,
        limit: pageSize,
        offset: _notifications.length,
      );
      if (_disposed || seq != _requestSeq) return;

      final existingIds = _notifications.map((n) => n.id).toSet();
      final appended =
          res.notifications.where((n) => !existingIds.contains(n.id)).toList();
      _notifications = [..._notifications, ...appended];
      _total = res.pagination.total;
      notificationUnreadCountNotifier.value = res.unreadCount;
    } catch (_) {
      // Abaikan error loadMore agar daftar yang sudah tampil tetap terjaga
    } finally {
      _isLoadingMore = false;
      _safeNotify();
    }
  }

  Future<void> setFilter(NotificationFilter newFilter) async {
    if (_filter == newFilter) return;
    _filter = newFilter;
    await loadInitial(force: true);
  }

  Future<bool> markReadOptimistic(InvoksNotification target) async {
    if (target.isRead || target.numericId <= 0) return true;

    final idx = _notifications.indexWhere((n) => n.id == target.id);
    if (idx < 0) return true;

    final previousList = List<InvoksNotification>.from(_notifications);
    final previousUnread = notificationUnreadCountNotifier.value;

    final updatedList = List<InvoksNotification>.from(_notifications);
    updatedList[idx] = updatedList[idx].copyWith(isRead: true);
    _notifications = updatedList;
    if (notificationUnreadCountNotifier.value > 0) {
      notificationUnreadCountNotifier.value =
          notificationUnreadCountNotifier.value - 1;
    }
    _actionError = null;
    _safeNotify();

    try {
      final updated = await _repository.markRead(target.numericId);
      if (_disposed) return true;
      final currentIdx = _notifications.indexWhere((n) => n.id == target.id);
      if (currentIdx >= 0) {
        final next = List<InvoksNotification>.from(_notifications);
        next[currentIdx] = updated;
        _notifications = next;
        _safeNotify();
      }
      return true;
    } on ApiException catch (e) {
      if (_disposed) return false;
      _notifications = previousList;
      notificationUnreadCountNotifier.value = previousUnread;
      _actionError = e.message;
      _safeNotify();
      return false;
    } catch (_) {
      if (_disposed) return false;
      _notifications = previousList;
      notificationUnreadCountNotifier.value = previousUnread;
      _actionError = 'Gagal menandai notifikasi sudah dibaca.';
      _safeNotify();
      return false;
    }
  }

  Future<bool> markAllRead() async {
    if (_isMarkingAll) return false;

    final previousList = List<InvoksNotification>.from(_notifications);
    final previousUnread = notificationUnreadCountNotifier.value;

    _isMarkingAll = true;
    _actionError = null;
    _notifications =
        _notifications.map((n) => n.copyWith(isRead: true)).toList();
    notificationUnreadCountNotifier.value = 0;
    _safeNotify();

    try {
      await _repository.markAllRead();
      if (_disposed) return true;
      return true;
    } on ApiException catch (e) {
      if (_disposed) return false;
      _notifications = previousList;
      notificationUnreadCountNotifier.value = previousUnread;
      _actionError = e.message;
      return false;
    } catch (_) {
      if (_disposed) return false;
      _notifications = previousList;
      notificationUnreadCountNotifier.value = previousUnread;
      _actionError = 'Gagal menandai semua notifikasi sudah dibaca.';
      return false;
    } finally {
      _isMarkingAll = false;
      _safeNotify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
