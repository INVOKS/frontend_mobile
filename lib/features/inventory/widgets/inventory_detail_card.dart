import 'package:flutter/material.dart';

import '../models/inventory_item.dart';

class InventoryDetailCard extends StatelessWidget {
  const InventoryDetailCard({
    super.key,
    required this.item,
    required this.selectedUnitCode,
    required this.onUnitChanged,
  });

  final InventoryItem item;
  final String? selectedUnitCode;
  final ValueChanged<String?> onUnitChanged;

  static const Color primaryBlue = Color(0xFF005B96);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Foto barang
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: AspectRatio(
              aspectRatio: 1.6,
              child: Image.asset(
                item.imagePath,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return const ColoredBox(
                    color: Color(0xFFF0F0F0),
                    child: Center(
                      child: Icon(
                        Icons.inventory_2_outlined,
                        size: 55,
                        color: primaryBlue,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: 18),

          Center(
            child: Text(
              item.name,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),

          const SizedBox(height: 22),
          const Divider(),

          const Text(
            'Informasi Barang',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 14),

          _infoRow('Kode Jenis', item.id),

          _infoRow('Jumlah Unit', '${item.totalUnits} unit'),

          _infoRow('Tersedia', '${item.availableUnits} unit'),

          _infoRow('Dibooking', '${item.bookedUnits} unit'),

          const SizedBox(height: 22),

          const Text(
            'Pilih Kode Barang',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),

          const SizedBox(height: 10),

          DropdownButtonFormField<String>(
            initialValue: selectedUnitCode,
            isExpanded: true,
            decoration: InputDecoration(
              hintText: 'Pilih unit barang',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
            items: item.units.map((unit) {
              return DropdownMenuItem<String>(
                value: unit.code,

                // Unit yang dibooking tidak bisa dipilih.
                enabled: !unit.isBooked,

                child: Row(
                  children: [
                    Text(
                      unit.code,
                      style: TextStyle(
                        color: unit.isBooked ? Colors.grey : Colors.black87,
                      ),
                    ),

                    const Spacer(),

                    Text(
                      unit.isBooked ? 'Dibooking' : 'Tersedia',
                      style: TextStyle(
                        fontSize: 11,
                        color: unit.isBooked ? Colors.red : Colors.green,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
            onChanged: onUnitChanged,
          ),

          const SizedBox(height: 12),

          const Text(
            'Unit yang sudah dibooking tidak dapat dipilih.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Colors.black54, fontSize: 13),
            ),
          ),

          Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
