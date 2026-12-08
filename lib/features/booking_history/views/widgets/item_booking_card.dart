import 'package:flutter/material.dart';

import '../../models/item_booking_history.dart';

class ItemBookingCard extends StatelessWidget {
  const ItemBookingCard({
    super.key,
    required this.booking,
    this.onTap,
  });

  final ItemBookingHistory booking;
  final VoidCallback? onTap;

  static const _yellow = Color(0xFFFFC400);
  static const _gray = Color(0xFFA3A3A3);

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  Widget _infoRow(String label, String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 62,
            child: Text(
              '$label :',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFD0D0D0)),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                children: [
                  Icon(icon, size: 13, color: Colors.black54),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(text, style: const TextStyle(fontSize: 11)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemThumb(ItemBookingDetail item) {
    Widget placeholder() => const SizedBox(
          width: 38,
          height: 38,
          child: Icon(Icons.inventory_2_outlined),
        );

    final img = item.effectiveImage;
    if (img.isEmpty) return placeholder();
    if (item.isNetworkImage) {
      return Image.network(
        img,
        width: 38,
        height: 38,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder(),
      );
    }
    return Image.asset(
      img,
      width: 38,
      height: 38,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => placeholder(),
    );
  }

  Widget _itemRow(ItemBookingDetail item, bool isLast) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 18,
            height: 43,
            child: Column(
              children: [
                const Icon(Icons.circle, size: 9, color: Color(0xFF404040)),
                if (!isLast)
                  Expanded(
                    child: Container(width: 1.5, color: const Color(0xFF404040)),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 3),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(7),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 7,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: _buildItemThumb(item),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          item.unitCode,
                          style: const TextStyle(fontSize: 10),
                        ),
                        if (item.isCancelled)
                          const Text(
                            'Dibatalkan',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFB91C1C),
                            ),
                          )
                        else if (item.effectiveIsOverdue)
                          const Text(
                            'Terlambat dikembalikan',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Colors.red,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 27,
            height: 27,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 5,
                ),
              ],
            ),
            child: Text('${item.quantity}', style: const TextStyle(fontSize: 11)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final info = booking.statusInfo;
    final headerColor = info.isOverdue
        ? const Color(0xFFFEE2E2)
        : info.isUpcomingBucket
            ? _yellow
            : _gray;

    final hasMerged = booking.mergedSchedules.isNotEmpty;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: const Color(0xFFE2E2E2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.11),
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              color: headerColor,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      booking.bookingId,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: info.isOverdue ? Colors.red.shade900 : Colors.black,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: info.isOverdue
                          ? Colors.red
                          : Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      info.label,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: info.isOverdue ? Colors.white : Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 13, 12, 17),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (booking.effectiveHasOverdueUnits)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: const Text(
                        'Terlambat dikembalikan — harap segera kembalikan ke admin.',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.red,
                        ),
                      ),
                    ),
                  if (booking.isCancelled) ...[
                    _infoRow(
                      'Jadwal',
                      'Jadwal dilepas karena dibatalkan',
                      Icons.event_busy_outlined,
                    ),
                  ] else if (hasMerged) ...[
                    for (final day in booking.mergedSchedules) ...[
                      _infoRow(
                        'Tanggal',
                        day.dateDisplay,
                        Icons.calendar_today_outlined,
                      ),
                      _infoRow(
                        'Waktu',
                        day.timeRangeDisplay,
                        Icons.access_time,
                      ),
                    ],
                  ] else ...[
                    _infoRow(
                      'Tanggal',
                      _formatDate(booking.date),
                      Icons.calendar_today_outlined,
                    ),
                    _infoRow(
                      'Waktu',
                      '${booking.startTime} - ${booking.endTime}',
                      Icons.access_time,
                    ),
                  ],
                  if (booking.activityName.isNotEmpty)
                    _infoRow(
                      'Kegiatan',
                      booking.activityName,
                      Icons.event_note_outlined,
                    ),
                  const SizedBox(height: 5),
                  const Text(
                    'Detail Barang',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 9),
                  for (var i = 0; i < booking.items.length; i++)
                    _itemRow(booking.items[i], i == booking.items.length - 1),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
