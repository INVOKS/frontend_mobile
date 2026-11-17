import '../../features/inventory/models/inventory_item.dart';

// Membuat 3 unit inventaris untuk setiap jenis barang.
List<InventoryUnit> createDummyUnits(
  String prefix, {
  List<int> bookedNumbers = const [],
}) {
  return List.generate(3, (index) {
    final number = index + 1;

    return InventoryUnit(
      code: '${prefix}_$number',
      isBooked: bookedNumbers.contains(number),
    );
  });
}

// ==========================================
// INVENTARIS ELEKTRONIK
// ==========================================

final List<InventoryItem> electronicItems = [
  InventoryItem(
    id: 'EL001',
    name: 'Proyektor',
    imagePath: 'assets/images/items/proyektor.png',
    units: createDummyUnits('PY', bookedNumbers: [1]),
  ),
  InventoryItem(
    id: 'EL002',
    name: 'HDMI',
    imagePath: 'assets/images/items/hdmi.png',
    units: createDummyUnits('HDMI'),
  ),
  InventoryItem(
    id: 'EL003',
    name: 'Mic wireless',
    imagePath: 'assets/images/items/mic-wireless.png',
    units: createDummyUnits('MW'),
  ),
  InventoryItem(
    id: 'EL004',
    name: 'Sound',
    imagePath: 'assets/images/items/sound-system.png',
    units: createDummyUnits('SD'),
  ),
  InventoryItem(
    id: 'EL005',
    name: 'Kamera',
    imagePath: 'assets/images/items/camera.png',
    units: createDummyUnits('KM'),
  ),
  InventoryItem(
    id: 'EL006',
    name: 'Speaker',
    imagePath: 'assets/images/items/sound.png',
    units: createDummyUnits('SP'),
  ),
];

// ==========================================
// INVENTARIS FURNITUR
// ==========================================

final List<InventoryItem> furnitureItems = [
  InventoryItem(
    id: 'FR001',
    name: 'Sofa',
    imagePath: 'assets/images/items/sofa.png',
    units: createDummyUnits('SF', bookedNumbers: [1]),
  ),
  InventoryItem(
    id: 'FR002',
    name: 'Meja kelas',
    imagePath: 'assets/images/items/meja.png',
    units: createDummyUnits('MK'),
  ),
  InventoryItem(
    id: 'FR003',
    name: 'Kursi merah',
    imagePath: 'assets/images/items/kursimerah.png',
    units: createDummyUnits('KR'),
  ),
  InventoryItem(
    id: 'FR004',
    name: 'Kursi kelas',
    imagePath: 'assets/images/items/kursi.png',
    units: createDummyUnits('KK'),
  ),
  InventoryItem(
    id: 'FR005',
    name: 'Meja kecil',
    imagePath: 'assets/images/items/meja-bulat.png',
    units: createDummyUnits('MC'),
  ),
  InventoryItem(
    id: 'FR006',
    name: 'Tiang banner',
    imagePath: 'assets/images/items/tiang-banner.png',
    units: createDummyUnits('TB'),
  ),
];

// ==========================================
// SEMUA INVENTARIS
// ==========================================

final List<InventoryItem> allInventoryItems = [
  ...electronicItems,
  ...furnitureItems,
];
