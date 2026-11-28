import 'package:flutter/material.dart';

import '../../models/inventory_item.dart';
import '../widgets/inventory_detail_card.dart';
import '../../../home/views/widgets/home_app_bar.dart';
import 'inventory_schedule.dart';

class InventoryDetailScreen extends StatefulWidget {
  const InventoryDetailScreen({super.key, required this.item});

  final InventoryItem item;

  @override
  State<InventoryDetailScreen> createState() => _InventoryDetailScreenState();
}

class _InventoryDetailScreenState extends State<InventoryDetailScreen> {
  String? _selectedUnitCode;

  static const Color primaryBlue = Color(0xFF005B96);

  void _handleUnitChanged(String? code) {
    setState(() {
      _selectedUnitCode = code;
    });
  }

  Future<void> _openSchedule() async {
    if (_selectedUnitCode == null) return;

    final available = widget.item.units.any(
      (unit) => unit.code == _selectedUnitCode && !unit.isBooked,
    );

    if (!available) return;

    // Buka halaman Jadwal Barang dan tunggu hasilnya.
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => InventoryScheduleScreen(
          item: widget.item,
          unitCode: _selectedUnitCode!,
        ),
      ),
    );

    // Jika berhasil ditambahkan ke keranjang,
    // tutup halaman Detail Barang juga.
    if (result == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),

      appBar: HomeAppBar(
        onMenuPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Menu sidebar akan dibuka.')),
          );
        },
        onSearchPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Fitur pencarian belum tersedia.')),
          );
        },
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.arrow_back,
                    color: Colors.black,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 2),
                const Text(
                  'Detail Barang',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            InventoryDetailCard(
              item: widget.item,
              selectedUnitCode: _selectedUnitCode,
              onUnitChanged: _handleUnitChanged,
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _selectedUnitCode == null ? null : _openSchedule,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade300,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Lihat Jadwal Barang',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
