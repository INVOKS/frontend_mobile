import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../home/views/widgets/home_app_bar.dart';
import '../../../sidebar/viewmodels/sidebar_controller.dart';
import '../../../sidebar/views/widgets/sidebar_overlay.dart';
import '../../../sidebar/sidebar_navigation.dart';
import '../../viewmodels/booking_history_controller.dart';
import '../widgets/booking_card.dart';
import '../widgets/booking_filter_dropdown.dart';
import '../widgets/booking_tab_bar.dart';
import '../widgets/item_booking_card.dart';
import 'booking_history_detail.dart';

export '../widgets/booking_filter_dropdown.dart' show BookingHistoryFilter;

class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({super.key, this.controller});

  final BookingHistoryController? controller;

  @override
  State<BookingHistoryScreen> createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen> {
  final SidebarController _sidebarController = SidebarController();
  late final BookingHistoryController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _sidebarController.selectMenu(4);
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? BookingHistoryController();
    _controller.addListener(_onChanged);
    _controller.loadRooms();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    _sidebarController.dispose();
    super.dispose();
  }

  void _handleMenuSelected(int index) {
    SidebarNavigation.navigate(
      context: context,
      controller: _sidebarController,
      index: index,
      currentIndex: 4,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabIndex = _controller.selectedTabIndex;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: HomeAppBar(
        onMenuPressed: _sidebarController.openSidebar,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              BookingTabBar(
                selectedIndex: tabIndex,
                onTabChanged: _controller.selectTab,
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _controller.refreshCurrentTab,
                  child: ListView(
                    key: ValueKey(tabIndex),
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: BookingFilterDropdown(
                          value: _controller.selectedFilter,
                          onChanged: _controller.setFilter,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (tabIndex == 0)
                        ..._buildRoomTabContent()
                      else
                        ..._buildItemTabContent(),
                    ],
                  ),
                ),
              ),
            ],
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

  List<Widget> _buildRoomTabContent() {
    switch (_controller.roomState) {
      case BookingHistoryLoadState.idle:
      case BookingHistoryLoadState.loading:
        return const [
          Padding(
            padding: EdgeInsets.symmetric(vertical: 60),
            child: Center(child: CircularProgressIndicator()),
          ),
        ];
      case BookingHistoryLoadState.error:
        return [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 45, horizontal: 16),
            child: Column(
              children: [
                Text(
                  _controller.roomError ??
                      'Gagal memuat riwayat peminjaman ruangan.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => _controller.loadRooms(force: true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ];
      case BookingHistoryLoadState.empty:
      case BookingHistoryLoadState.success:
        final filteredRooms = _controller.filteredRooms;
        if (filteredRooms.isEmpty) {
          return const [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 45),
              child: Center(
                child: Text('Belum ada riwayat peminjaman ruangan.'),
              ),
            ),
          ];
        }
        return [
          for (final booking in filteredRooms)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: BookingCard(
                booking: booking,
                onTap: booking.id > 0
                    ? () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => BookingHistoryDetailScreen.room(
                              roomBookingId: booking.id,
                              initialRoomBooking: booking,
                              onRoomUpdated: _controller.updateRoomInList,
                            ),
                          ),
                        );
                      }
                    : null,
              ),
            ),
        ];
    }
  }

  List<Widget> _buildItemTabContent() {
    switch (_controller.itemState) {
      case BookingHistoryLoadState.idle:
      case BookingHistoryLoadState.loading:
        return const [
          Padding(
            padding: EdgeInsets.symmetric(vertical: 60),
            child: Center(child: CircularProgressIndicator()),
          ),
        ];
      case BookingHistoryLoadState.error:
        return [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 45, horizontal: 16),
            child: Column(
              children: [
                Text(
                  _controller.itemError ??
                      'Gagal memuat riwayat peminjaman barang.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => _controller.loadItems(force: true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ];
      case BookingHistoryLoadState.empty:
      case BookingHistoryLoadState.success:
        final filteredItems = _controller.filteredItems;
        if (filteredItems.isEmpty) {
          return const [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 45),
              child: Center(
                child: Text('Belum ada riwayat peminjaman barang.'),
              ),
            ),
          ];
        }
        return [
          for (final booking in filteredItems)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: ItemBookingCard(
                booking: booking,
                onTap: booking.id > 0
                    ? () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => BookingHistoryDetailScreen.item(
                              itemBorrowingId: booking.id,
                              initialItemBorrowing: booking,
                              onItemUpdated: _controller.updateItemInList,
                            ),
                          ),
                        );
                      }
                    : null,
              ),
            ),
        ];
    }
  }
}
