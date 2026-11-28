import 'package:flutter/foundation.dart';

import '../../core/constants/app_assets.dart';
import '../../features/inventory/models/inventory_item.dart';
import '../../features/room/models/room.dart';
import '../../features/profile/views/screens/user_profile.dart';

const topFavoriteRooms = <Room>[
  Room(
    id: 'room-304',
    name: 'Ruang 304',
    capacityMin: 80,
    capacityMax: 100,
    imagePath: AppAssets.room304,
  ),
  Room(
    id: 'room-502',
    name: 'Ruang 502',
    capacityMin: 60,
    capacityMax: 80,
    imagePath: AppAssets.room502,
  ),
  Room(
    id: 'room-501',
    name: 'Ruang 501',
    capacityMin: 50,
    capacityMax: 150,
    imagePath: AppAssets.room501,
  ),
];

const topFavoriteItems = <InventoryItem>[
  InventoryItem(id: 'item-hdmi', name: 'Kabel HDMI', imagePath: AppAssets.hdmi),
  InventoryItem(
    id: 'item-sound-system',
    name: 'Sound system',
    imagePath: AppAssets.soundSystem,
  ),
  InventoryItem(
    id: 'item-wireless-mic',
    name: 'Mic wireless',
    imagePath: AppAssets.wirelessMic,
  ),
];

// Single Source of Truth profil pengguna aktif
final userProfileNotifier = ValueNotifier<UserProfile>(
  UserProfile(
    name: 'Muhammad Syafiq',
    email: 'syafiq@student.ub.ac.id',
    avatarPath: 'assets/images/profile/kimanveteran.png',
    gender: 'Laki Laki',
    birthDate: DateTime(2003, 5, 20),
    major: 'Teknologi Informasi',
    batch: '2022',
    phone: '081234567890',
  ),
);

// Daftar gedung dan data ruangan per lantai

// Daftar gedung
const buildingNames = <String>['BNI', 'Dieng', 'KP'];

// Helper untuk membuat daftar ruangan secara konsisten.
List<Room> _createRooms({
  required String buildingCode,
  required List<String> roomNumbers,
  required int capacityMin,
  required int capacityMax,
}) {
  return List.generate(roomNumbers.length, (index) {
    final number = roomNumbers[index];

    return Room(
      id: 'room-$buildingCode-$number',
      name: number == 'Sidang' ? 'Ruang Sidang' : 'Ruang $number',
      capacityMin: capacityMin,
      capacityMax: capacityMax,
      imagePath: [
        AppAssets.room304,
        AppAssets.room502,
        AppAssets.room501,
      ][index % 3],
    );
  });
}

// Seluruh data ruangan berdasarkan gedung dan lantai.
final Map<String, Map<String, List<Room>>> _buildingRooms = {
  // =====================================================
  // GEDUNG BNI
  // =====================================================
  'BNI': {
    'Basement': _createRooms(
      buildingCode: 'bni',
      roomNumbers: ['B01', 'B02', 'B03'],
      capacityMin: 20,
      capacityMax: 30,
    ),
    'Lantai 1': _createRooms(
      buildingCode: 'bni',
      roomNumbers: ['101', '102', '103'],
      capacityMin: 20,
      capacityMax: 30,
    ),
    'Lantai 2': _createRooms(
      buildingCode: 'bni',
      roomNumbers: ['201', '202', '203'],
      capacityMin: 20,
      capacityMax: 30,
    ),
    'Lantai 3': _createRooms(
      buildingCode: 'bni',
      roomNumbers: ['301', '302', '303'],
      capacityMin: 20,
      capacityMax: 30,
    ),
  },

  // =====================================================
  // GEDUNG DIENG
  // =====================================================
  'Dieng': {
    'Lantai 1': _createRooms(
      buildingCode: 'dieng',
      roomNumbers: ['101'],
      capacityMin: 50,
      capacityMax: 80,
    ),
    'Lantai 2': _createRooms(
      buildingCode: 'dieng',
      roomNumbers: ['201', '202', '203'],
      capacityMin: 20,
      capacityMax: 30,
    ),
    'Lantai 3': _createRooms(
      buildingCode: 'dieng',
      roomNumbers: ['301', '302', '303'],
      capacityMin: 50,
      capacityMax: 80,
    ),
    'Lantai 4': _createRooms(
      buildingCode: 'dieng',
      roomNumbers: ['401', '402', '403'],
      capacityMin: 50,
      capacityMax: 80,
    ),
    'Lantai 5': _createRooms(
      buildingCode: 'dieng',
      roomNumbers: ['501', '502', '503'],
      capacityMin: 20,
      capacityMax: 30,
    ),
    'Lantai 6': _createRooms(
      buildingCode: 'dieng',
      roomNumbers: ['601', '602', '603'],
      capacityMin: 20,
      capacityMax: 30,
    ),
    'Lantai 7': _createRooms(
      buildingCode: 'dieng',
      roomNumbers: ['701', '702', '703'],
      capacityMin: 20,
      capacityMax: 30,
    ),
  },

  // =====================================================
  // GEDUNG KP
  // =====================================================
  'KP': {
    'Lantai 2': _createRooms(
      buildingCode: 'kp',
      roomNumbers: ['201', '202', '203', '204'],
      capacityMin: 20,
      capacityMax: 30,
    ),
    'Lantai 3': _createRooms(
      buildingCode: 'kp',
      roomNumbers: ['301', '302', '303', '304', '305', '306'],
      capacityMin: 20,
      capacityMax: 30,
    ),
    'Lantai 4': _createRooms(
      buildingCode: 'kp',
      roomNumbers: ['Sidang'],
      capacityMin: 15,
      capacityMax: 20,
    ),
  },
};

// Mengambil seluruh data ruangan berdasarkan gedung.
Map<String, List<Room>> roomsByFloor(String buildingName) {
  final match = _buildingRooms.entries.firstWhere(
    (entry) => entry.key.toLowerCase() == buildingName.toLowerCase(),
    orElse: () => MapEntry(
      buildingName,
      const <String, List<Room>>{},
    ),
  );

  return match.value;
}

List<String> floorNamesOf(String buildingName) {
  return roomsByFloor(buildingName).keys.toList();
}