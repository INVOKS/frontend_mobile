import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../features/home/widgets/home_app_bar.dart';
import '../../../features/sidebar/controller/sidebar_controller.dart';
import '../../../features/sidebar/widgets/sidebar_overlay.dart';
import '../../../features/sidebar/sidebar_navigation.dart';
import '../models/room.dart';

class RoomDetailScreen extends StatefulWidget {
  const RoomDetailScreen({
    super.key,
    required this.room,
    required this.buildingName,
    required this.floorName,
    required this.onViewSchedule,
  });

  final Room room;
  final String buildingName;
  final String floorName;
  final VoidCallback onViewSchedule;

  @override
  State<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends State<RoomDetailScreen> {
  final SidebarController _sidebarController = SidebarController();

  static const Color yellow = Color(0xFFFFD33D);

  bool get _isMeetingRoom =>
      widget.room.name.toLowerCase().contains('sidang');

  @override
  void initState() {
    super.initState();
    _sidebarController.selectMenu(1);
  }

  @override
  void dispose() {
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

  String get _description {
    if (_isMeetingRoom) {
      return 'Ruang sidang merupakan fasilitas yang disediakan '
          'untuk mendukung pelaksanaan sidang akademik, ujian, '
          'seminar, serta kegiatan evaluasi dan presentasi '
          'yang membutuhkan suasana formal dan kondusif.';
    }

    return 'Ruangan ini dapat digunakan untuk mendukung '
        'kegiatan perkuliahan, pembelajaran, rapat, seminar, '
        'dan berbagai kegiatan akademik lainnya. '
        'Fasilitas ruangan disediakan untuk menunjang '
        'kenyamanan dan kelancaran kegiatan.';
  }

  List<String> get _facilities {
    if (_isMeetingRoom) {
      return [
        'Meja sidang',
        'Kursi peserta',
        'Kursi penguji',
        'LCD proyektor',
        'Layar proyektor',
        'AC',
      ];
    }

    return [
      'Papan tulis',
      'Meja',
      'Kursi',
      'LCD proyektor',
      'Layar proyektor',
      'AC',
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: HomeAppBar(
        onMenuPressed: _sidebarController.openSidebar,
        onSearchPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Fitur pencarian akan segera hadir.'),
            ),
          );
        },
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    // Tombol kembali dan informasi lantai.
                    // Header Detail Ruangan.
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

                    // Kartu utama detail ruangan.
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
                          // Nama ruangan.
                          Center(
                            child: Text(
                              widget.room.name,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF171717),
                              ),
                            ),
                          ),

                          const SizedBox(height: 14),

                          // Foto ruangan.
                          ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: Image.asset(
                              widget.room.imagePath,
                              width: double.infinity,
                              height: 190,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                height: 190,
                                color: Colors.grey.shade200,
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.meeting_room,
                                  size: 55,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 18),

                          // Deskripsi ruangan.
                          _buildSectionTitle('Deskripsi Ruangan'),
                          const SizedBox(height: 7),
                          _buildInfoBox(_description),

                          const SizedBox(height: 16),

                          // Informasi ruangan.
                          _buildSectionTitle('Informasi Ruangan'),
                          const SizedBox(height: 7),
                          _buildInfoBox(
                            'Gedung: ${widget.buildingName}\n'
                            'Lantai: ${widget.floorName}\n'
                            'Kapasitas ruangan: '
                            '${widget.room.capacityMin} - '
                            '${widget.room.capacityMax} orang',
                          ),

                          const SizedBox(height: 16),

                          // Fasilitas ruangan.
                          _buildSectionTitle('Fasilitas Ruangan'),
                          const SizedBox(height: 7),
                          _buildFacilityBox(),

                          const SizedBox(height: 18),

                          // Tombol menuju jadwal.
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              onPressed: widget.onViewSchedule,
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
          ),

          // Sidebar.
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

  // Judul setiap bagian.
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

  // Kotak deskripsi dan informasi.
  Widget _buildInfoBox(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        border: Border.all(
          color: const Color(0xFFBDBDBD),
        ),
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

  // Daftar fasilitas ruangan.
  Widget _buildFacilityBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        border: Border.all(
          color: const Color(0xFFBDBDBD),
        ),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _facilities.map((facility) {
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
