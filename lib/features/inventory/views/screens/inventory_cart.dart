import 'package:flutter/material.dart';

import '../../../home/views/widgets/home_app_bar.dart';
import '../../../sidebar/views/widgets/sidebar.dart';
import '../../viewmodels/inventory_cart_controller.dart';
import 'inventory_booking_form.dart';
import 'inventory_schedule.dart';
import '../../../sidebar/sidebar_navigation.dart';

class InventoryCartScreen extends StatefulWidget {
  const InventoryCartScreen({super.key});

  @override
  State<InventoryCartScreen> createState() => _InventoryCartScreenState();
}

class _InventoryCartScreenState extends State<InventoryCartScreen> {
  final SidebarController _sidebarController = SidebarController();

  final _cartController = InventoryCartController.instance;

  static const yellow = Color(0xFFFFD33D);

  @override
  void initState() {
    super.initState();
    _sidebarController.selectMenu(5);
    _cartController.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _cartController.removeListener(_refresh);
    _sidebarController.dispose();
    super.dispose();
  }

  void _openBookingForm() {
    if (_cartController.cart.isEmpty) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InventoryCartBookingFormScreen(
          entries: _cartController.cart.items,
        ),
      ),
    );
  }

  void _editItem(InventoryCartEntry entry) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InventoryScheduleScreen(
          item: entry.item,
          unit: entry.unit,
          unitCode: entry.unitCode,
          initialSchedule: entry.schedule,
        ),
      ),
    );
  }

void _handleMenuSelected(int index) {
  SidebarNavigation.navigate(
    context: context,
    controller: _sidebarController,
    index: index,
    currentIndex: 5,
  );
}

  @override
  Widget build(BuildContext context) {
    // Kelompokkan unit berdasarkan jenis barang.
    final groups = <String, List<InventoryCartEntry>>{};

    for (final entry in _cartController.cart.items) {
      groups.putIfAbsent(entry.item.id, () => []).add(entry);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: HomeAppBar(
        onMenuPressed: _sidebarController.openSidebar,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 12),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    const Text(
                      'Keranjang Barang',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: groups.isEmpty
                    ? const Center(child: Text('Keranjang barang masih kosong'))
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 4,
                        ),
                        itemCount: groups.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final entries = groups.values.elementAt(index);

                          return _buildCartRow(entries);
                        },
                      ),
              ),
            ],
          ),

          Positioned(
            right: 22,
            bottom: 22,
            child: FloatingActionButton(
              heroTag: 'cart-next',
              backgroundColor: yellow,
              foregroundColor: Colors.black,
              onPressed: _cartController.cart.isEmpty ? null : _openBookingForm,
              child: const Icon(Icons.arrow_circle_right, size: 31),
            ),
          ),

          Positioned.fill(
            child: SidebarOverlay(
              controller: _sidebarController,
              onMenuSelected: _handleMenuSelected,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartRow(List<InventoryCartEntry> entries) {
    final item = entries.first.item;

    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: item.effectiveImage.isEmpty
                      ? const SizedBox(
                          height: 43,
                          width: 43,
                          child: Icon(Icons.inventory_2),
                        )
                      : item.isNetworkImage
                          ? Image.network(
                              item.effectiveImage,
                              height: 43,
                              width: 43,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const SizedBox(
                                height: 43,
                                width: 43,
                                child: Icon(Icons.inventory_2),
                              ),
                            )
                          : Image.asset(
                              item.effectiveImage,
                              height: 43,
                              width: 43,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const SizedBox(
                                height: 43,
                                width: 43,
                                child: Icon(Icons.inventory_2),
                              ),
                            ),
                ),
                const SizedBox(width: 9),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        entries.map((e) => e.unitCode).join(', '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10),
                      ),
                    ],
                  ),
                ),

                IconButton(
                  tooltip: 'Edit jadwal',
                  onPressed: () => _editItem(entries.first),
                  icon: const Icon(Icons.edit, size: 18),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(width: 12),

        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(7),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 6,
              ),
            ],
          ),
          child: Text(
            '${entries.length}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
