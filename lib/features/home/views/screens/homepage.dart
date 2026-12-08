import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../sidebar/viewmodels/sidebar_controller.dart';
import '../../../sidebar/views/widgets/sidebar_overlay.dart';
import '../../../sidebar/sidebar_navigation.dart';
import '../../../room/models/room.dart';
import '../../../room/views/screens/room_detail.dart';
import '../../../inventory/models/inventory_item.dart';
import '../../../inventory/views/screens/inventory_detail.dart';
import '../../viewmodels/home_controller.dart';
import '../widgets/favorite_item_card.dart';
import '../widgets/favorite_room_card.dart';
import '../widgets/hero_banner.dart';
import '../widgets/home_app_bar.dart';
import '../widgets/section_title.dart';
import '../widgets/floating_ai_button.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.controller});

  final HomeController? controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SidebarController _sidebarController = SidebarController();
  late final HomeController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _sidebarController.selectMenu(0);
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? HomeController();
    _controller.addListener(_onChanged);
    _controller.loadFavorites();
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
      currentIndex: 0,
    );
  }

  Future<void> _openFavoriteRoom(Room room) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RoomDetailScreen(
          roomId: room.numericId > 0 ? room.numericId : null,
          room: room,
          buildingName: room.building?.name ?? '',
          floorName: room.floorDisplayLabel,
        ),
      ),
    );
    if (mounted) {
      _controller.loadFavorites();
    }
  }

  Future<void> _openFavoriteItem(InventoryItem item) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InventoryDetailScreen(
          itemId: item.numericId > 0 ? item.numericId : null,
          item: item,
        ),
      ),
    );
    if (mounted) {
      _controller.loadFavorites();
    }
  }

  Widget _buildSkeletonList(double height) {
    return Column(
      children: List.generate(
        3,
        (index) => Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, index == 2 ? 0 : 16),
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoomSection() {
    switch (_controller.roomState) {
      case HomeSectionState.idle:
      case HomeSectionState.loading:
        return _buildSkeletonList(84);
      case HomeSectionState.error:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _controller.errorMessage ?? 'Gagal memuat daftar ruangan.',
                style: const TextStyle(color: Colors.black54, fontSize: 13),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => _controller.loadFavorites(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        );
      case HomeSectionState.empty:
        return const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Text(
            'Belum ada ruangan aktif.',
            style: TextStyle(color: Colors.black54, fontSize: 13),
          ),
        );
      case HomeSectionState.success:
        final rooms = _controller.rooms;
        final showRank = _controller.hasRankedRooms;
        return Column(
          children: List<Widget>.generate(
            rooms.length,
            (index) {
              final fav = rooms[index];
              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == rooms.length - 1 ? 0 : 16,
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _openFavoriteRoom(fav.room),
                  child: FavoriteRoomCard(
                    room: fav.room,
                    rank: showRank ? index + 1 : null,
                  ),
                ),
              );
            },
          ),
        );
    }
  }

  Widget _buildItemSection() {
    switch (_controller.itemState) {
      case HomeSectionState.idle:
      case HomeSectionState.loading:
        return _buildSkeletonList(78);
      case HomeSectionState.error:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _controller.errorMessage ?? 'Gagal memuat daftar barang.',
                style: const TextStyle(color: Colors.black54, fontSize: 13),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => _controller.loadFavorites(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        );
      case HomeSectionState.empty:
        return const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Text(
            'Belum ada barang aktif.',
            style: TextStyle(color: Colors.black54, fontSize: 13),
          ),
        );
      case HomeSectionState.success:
        final items = _controller.items;
        final showRank = _controller.hasRankedItems;
        return Column(
          children: List<Widget>.generate(
            items.length,
            (index) {
              final fav = items[index];
              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == items.length - 1 ? 0 : 16,
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _openFavoriteItem(fav.item),
                  child: FavoriteItemCard(
                    item: fav.item,
                    rank: showRank ? index + 1 : null,
                  ),
                ),
              );
            },
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final roomTitle = _controller.hasRankedRooms
        ? 'Top 3 Ruangan Favorit'
        : 'Ruangan Pilihan';
    final itemTitle = _controller.hasRankedItems
        ? 'Top 3 Barang Favorit'
        : 'Barang Pilihan';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: HomeAppBar(
        onMenuPressed: _sidebarController.openSidebar,
      ),
      body: SizedBox.expand(
        child: Stack(
          children: [
            Positioned.fill(
              child: RefreshIndicator(
                onRefresh: () => _controller.loadFavorites(),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const HeroBanner(),
                      const SizedBox(height: 24),
                      SectionTitle(title: roomTitle),
                      _buildRoomSection(),
                      const SizedBox(height: 28),
                      SectionTitle(title: itemTitle),
                      _buildItemSection(),
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 16,
              bottom: 20,
              child: FloatingAiButton(
                onPressed: () {
                  Navigator.of(context).pushNamed('/invoks-ai');
                },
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
      ),
    );
  }
}
