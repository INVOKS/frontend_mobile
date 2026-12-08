import 'package:flutter/material.dart';

import '../../../sidebar/sidebar.dart';
import '../../models/inventory_item.dart';

class InventoryBookingSuccessScreen extends StatelessWidget {
  const InventoryBookingSuccessScreen({
    super.key,
    required this.result,
  });

  final ItemBorrowingResult result;

  static const Color primaryBlue = Color(0xFF005B96);

  String _formatSlotSummary(List<ItemBorrowingSlotResult> slots) {
    if (slots.isEmpty) return '-';

    final byDate = <String, List<int>>{};
    for (final slot in slots) {
      final date = extractDateFromIsoSlot(slot.startAt);
      final hour = extractHourFromIsoSlot(slot.startAt);
      byDate.putIfAbsent(date, () => []).add(hour);
    }

    final lines = <String>[];
    final sortedDates = byDate.keys.toList()..sort();
    for (final date in sortedDates) {
      final hours = byDate[date]!.toSet().toList()..sort();
      final ranges = <String>[];
      var start = hours.first;
      var end = start + 1;
      for (final h in hours.skip(1)) {
        if (h == end) {
          end++;
        } else {
          ranges.add(
            '${start.toString().padLeft(2, '0')}.00 - ${end.toString().padLeft(2, '0')}.00',
          );
          start = h;
          end = h + 1;
        }
      }
      ranges.add(
        '${start.toString().padLeft(2, '0')}.00 - ${end.toString().padLeft(2, '0')}.00',
      );
      lines.add('$date (${ranges.join(', ')})');
    }
    return lines.join('\n');
  }

  @override
  Widget build(BuildContext context) {
    return SidebarScaffold(
      selectedMenuIndex: 2,
      currentRouteIndex: -1,
      backgroundColor: const Color(0xFFF8F8F8),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.check_circle,
                    color: Color(0xFF00B529),
                    size: 64,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Peminjaman Barang Berhasil',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    result.borrowingCode,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: primaryBlue,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 12),
                  _infoRow('Kegiatan', result.activityName),
                  _infoRow('Nama PIC', result.picName),
                  _infoRow('No. Telepon PIC', result.picPhone),
                  const SizedBox(height: 12),
                  const Text(
                    'Daftar Unit & Jadwal',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final unit in result.units)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F7FA),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            unit.itemName != null && unit.itemName!.isNotEmpty
                                ? '${unit.itemName} (${unit.inventoryCode})'
                                : unit.inventoryCode,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatSlotSummary(unit.slots),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context)
                            .popUntil((route) => route.isFirst);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Kembali ke Beranda',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
