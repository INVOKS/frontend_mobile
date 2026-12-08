class InvoksNotification {
  const InvoksNotification({
    required this.id,
    this.numericId = 0,
    this.type = '',
    required this.title,
    required this.message,
    this.referenceType,
    this.referenceId,
    this.isRead = false,
    this.readAt,
    this.createdAt,
  });

  final String id;
  final int numericId;
  final String type;
  final String title;
  final String message;
  final String? referenceType;
  final int? referenceId;
  final bool isRead;
  final DateTime? readAt;
  final DateTime? createdAt;

  InvoksNotification copyWith({
    bool? isRead,
    DateTime? readAt,
  }) {
    return InvoksNotification(
      id: id,
      numericId: numericId,
      type: type,
      title: title,
      message: message,
      referenceType: referenceType,
      referenceId: referenceId,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt,
    );
  }

  factory InvoksNotification.fromJson(Map<String, dynamic> json) {
    final numId = (json['id'] as num?)?.toInt() ?? 0;
    final rawReadAt = json['readAt'] as String?;
    final rawCreatedAt = json['createdAt'] as String?;
    final rawRefType = (json['referenceType'] as String?)?.trim();

    return InvoksNotification(
      id: numId > 0 ? numId.toString() : (json['id']?.toString() ?? ''),
      numericId: numId,
      type: (json['type'] as String?)?.trim() ?? '',
      title: (json['title'] as String?)?.trim() ?? 'Notifikasi',
      message: (json['message'] as String?)?.trim() ?? '',
      referenceType:
          (rawRefType != null && rawRefType.isNotEmpty) ? rawRefType : null,
      referenceId: (json['referenceId'] as num?)?.toInt(),
      isRead: json['isRead'] is bool ? json['isRead'] as bool : false,
      readAt: rawReadAt != null ? DateTime.tryParse(rawReadAt) : null,
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
    );
  }
}

class NotificationPagination {
  const NotificationPagination({
    required this.total,
    required this.limit,
    required this.offset,
  });

  final int total;
  final int limit;
  final int offset;

  factory NotificationPagination.fromJson(Map<String, dynamic> json) {
    return NotificationPagination(
      total: (json['total'] as num?)?.toInt() ?? 0,
      limit: (json['limit'] as num?)?.toInt() ?? 20,
      offset: (json['offset'] as num?)?.toInt() ?? 0,
    );
  }
}

class NotificationListResult {
  const NotificationListResult({
    required this.notifications,
    required this.unreadCount,
    required this.pagination,
  });

  final List<InvoksNotification> notifications;
  final int unreadCount;
  final NotificationPagination pagination;

  factory NotificationListResult.fromJson(Map<String, dynamic> json) {
    final rawList = json['notifications'];
    final items = <InvoksNotification>[];
    if (rawList is List) {
      for (final item in rawList) {
        if (item is Map<String, dynamic>) {
          items.add(InvoksNotification.fromJson(item));
        }
      }
    }

    final pagMap = json['pagination'] is Map<String, dynamic>
        ? json['pagination'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return NotificationListResult(
      notifications: items,
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      pagination: NotificationPagination.fromJson(pagMap),
    );
  }
}

String formatNotificationTimeWib(DateTime? utcCreatedAt, {DateTime? nowUtc}) {
  if (utcCreatedAt == null) return '';
  final now = (nowUtc ?? DateTime.now()).toUtc();
  final created = utcCreatedAt.toUtc();
  final diff = now.difference(created);

  if (diff.inSeconds < 60 && !diff.isNegative) {
    return 'Baru saja';
  }
  if (diff.inMinutes < 60 && !diff.isNegative) {
    return '${diff.inMinutes} menit lalu';
  }
  if (diff.inHours < 24 && !diff.isNegative) {
    return '${diff.inHours} jam lalu';
  }

  final wib = created.add(const Duration(hours: 7));
  final d = wib.day.toString().padLeft(2, '0');
  final m = wib.month.toString().padLeft(2, '0');
  final hh = wib.hour.toString().padLeft(2, '0');
  final mm = wib.minute.toString().padLeft(2, '0');
  return '$d/$m/${wib.year} $hh:$mm WIB';
}

const List<InvoksNotification> notificationDummy = [
  InvoksNotification(
    id: 'notif_1',
    title: 'Penyesuaian Jumlah Peminjaman',
    message:
        'Jumlah Sound yang Anda pinjam pada tanggal '
        '17/10/2026 diubah oleh Admin dari 2 unit menjadi 1 unit.',
  ),
  InvoksNotification(
    id: 'notif_2',
    title: 'Pengingat Jadwal Peminjaman Barang',
    message:
        'Peminjaman Anda terdaftar untuk besok, 25/10/2026. '
        'Harap tunjukkan bukti peminjaman kepada petugas '
        'gudang saat pengambilan barang.',
  ),
];
