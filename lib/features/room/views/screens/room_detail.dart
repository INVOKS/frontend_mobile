import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../home/views/widgets/home_app_bar.dart';
import '../../../sidebar/sidebar_navigation.dart';
import '../../../sidebar/viewmodels/sidebar_controller.dart';
import '../../../sidebar/views/widgets/sidebar_overlay.dart';
import '../../models/room.dart';
import '../../repositories/room_repository.dart';
import '../../viewmodels/room_controller.dart';
import 'room_schedule.dart';

class RoomDetailScreen extends StatefulWidget {
  const RoomDetailScreen({
    super.key,
    this.room,
    this.roomId,
    this.buildingName = '',
    this.floorName = '',
    this.onViewSchedule,
    this.repository,
  }) : assert(room != null || roomId != null, 'room atau roomId wajib diisi');

  final Room? room;
  final int? roomId;
  final String buildingName;
  final String floorName;
  final VoidCallback? onViewSchedule;
  final RoomRepository? repository;

  @override
  State<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends State<RoomDetailScreen> {
  final SidebarController _sidebarController = SidebarController();
  late final RoomDetailController _detailController;

  static const Color yellow = Color(0xFFFFD33D);

  @override
  void initState() {
    super.initState();
    _sidebarController.selectMenu(1);
    _detailController = RoomDetailController(repository: widget.repository);
    _detailController.addListener(_onDetailChanged);

    final targetId = widget.roomId ?? widget.room?.numericId ?? 0;
    _detailController.loadRoom(targetId, initialRoom: widget.room);
  }

  void _onDetailChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _detailController.removeListener(_onDetailChanged);
    _detailController.dispose();
    _sidebarController.dispose();
    super.dispose();
  }

  void _handleMenuSelected(int index) {
    SidebarNavigation.navigate(
      context: context,
      controller: _sidebarController,
      index: index,
      currentIndex: 1,
    );
  }

  void _openSchedule(Room room) {
    if (widget.onViewSchedule != null) {
      widget.onViewSchedule!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RoomScheduleScreen(room: room),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: HomeAppBar(
        onMenuPressed: _sidebarController.openSidebar,
      ),
      body: Stack(
        children: [
          _buildContent(),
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

  Widget _buildContent() {
    if (_detailController.state == RoomLoadState.loading &&
        _detailController.room == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_detailController.state == RoomLoadState.error &&
        _detailController.room == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _detailController.errorMessage ??
                    'Gagal memuat detail ruangan.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  final targetId = widget.roomId ?? widget.room?.numericId ?? 0;
                  _detailController.loadRoom(targetId, initialRoom: widget.room);
                },
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final room = _detailController.room ?? widget.room!;
    final buildingLabel =
        room.building?.name ?? (widget.buildingName.isNotEmpty ? widget.buildingName : '-');
    final floorLabel = room.floor.isNotEmpty
        ? room.floorDisplayLabel
        : (widget.floorName.isNotEmpty ? widget.floorName : '-');
    final descriptionText =
        (room.description != null && room.description!.isNotEmpty)
            ? room.description!
            : 'Ruangan ini dapat digunakan untuk mendukung kegiatan perkuliahan, pembelajaran, rapat, seminar, dan berbagai kegiatan akademik lainnya.';
    final facilityLabels = room.facilities.isNotEmpty
        ? room.facilities.map((f) => f.displayLabel).toList()
        : const <String>[];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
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
                    'Detail Ruangan',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Text(
                        room.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF171717),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: _buildRoomImage(room.effectiveImage),
                    ),
                    const SizedBox(height: 18),
                    _buildSectionTitle('Deskripsi Ruangan'),
                    const SizedBox(height: 7),
                    _buildInfoBox(descriptionText),
                    const SizedBox(height: 16),
                    _buildSectionTitle('Informasi Ruangan'),
                    const SizedBox(height: 7),
                    _buildInfoBox(
                      'Gedung: $buildingLabel\n'
                      'Lantai: $floorLabel\n'
                      'Kapasitas ruangan: ${room.capacityMin} - ${room.capacityMax} orang',
                    ),
                    const SizedBox(height: 16),
                    _buildSectionTitle('Fasilitas Ruangan'),
                    const SizedBox(height: 7),
                    _buildFacilityBox(facilityLabels),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () => _openSchedule(room),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: yellow,
                          foregroundColor: Colors.black,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                        child: const Text(
                          'Lihat Jadwal',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Color(0xFF171717),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoomImage(String imagePath) {
    final fallback = Container(
      height: 190,
      width: double.infinity,
      color: Colors.grey.shade200,
      alignment: Alignment.center,
      child: const Icon(
        Icons.meeting_room,
        size: 55,
        color: Colors.grey,
      ),
    );

    final trimmed = imagePath.trim();
    if (trimmed.isEmpty) return fallback;

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Image.network(
        trimmed,
        width: double.infinity,
        height: 190,
        fit: BoxFit.cover,
        loadingBuilder: (_, child, progress) =>
            progress == null ? child : fallback,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    return Image.asset(
      trimmed,
      width: double.infinity,
      height: 190,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: Color(0xFF171717),
      ),
    );
  }

  Widget _buildInfoBox(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFBDBDBD)),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          height: 1.45,
          color: Color(0xFF222222),
        ),
      ),
    );
  }

  Widget _buildFacilityBox(List<String> facilities) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFBDBDBD)),
        borderRadius: BorderRadius.circular(5),
      ),
      child: facilities.isEmpty
          ? const Text(
              'Belum ada data fasilitas.',
              style: TextStyle(fontSize: 13, color: Color(0xFF222222)),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: facilities.map((facility) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '• ',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF222222),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          facility,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF222222),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }
}
