import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/notification_model.dart';

abstract class NotificationRepository {
  Future<NotificationListResult> fetch({
    bool? isRead,
    int limit = 20,
    int offset = 0,
  });

  Future<InvoksNotification> markRead(int id);

  Future<void> markAllRead();
}

class ApiNotificationRepository implements NotificationRepository {
  ApiNotificationRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  @override
  Future<NotificationListResult> fetch({
    bool? isRead,
    int limit = 20,
    int offset = 0,
  }) async {
    final query = <String, dynamic>{
      if (isRead != null) 'isRead': isRead.toString(),
      'limit': limit,
      'offset': offset,
    };

    final data = await _apiClient.get('/notifications', queryParameters: query);
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Data notifikasi tidak valid.');
    }
    return NotificationListResult.fromJson(data);
  }

  @override
  Future<InvoksNotification> markRead(int id) async {
    final data = await _apiClient.patch('/notifications/$id/read');
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Response tanda baca notifikasi tidak valid.');
    }
    return InvoksNotification.fromJson(data);
  }

  @override
  Future<void> markAllRead() async {
    await _apiClient.patch('/notifications/read-all');
  }
}

class DummyNotificationRepository implements NotificationRepository {
  List<InvoksNotification> _items = List<InvoksNotification>.from(
    notificationDummy,
  );

  @override
  Future<NotificationListResult> fetch({
    bool? isRead,
    int limit = 20,
    int offset = 0,
  }) async {
    final filtered = isRead == null
        ? _items
        : _items.where((n) => n.isRead == isRead).toList();
    final unread = _items.where((n) => !n.isRead).length;
    return NotificationListResult(
      notifications: filtered.skip(offset).take(limit).toList(),
      unreadCount: unread,
      pagination: NotificationPagination(
        total: filtered.length,
        limit: limit,
        offset: offset,
      ),
    );
  }

  @override
  Future<InvoksNotification> markRead(int id) async {
    final idx = _items.indexWhere((n) => n.numericId == id || n.id == '$id');
    if (idx < 0) {
      throw const ApiException('Notifikasi tidak ditemukan', statusCode: 404);
    }
    _items[idx] = _items[idx].copyWith(isRead: true);
    return _items[idx];
  }

  @override
  Future<void> markAllRead() async {
    _items = _items.map((n) => n.copyWith(isRead: true)).toList();
  }
}
