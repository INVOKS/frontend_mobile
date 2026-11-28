import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/repositories/booking_history_dummy.dart';
import '../../../../data/repositories/item_booking_history_dummy.dart';

import '../../../home/views/widgets/home_app_bar.dart';
import '../../../sidebar/viewmodels/sidebar_controller.dart';
import '../../../sidebar/views/widgets/sidebar_overlay.dart';
import '../../../sidebar/sidebar_navigation.dart';

import '../../models/booking_history.dart';
import '../widgets/booking_card.dart';
import '../widgets/booking_filter_dropdown.dart';
import '../widgets/booking_tab_bar.dart';
import '../widgets/item_booking_card.dart';

export '../widgets/booking_filter_dropdown.dart' show BookingHistoryFilter;

class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({super.key});

  @override
  State<BookingHistoryScreen> createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen> {
  final SidebarController _sidebarController = SidebarController();

  BookingHistoryFilter _selectedFilter = BookingHistoryFilter.all;

  int _selectedTabIndex = 0;

  @override
  void initState() {
    super.initState();

    // Riwayat adalah menu index 4 pada sidebar.
    _sidebarController.selectMenu(4);
  }

  @override
  void dispose() {
    _sidebarController.dispose();
    super.dispose();
  }

  void _showSearchPlaceholder() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Halaman pencarian akan segera hadir.')),
    );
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
    // =====================================
    // FILTER RIWAYAT BOOKING RUANGAN
    // =====================================

    final filteredRooms = roomBookingHistoryDummy.where((booking) {
      return _selectedFilter == BookingHistoryFilter.all ||
          (_selectedFilter == BookingHistoryFilter.upcoming &&
              booking.status == BookingStatus.upcoming) ||
          (_selectedFilter == BookingHistoryFilter.completed &&
              booking.status == BookingStatus.completed);
    }).toList();

    // =====================================
    // FILTER RIWAYAT BOOKING BARANG
    // =====================================

    final filteredItems = itemBookingHistoryDummy.where((booking) {
      return _selectedFilter == BookingHistoryFilter.all ||
          (_selectedFilter == BookingHistoryFilter.upcoming &&
              booking.status == BookingStatus.upcoming) ||
          (_selectedFilter == BookingHistoryFilter.completed &&
              booking.status == BookingStatus.completed);
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,

      // Navbar INVOKS
      appBar: HomeAppBar(
        onMenuPressed: _sidebarController.openSidebar,
        onSearchPressed: _showSearchPlaceholder,
      ),

      body: Stack(
        children: [
          Column(
            children: [
              // =====================================
              // TAB RUANGAN DAN BARANG
              // =====================================

              BookingTabBar(
                selectedIndex: _selectedTabIndex,
                onTabChanged: (index) {
                  setState(() {
                    _selectedTabIndex = index;

                    // Reset filter ketika pindah tab.
                    _selectedFilter = BookingHistoryFilter.all;
                  });
                },
              ),

              Expanded(
                child: ListView(
                  key: ValueKey(_selectedTabIndex),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),

                  children: [
                    // =====================================
                    // DROPDOWN FILTER
                    // =====================================

                    Align(
                      alignment: Alignment.centerRight,
                      child: BookingFilterDropdown(
                        value: _selectedFilter,
                        onChanged: (filter) {
                          setState(() {
                            _selectedFilter = filter;
                          });
                        },
                      ),
                    ),

                    const SizedBox(height: 12),

                    // =====================================
                    // RIWAYAT BOOKING RUANGAN
                    // =====================================
                    if (_selectedTabIndex == 0) ...[
                      if (filteredRooms.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 45),
                          child: Center(
                            child: Text('Tidak ada riwayat booking ruangan.'),
                          ),
                        )
                      else
                        for (final booking in filteredRooms)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: BookingCard(booking: booking),
                          ),
                    ]
                    // =====================================
                    // RIWAYAT BOOKING BARANG
                    // =====================================
                    else ...[
                      if (filteredItems.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 45),
                          child: Center(
                            child: Text('Tidak ada riwayat booking barang.'),
                          ),
                        )
                      else
                        for (final booking in filteredItems)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: ItemBookingCard(booking: booking),
                          ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          // =====================================
          // SIDEBAR INVOKS
          // =====================================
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
}
