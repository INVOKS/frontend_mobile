import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../models/booking_history.dart';
import 'booking_detail_box.dart';

class BookingCard extends StatelessWidget {
  const BookingCard({
    super.key,
    required this.booking,
    this.onTap,
  });

  final BookingHistory booking;
  final VoidCallback? onTap;

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    return '$day/$month/$year';
  }

  Color _badgeBackground(BookingStatusInfo info) {
    if (info.isCancelled) return const Color(0xFFFEE2E2);
    if (info.isOngoing) return const Color(0xFFDBEAFE);
    if (!info.isUpcomingBucket) return const Color(0xFFE2E8F0);
    return Colors.white.withValues(alpha: 0.9);
  }

  Color _badgeForeground(BookingStatusInfo info) {
    if (info.isCancelled) return const Color(0xFFB91C1C);
    if (info.isOngoing) return const Color(0xFF1D4ED8);
    if (!info.isUpcomingBucket) return const Color(0xFF334155);
    return const Color(0xFF0F172A);
  }

  @override
  Widget build(BuildContext context) {
    final info = booking.statusInfo;
    final headerColor =
        info.isUpcomingBucket ? AppColors.badge : const Color(0xFFCBD5E1);

    final isSameDate =
        booking.startDate.year == booking.endDate.year &&
        booking.startDate.month == booking.endDate.month &&
        booking.startDate.day == booking.endDate.day;

    final hasMerged = booking.mergedSchedules.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              color: headerColor,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      booking.bookingId,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _badgeBackground(info),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      info.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _badgeForeground(info),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Body
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (booking.isCancelled) ...[
                    _scheduleRow(
                      'Jadwal',
                      'Jadwal dilepas karena dibatalkan',
                    ),
                  ] else if (hasMerged) ...[
                    for (final day in booking.mergedSchedules) ...[
                      _scheduleRow('Tanggal', day.dateDisplay),
                      const SizedBox(height: 2),
                      _scheduleRow('Waktu', day.timeRangeDisplay),
                      const SizedBox(height: 4),
                    ],
                  ] else ...[
                    // Tanggal Row (legacy/dummy fallback)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(
                          width: 95,
                          child: Text(
                            'Tanggal',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF334155),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                        const Text(
                          ': ',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF334155),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _formatDate(booking.startDate),
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF0F172A),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (!isSameDate)
                                Text(
                                  _formatDate(booking.endDate),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF0F172A),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Waktu Row
                    _scheduleRow(
                      'Waktu',
                      '${booking.startTime} - ${booking.endTime}',
                    ),
                  ],
                  const SizedBox(height: 12),

                  // Detail Ruangan
                  const Text(
                    'Detail Ruangan',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  BookingDetailBox(booking: booking),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scheduleRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 95,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF334155),
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        const Text(
          ': ',
          style: TextStyle(
            fontSize: 13,
            color: Color(0xFF334155),
            fontWeight: FontWeight.w400,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF0F172A),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
