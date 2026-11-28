import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/services/dummy_data.dart';

import '../../../home/views/widgets/home_app_bar.dart';
import '../../../sidebar/viewmodels/sidebar_controller.dart';
import '../../../sidebar/views/widgets/sidebar_overlay.dart';
import '../../../sidebar/sidebar_navigation.dart';

import '../../models/room.dart';
import '../widgets/building_tab_bar.dart';
import '../widgets/floor_dropdown.dart';
import '../widgets/floor_header.dart';
import '../widgets/room_timeline_tile.dart';
import 'room_detail.dart';
import 'room_schedule.dart';
import 'room_recomendation_page.dart';

class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key});

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen>
    with TickerProviderStateMixin {
  late final TabController _tabController;

  final SidebarController _sidebarController = SidebarController();

  // Index menu "Ruangan" pada sidebar.
  static const int _kMenuIndexRooms = 1;

  // Menyimpan lantai terpilih untuk masing-masing gedung.
  // null = tampilkan semua lantai.
  final Map<int, String?> _selectedFloor = {};

  void _openRecommendations() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const RoomRecommendationPage(),
      ),
    );
  }

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: buildingNames.length, vsync: this);

    _tabController.addListener(_onTabChanged);

    // Tandai menu Ruangan sebagai menu aktif.
    _sidebarController.selectMenu(_kMenuIndexRooms);
  }

  void _onTabChanged() {
    // Jangan update saat animasi perpindahan tab masih berlangsung.
    if (_tabController.indexIsChanging) return;

    setState(() {
      // Reset filter lantai ketika user pindah gedung.
      _selectedFloor[_tabController.index] = null;
    });
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();

    _sidebarController.dispose();

    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Search
  // ---------------------------------------------------------------------------

  void _showSearchPlaceholder() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Fitur pencarian akan segera hadir.')),
    );
  }

  // ---------------------------------------------------------------------------
  // Sidebar navigation
  // ---------------------------------------------------------------------------

  void _onMenuSelected(int index) {
    SidebarNavigation.navigate(
      context: context,
      controller: _sidebarController,
      index: index,
      currentIndex: 1,
    );
  }

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.background,

          // -----------------------------------------------------------------
          // APP BAR
          // -----------------------------------------------------------------
          appBar: HomeAppBar(
            onMenuPressed: _sidebarController.openSidebar,
            onSearchPressed: _showSearchPlaceholder,
          ),

          // -----------------------------------------------------------------
          // BODY
          // -----------------------------------------------------------------
          body: Column(
            children: [
              // -------------------------------------------------------------
              // TAB GEDUNG
              // -------------------------------------------------------------

              BuildingTabBar(
                tabController: _tabController,
                labels: buildingNames,
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _openRecommendations,
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Cari Rekomendasi Ruangan'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ),

              // -------------------------------------------------------------
              // CONTENT PER GEDUNG
              // -------------------------------------------------------------
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: List<Widget>.generate(buildingNames.length, (
                    tabIndex,
                  ) {
                    final buildingName = buildingNames[tabIndex];

                    return _BuildingTabContent(
                      key: PageStorageKey<String>(buildingName),
                      buildingName: buildingName,
                      selectedFloor: _selectedFloor[tabIndex],
                      onFloorChanged: (floor) {
                        setState(() {
                          _selectedFloor[tabIndex] = floor;
                        });
                      },
                    );
                  }),
                ),
              ),
            ],
          ),
        ),

        // -----------------------------------------------------------------
        // SIDEBAR OVERLAY
        // -----------------------------------------------------------------
        Positioned.fill(
          top: MediaQuery.paddingOf(context).top + kToolbarHeight,
          child: SidebarOverlay(
            controller: _sidebarController,
            onMenuSelected: _onMenuSelected,
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// CONTENT UNTUK SATU GEDUNG
// =============================================================================

class _BuildingTabContent extends StatelessWidget {
  const _BuildingTabContent({
    super.key,
    required this.buildingName,
    required this.selectedFloor,
    required this.onFloorChanged,
  });

  final String buildingName;
  final String? selectedFloor;
  final ValueChanged<String?> onFloorChanged;

  @override
  Widget build(BuildContext context) {
    // Daftar lantai milik gedung aktif.
    final floorNames = floorNamesOf(buildingName);

    // Map:
    //
    // Basement -> [...]
    // Lantai 1 -> [...]
    // Lantai 2 -> [...]
    //
    final floorRoomsMap = roomsByFloor(buildingName);

    // Jika lantai tertentu dipilih, hanya tampilkan lantai tersebut.
    // Jika null, tampilkan seluruh lantai.
    final displayedFloors = selectedFloor == null
        ? floorNames
        : floorNames.where((floor) => floor == selectedFloor).toList();

    return CustomScrollView(
      slivers: [
        // -----------------------------------------------------------------
        // DROPDOWN PILIH LANTAI
        // -----------------------------------------------------------------

        SliverToBoxAdapter(
          child: FloorDropdown(
            value: selectedFloor,
            items: floorNames,
            onChanged: onFloorChanged,
          ),
        ),

        // -----------------------------------------------------------------
        // SECTION PER LANTAI
        // -----------------------------------------------------------------
        for (final floorName in displayedFloors) ...[
          // Banner kuning: Basement / Lantai 1 / Lantai 2 ...
          SliverToBoxAdapter(child: FloorHeader(floorName: floorName)),

          // Daftar kartu ruangan.
          _RoomFloorSliver(
            rooms: floorRoomsMap[floorName] ?? const <Room>[],
            buildingName: buildingName,
            floorName: floorName,
          ),
        ],

        // Padding bawah supaya item terakhir tidak terlalu mepet.
        const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
      ],
    );
  }
}

// =============================================================================
// LIST RUANGAN PER LANTAI
// =============================================================================

class _RoomFloorSliver extends StatelessWidget {
  const _RoomFloorSliver({
    required this.rooms,
    required this.buildingName,
    required this.floorName,
  });

  final List<Room> rooms;
  final String buildingName;
  final String floorName;

  @override
  Widget build(BuildContext context) {
    if (rooms.isEmpty) {
      return const SliverToBoxAdapter(
        child: SizedBox.shrink(),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final room = rooms[index];

          final TimelinePosition position;

          if (rooms.length == 1) {
            position = TimelinePosition.only;
          } else if (index == 0) {
            position = TimelinePosition.first;
          } else if (index == rooms.length - 1) {
            position = TimelinePosition.last;
          } else {
            position = TimelinePosition.middle;
          }

          return RoomTimelineTile(
            room: room,
            position: position,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => RoomDetailScreen(
                    room: room,
                    buildingName: buildingName,
                    floorName: floorName,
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
            },
          );
        },
        childCount: rooms.length,
      ),
    );
  }
}