import 'package:flutter/material.dart';

import '../../../sidebar/sidebar.dart';
import '../../models/inventory_item.dart';
import '../../viewmodels/inventory_controller.dart';
import '../widgets/inventory_detail_card.dart';
import 'inventory_schedule.dart';

class InventoryDetailScreen extends StatefulWidget {
  const InventoryDetailScreen({
    super.key,
    this.itemId,
    this.item,
    this.controller,
  }) : assert(itemId != null || item != null);

  final int? itemId;
  final InventoryItem? item;
  final InventoryDetailController? controller;

  @override
  State<InventoryDetailScreen> createState() => _InventoryDetailScreenState();
}

class _InventoryDetailScreenState extends State<InventoryDetailScreen> {
  late final InventoryDetailController _controller;
  late final bool _ownsController;
  String? _selectedUnitCode;

  static const Color primaryBlue = Color(0xFF005B96);

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? InventoryDetailController();
    _controller.addListener(_onChanged);
    _controller.loadItem(widget.itemId, initialItem: widget.item);
  }

  void _onChanged() {
    if (!mounted) return;
    final currentItem = _controller.item;
    if (currentItem != null &&
        _selectedUnitCode != null &&
        !currentItem.units.any((u) => u.code == _selectedUnitCode)) {
      _selectedUnitCode = null;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _handleUnitChanged(String? code) {
    setState(() {
      _selectedUnitCode = code;
    });
  }

  Future<void> _openSchedule(InventoryItem item) async {
    if (_selectedUnitCode == null) return;

    final unit = item.units
        .where((u) => u.code == _selectedUnitCode && u.isSelectable)
        .firstOrNull;
    if (unit == null) return;

    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => InventoryScheduleScreen(
          item: item,
          unit: unit,
          unitCode: unit.code,
        ),
      ),
    );

    if (result == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = _controller.item;

    return SidebarScaffold(
      selectedMenuIndex: 2,
      currentRouteIndex: -1,
      backgroundColor: const Color(0xFFF8F8F8),
      body: _buildBody(item),
    );
  }

  Widget _buildBody(InventoryItem? item) {
    if (_controller.state == InventoryLoadState.loading && item == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_controller.state == InventoryLoadState.error && item == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _controller.errorMessage ?? 'Gagal memuat detail barang.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () =>
                    _controller.loadItem(widget.itemId, initialItem: widget.item),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (item == null) {
      return const Center(child: Text('Barang tidak ditemukan.'));
    }

    return SingleChildScrollView(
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
            item: item,
            selectedUnitCode: _selectedUnitCode,
            onUnitChanged: _handleUnitChanged,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed:
                  _selectedUnitCode == null ? null : () => _openSchedule(item),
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
    );
  }
}
