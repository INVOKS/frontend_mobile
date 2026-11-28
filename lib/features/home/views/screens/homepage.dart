import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/services/dummy_data.dart';

import '../../../sidebar/viewmodels/sidebar_controller.dart';
import '../../../sidebar/views/widgets/sidebar_overlay.dart';
import '../../../sidebar/sidebar_navigation.dart';

import '../../../room/models/room.dart';
import '../../../room/views/screens/room_detail.dart';
import '../../../room/views/screens/room_schedule.dart';

import '../../../inventory/models/inventory_item.dart';
import '../../../inventory/views/screens/inventory_detail.dart';

import '../widgets/favorite_item_card.dart';
import '../widgets/favorite_room_card.dart';
import '../widgets/hero_banner.dart';
import '../widgets/home_app_bar.dart';
import '../widgets/section_title.dart';
import '../widgets/floating_ai_button.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SidebarController _sidebarController = SidebarController();

  @override
  void initState() {
    super.initState();
    _sidebarController.selectMenu(0);
  }

  @override
  void dispose() {
    _sidebarController.dispose();
    super.dispose();
  }

  void _showSearchPlaceholder() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Halaman pencarian akan segera hadir.'),
      ),
    );
  }

  void _handleMenuSelected(int index) {
    SidebarNavigation.navigate(
      context: context,
      controller: _sidebarController,
      index: index,
      currentIndex: 0,
    );
  }

  // ============================================================
  // NAVIGASI DETAIL RUANGAN FAVORIT
  // ============================================================

  void _openFavoriteRoom(Room room) {
    // Lokasi masing-masing ruangan favorit.
    final locations = {
      'room-304': {
        'building': 'KP',
        'floor': 'Lantai 3',
      },
      'room-502': {
        'building': 'Dieng',
        'floor': 'Lantai 5',
      },
      'room-501': {
        'building': 'Dieng',
        'floor': 'Lantai 5',
      },
    };

    final location = locations[room.id];

    if (location == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lokasi ruangan belum tersedia.'),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RoomDetailScreen(
          room: room,
          buildingName: location['building']!,
          floorName: location['floor']!,
          onViewSchedule: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => RoomScheduleScreen(
                  room: room,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ============================================================
  // NAVIGASI DETAIL BARANG FAVORIT
  // ============================================================

  void _openFavoriteItem(InventoryItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InventoryDetailScreen(
          item: item,
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      appBar: HomeAppBar(
        onMenuPressed: _sidebarController.openSidebar,
        onSearchPressed: _showSearchPlaceholder,
      ),

      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const HeroBanner(),

                const SizedBox(height: 24),

                // ==================================================
                // TOP 3 RUANGAN FAVORIT
                // ==================================================

                const SectionTitle(
                  title: 'Top 3 Ruangan Favorit',
                ),

                ...List<Widget>.generate(
                  topFavoriteRooms.length,
                  (index) {
                    final room = topFavoriteRooms[index];

                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: index == topFavoriteRooms.length - 1
                            ? 0
                            : 16,
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _openFavoriteRoom(room),
                        child: FavoriteRoomCard(
                          room: room,
                          rank: index + 1,
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 28),

                // ==================================================
                // TOP 3 BARANG FAVORIT
                // ==================================================

                const SectionTitle(
                  title: 'Top 3 Barang Favorit',
                ),

                ...List<Widget>.generate(
                  topFavoriteItems.length,
                  (index) {
                    final item = topFavoriteItems[index];

                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: index == topFavoriteItems.length - 1
                            ? 0
                            : 16,
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _openFavoriteItem(item),
                        child: FavoriteItemCard(
                          item: item,
                          rank: index + 1,
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 80),
              ],
            ),
          ),

          // ======================================================
          // FLOATING INVOKS AI BUTTON
          // ======================================================
          Positioned(
            right: 16,
            bottom: 20,
            child: FloatingAiButton(
              onPressed: () {
                Navigator.of(context).pushNamed('/invoks-ai');
              },
            ),
          ),

          // ======================================================
          // SIDEBAR
          // ======================================================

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
