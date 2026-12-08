import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../home/views/widgets/home_app_bar.dart';
import '../../../sidebar/sidebar_navigation.dart';
import '../../../sidebar/viewmodels/sidebar_controller.dart';
import '../../../sidebar/views/widgets/sidebar_overlay.dart';
import '../../models/room.dart';
import '../../viewmodels/room_controller.dart';
import '../widgets/building_tab_bar.dart';
import '../widgets/floor_dropdown.dart';
import '../widgets/floor_header.dart';
import '../widgets/room_timeline_tile.dart';
import 'room_detail.dart';
import 'room_schedule.dart';

class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key, this.controller});

  final RoomListController? controller;

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen>
    with TickerProviderStateMixin {
  TabController? _tabController;
  final SidebarController _sidebarController = SidebarController();
  late final RoomListController _roomController;
  late final bool _ownsController;

  static const int _kMenuIndexRooms = 1;

  @override
  void initState() {
    super.initState();
    _sidebarController.selectMenu(_kMenuIndexRooms);
    _ownsController = widget.controller == null;
    _roomController = widget.controller ?? RoomListController();
    _roomController.addListener(_onRoomsChanged);
    _roomController.loadInitial();
  }

  void _onRoomsChanged() {
    if (!mounted) return;
    final buildings = _roomController.buildings;
    if (buildings.isNotEmpty &&
        (_tabController == null ||
            _tabController!.length != buildings.length)) {
      _tabController?.removeListener(_onTabChanged);
      _tabController?.dispose();
      _tabController = TabController(length: buildings.length, vsync: this);
      _tabController!.addListener(_onTabChanged);
    }
    setState(() {});
  }

  void _onTabChanged() {
    final controller = _tabController;
    if (controller == null || controller.indexIsChanging) return;
    final buildings = _roomController.buildings;
    if (controller.index >= 0 && controller.index < buildings.length) {
      _roomController.selectBuilding(buildings[controller.index].id);
    }
  }

  @override
  void dispose() {
    _tabController?.removeListener(_onTabChanged);
    _tabController?.dispose();
    _roomController.removeListener(_onRoomsChanged);
    if (_ownsController) {
      _roomController.dispose();
    }
    _sidebarController.dispose();
    super.dispose();
  }

  void _onMenuSelected(int index) {
    SidebarNavigation.navigate(
      context: context,
      controller: _sidebarController,
      index: index,
      currentIndex: 1,
    );
  }

  @override
  Widget build(BuildContext context) {
    final buildings = _roomController.buildings;
    final tabController = _tabController;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.background,
          appBar: HomeAppBar(
            onMenuPressed: _sidebarController.openSidebar,
          ),
          body: _buildBody(buildings, tabController),
        ),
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

  Widget _buildBody(List<Building> buildings, TabController? tabController) {
    if (_roomController.state == RoomLoadState.loading && buildings.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_roomController.state == RoomLoadState.error && buildings.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _roomController.errorMessage ?? 'Gagal memuat daftar ruangan.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _roomController.retry,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (buildings.isEmpty || tabController == null) {
      return const Center(child: Text('Belum ada gedung aktif.'));
    }

    return Column(
      children: [
        BuildingTabBar(
          tabController: tabController,
          labels: buildings.map((b) => b.name).toList(),
        ),
        Expanded(
          child: TabBarView(
            controller: tabController,
            children: buildings.map((building) {
              return _BuildingTabContent(
                key: PageStorageKey<int>(building.id),
                buildingName: building.name,
                controller: _roomController,
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _BuildingTabContent extends StatelessWidget {
  const _BuildingTabContent({
    super.key,
    required this.buildingName,
    required this.controller,
  });

  final String buildingName;
  final RoomListController controller;

  @override
  Widget build(BuildContext context) {
    final floorNames = controller.availableFloors;
    final selectedFloor = controller.selectedFloor;

    if (controller.state == RoomLoadState.loading) {
      return CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: FloorDropdown(
              value: selectedFloor,
              items: floorNames,
              onChanged: controller.selectFloor,
            ),
          ),
          const SliverFillRemaining(
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      );
    }

    if (controller.state == RoomLoadState.error) {
      return CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: FloorDropdown(
              value: selectedFloor,
              items: floorNames,
              onChanged: controller.selectFloor,
            ),
          ),
          SliverFillRemaining(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      controller.errorMessage ?? 'Gagal memuat daftar ruangan.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: controller.retry,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (controller.state == RoomLoadState.empty || controller.rooms.isEmpty) {
      return CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: FloorDropdown(
              value: selectedFloor,
              items: floorNames,
              onChanged: controller.selectFloor,
            ),
          ),
          const SliverFillRemaining(
            child: Center(
              child: Text('Belum ada ruangan tersedia di gedung ini.'),
            ),
          ),
        ],
      );
    }

    final grouped = controller.groupedRoomsByFloor;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: FloorDropdown(
            value: selectedFloor,
            items: floorNames,
            onChanged: controller.selectFloor,
          ),
        ),
        for (final entry in grouped.entries) ...[
          SliverToBoxAdapter(child: FloorHeader(floorName: entry.key)),
          _RoomFloorSliver(
            rooms: entry.value,
            buildingName: buildingName,
            floorName: entry.key,
          ),
        ],
        const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
      ],
    );
  }
}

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
                MaterialPageRoute<void>(
                  builder: (_) => RoomDetailScreen(
                    roomId: room.numericId > 0 ? room.numericId : null,
                    room: room,
                    buildingName: room.building?.name ?? buildingName,
                    floorName: room.floorDisplayLabel,
                    onViewSchedule: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => RoomScheduleScreen(room: room),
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
