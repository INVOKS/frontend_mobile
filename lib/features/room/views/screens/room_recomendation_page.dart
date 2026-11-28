import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../models/room_recomendation.dart';
import 'room_detail.dart';
import 'room_schedule.dart';
class RoomRecommendationPage extends StatefulWidget {
  const RoomRecommendationPage({super.key});

  @override
  State<RoomRecommendationPage> createState() =>
      _RoomRecommendationPageState();
}

class _RoomRecommendationPageState
    extends State<RoomRecommendationPage> {
  final _participantsController = TextEditingController();
  List<RoomRecommendation> _results = [];
  bool _hasSearched = false;

  @override
  void dispose() {
    _participantsController.dispose();
    super.dispose();
  }

  void _findRooms() {
    final participants = int.tryParse(
      _participantsController.text.trim(),
    );

    if (participants == null || participants <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Masukkan jumlah peserta yang valid',
          ),
        ),
      );
      return;
    }

    setState(() {
      _results = [];
      _hasSearched = true;
    });
  }

  void _openRoom(RoomRecommendation result) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (detailContext) => RoomDetailScreen(
          room: result.room,
          buildingName: result.buildingName,
          floorName: result.floorName,
          onViewSchedule: () {
            Navigator.of(detailContext).push(
              MaterialPageRoute<void>(
                builder: (_) => RoomScheduleScreen(
                  room: result.room,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Rekomendasi Ruangan'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Smart Room Recommendation',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Masukkan jumlah peserta untuk mencari '
                'ruangan dengan kapasitas yang sesuai.',
              ),
              const SizedBox(height: 20),

              TextField(
                controller: _participantsController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Jumlah peserta',
                  hintText: 'Contoh: 30',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.people_outline),
                ),
              ),

              const SizedBox(height: 16),

              ElevatedButton.icon(
                onPressed: _findRooms,
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Cari Rekomendasi'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(14),
                ),
              ),

              const SizedBox(height: 24),

              if (_hasSearched) ...[
                Text(
                  'Hasil Rekomendasi (${_results.length})',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                if (_results.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Tidak ada ruangan dengan '
                        'kapasitas yang sesuai.',
                      ),
                    ),
                  ),

                for (final result in _results)
                  Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.meeting_room),
                      ),
                      title: Text(result.room.name),
                      subtitle: Text(
                        '${result.buildingName} - '
                        '${result.floorName}\n'
                        '${result.room.capacityLabel}\n'
                        'Skor kesesuaian kapasitas: '
                        '${(result.score * 100).toStringAsFixed(1)}%',
                      ),
                      isThreeLine: true,
                      trailing: const Icon(
                        Icons.chevron_right,
                      ),
                      onTap: () => _openRoom(result),
                    ),
                  ),
              ],
            ],
      ),
    );
  }
}
