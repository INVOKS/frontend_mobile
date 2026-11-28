import 'package:flutter/material.dart';

import '../../../../data/repositories/inventory_dummy.dart';
import '../../../home/views/widgets/home_app_bar.dart';
import '../../../sidebar/views/widgets/sidebar.dart';
import '../../models/inventory_item.dart';
import 'inventory_detail.dart';
import '../../viewmodels/inventory_cart_controller.dart';
import 'inventory_cart.dart';
import '../../../sidebar/sidebar_navigation.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  final SidebarController _sidebarController = SidebarController();

  // Sesuai Figma: Furnitur di kiri, Elektronik di kanan.
  int _selectedTab = 1;

  static const Color primaryBlue = Color(0xFF005B96);
  static const Color activeLine = Color(0xFF424242);
  static const Color inactiveLine = Color(0xFFCCCCCC);

  @override
  void initState() {
    super.initState();
    _sidebarController.selectMenu(2);
  }

  @override
  void dispose() {
    _sidebarController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _handleMenuSelected(int index) {
    SidebarNavigation.navigate(
      context: context,
      controller: _sidebarController,
      index: index,
      currentIndex: 2,
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<InventoryItem> items = _selectedTab == 0
        ? furnitureItems
        : electronicItems;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: HomeAppBar(
        onMenuPressed: _sidebarController.openSidebar,
        onSearchPressed: () {
          _showMessage('Fitur pencarian belum tersedia.');
        },
      ),

      body: Stack(
        children: [
          // 1. TAMPILAN BARANG YANG SUDAH ADA
          Column(
            children: [
              _buildCategoryTabs(),
              Expanded(
                child: GridView.builder(
                  key: ValueKey(_selectedTab),
                  padding: const EdgeInsets.fromLTRB(26, 24, 26, 100),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 24,
                    mainAxisSpacing: 22,
                    childAspectRatio: 0.84,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    return _buildItemCard(items[index]);
                  },
                ),
              ),
            ],
          ),

          // 2. IKON KERANJANG DI POJOK KANAN BAWAH
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: AnimatedBuilder(
              animation: InventoryCartController.instance,
              builder: (context, child) {
                final cart = InventoryCartController.instance;
                final hasItems = cart.count > 0;

                final itemNames = cart.entries
                    .map((entry) => entry.item.name)
                    .toSet()
                    .toList();

                final displayText = itemNames.length > 2
                    ? itemNames.take(2).join(', ')
                    : itemNames.join(', ');

                void openCart() {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const InventoryCartScreen(),
                    ),
                  );
                }

                return Row(
                  children: [
                    if (hasItems)
                      Expanded(
                        child: Material(
                          color: const Color(0xFFFFD744),
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: openCart,
                            child: SizedBox(
                              height: 48,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      displayText,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      itemNames.length > 2
                                          ? 'Lihat selengkapnya...'
                                          : '${itemNames.length} jenis barang',
                                      style: const TextStyle(
                                        fontSize: 9,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      const Spacer(),

                    if (hasItems) const SizedBox(width: 10),

                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Material(
                          color: const Color(0xFFFFD744),
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: openCart,
                            child: const SizedBox(
                              width: 48,
                              height: 48,
                              child: Icon(
                                Icons.shopping_bag,
                                color: Colors.black,
                                size: 26,
                              ),
                            ),
                          ),
                        ),

                        if (hasItems)
                          Positioned(
                            right: -4,
                            top: -5,
                            child: Container(
                              width: 19,
                              height: 19,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.red),
                              ),
                              child: Text(
                                '${cart.count}',
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),

          // Sidebar tetap paling akhir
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

  Widget _buildCategoryTabs() {
    return Row(
      children: [_buildTab('FURNITUR', 0), _buildTab('ELEKTRONIK', 1)],
    );
  }

  Widget _buildTab(String title, int index) {
    final bool isSelected = _selectedTab == index;

    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedTab = index;
          });
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 45,
              child: Center(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? activeLine : Colors.grey,
                  ),
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 5,
              color: isSelected ? activeLine : inactiveLine,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemCard(InventoryItem item) {
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => InventoryDetailScreen(item: item),
          ),
        );
      },
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: Container(
                color: const Color(0xFFF0F0F0),
                child: item.imagePath.isNotEmpty
                    ? Image.asset(
                        item.imagePath,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return _buildPlaceholder();
                        },
                      )
                    : _buildPlaceholder(),
              ),
            ),
          ),

          const SizedBox(height: 7),

          Container(
            constraints: const BoxConstraints(minWidth: 65),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF333333),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder() {
    return const Center(
      child: Icon(Icons.inventory_2_outlined, color: primaryBlue, size: 45),
    );
  }
}
