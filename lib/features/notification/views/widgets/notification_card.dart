import 'package:flutter/material.dart';

import '../../models/notification_model.dart';

class NotificationCard extends StatelessWidget {
  const NotificationCard({super.key, required this.notification, this.onTap});

  final InvoksNotification notification;
  final VoidCallback? onTap;

  (IconData, Color, String?) _metaForType(String type) {
    switch (type) {
      case 'room_booking_created':
        return (Icons.meeting_room_outlined, const Color(0xFF005B96), null);
      case 'item_borrowing_created':
        return (Icons.inventory_2_outlined, const Color(0xFF005B96), null);
      case 'item_return_confirmed':
        return (
          Icons.assignment_turned_in_outlined,
          const Color(0xFF16A34A),
          null,
        );
      case 'return_due_soon':
        return (Icons.schedule_outlined, const Color(0xFFD97706), null);
      case 'return_overdue':
        return (Icons.warning_amber_rounded, const Color(0xFFDC2626), null);
      case 'room_booking_cancelled':
        return (
          Icons.event_busy_outlined,
          const Color(0xFFDC2626),
          'Pembatalan Ruangan',
        );
      case 'item_borrowing_cancelled':
        return (
          Icons.cancel_outlined,
          const Color(0xFFDC2626),
          'Pembatalan Barang',
        );
      default:
        return (Icons.notifications_outlined, const Color(0xFF475569), null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (iconData, iconColor, typeBadge) = _metaForType(notification.type);
    final timeText = formatNotificationTimeWib(notification.createdAt);

    return Material(
      color: notification.isRead
          ? const Color(0xFFF4F4F4)
          : const Color(0xFFFFFFFF),
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Color(0xFFBDBDBD), width: 1),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(iconData, size: 22, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (typeBadge != null) ...[
                      Text(
                        typeBadge,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                      const SizedBox(height: 2),
                    ],
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                        ),
                        if (!notification.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(left: 6, top: 4),
                            decoration: const BoxDecoration(
                              color: Color(0xFF005B96),
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.message,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.3,
                        color: Color(0xFF555555),
                      ),
                    ),
                    if (timeText.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        timeText,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF888888),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
