import 'package:flutter/foundation.dart';

import 'package:fe_mobile/features/inventory/models/inventory_item.dart';
import 'package:fe_mobile/features/profile/models/user_profile.dart';
import 'package:fe_mobile/features/room/models/room.dart';

const topFavoriteRooms = <Room>[
  Room(
    id: 'room-304',
    name: 'Ruang 304',
    capacityMin: 80,
    capacityMax: 100,
    imagePath: '',
  ),
  Room(
    id: 'room-502',
    name: 'Ruang 502',
    capacityMin: 60,
    capacityMax: 80,
    imagePath: '',
  ),
  Room(
    id: 'room-501',
    name: 'Ruang 501',
    capacityMin: 50,
    capacityMax: 150,
    imagePath: '',
  ),
];

const topFavoriteItems = <InventoryItem>[
  InventoryItem(id: 'item-hdmi', name: 'Kabel HDMI', imagePath: ''),
  InventoryItem(
    id: 'item-sound-system',
    name: 'Sound system',
    imagePath: '',
  ),
  InventoryItem(
    id: 'item-wireless-mic',
    name: 'Mic wireless',
    imagePath: '',
  ),
];

final userProfileNotifier = ValueNotifier<UserProfile>(
  UserProfile(
    name: 'Muhammad Syafiq',
    email: 'syafiq@student.ub.ac.id',
    avatarPath: '',
    gender: 'Laki Laki',
    birthDate: DateTime(2003, 5, 20),
    major: 'Teknologi Informasi',
    batch: '2022',
    phone: '081234567890',
  ),
);

const buildingNames = <String>['BNI', 'Dieng', 'KP'];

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
      imagePath: '',
    );
  });
}

final Map<String, Map<String, List<Room>>> _buildingRooms = {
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
