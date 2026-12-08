import 'package:flutter/material.dart';

import '../../models/inventory_item.dart';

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
              child: _buildImage(),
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

          _infoRow('Total Unit', '${item.totalUnits} unit'),

          _infoRow('Stok Fisik', '${item.availableUnits} unit'),

          if (item.category != null && item.category!.name.isNotEmpty)
            _infoRow('Kategori', item.category!.name),

          if (item.description != null && item.description!.isNotEmpty) ...[
            const SizedBox(height: 6),
            const Text(
              'Deskripsi',
              style: TextStyle(color: Colors.black54, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              item.description!,
              style: const TextStyle(fontSize: 13, color: Colors.black87),
            ),
            const SizedBox(height: 10),
          ],

          if (item.specifications != null &&
              item.specifications!.isNotEmpty) ...[
            const SizedBox(height: 6),
            const Text(
              'Spesifikasi',
              style: TextStyle(color: Colors.black54, fontSize: 13),
            ),
            const SizedBox(height: 6),
            for (final entry in item.specifications!.entries)
              _infoRow(entry.key, '${entry.value ?? '-'}'),
          ],

          const SizedBox(height: 22),

          const Text(
            'Pilih Kode Barang',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),

          const SizedBox(height: 10),

          DropdownButtonFormField<String>(
            initialValue: item.units.any((u) => u.code == selectedUnitCode)
                ? selectedUnitCode
                : null,
            isExpanded: true,
            decoration: InputDecoration(
              hintText: item.units.isEmpty
                  ? 'Tidak ada unit tersedia'
                  : 'Pilih unit barang',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
            items: item.units.map((unit) {
              final selectable = unit.isSelectable;
              final condLabel =
                  unit.condition == 'good' ? 'Baik' : unit.condition;
              return DropdownMenuItem<String>(
                value: unit.code,
                enabled: selectable,
                child: Row(
                  children: [
                    Text(
                      unit.code,
                      style: TextStyle(
                        color: selectable ? Colors.black87 : Colors.grey,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      selectable ? condLabel : 'Tidak Tersedia',
                      style: TextStyle(
                        fontSize: 11,
                        color: selectable ? Colors.green : Colors.red,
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
            'Ketersediaan tanggal & jam dicek pada jadwal masing-masing unit.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildImage() {
    final img = item.effectiveImage;
    Widget placeholder() => const ColoredBox(
          color: Color(0xFFF0F0F0),
          child: Center(
            child: Icon(
              Icons.inventory_2_outlined,
              size: 55,
              color: primaryBlue,
            ),
          ),
        );

    if (img.isEmpty) return placeholder();
    if (item.isNetworkImage) {
      return Image.network(
        img,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder(),
      );
    }
    return Image.asset(
      img,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => placeholder(),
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
