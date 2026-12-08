import 'package:fe_mobile/features/inventory/models/inventory_item.dart';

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

final List<InventoryItem> electronicItems = [
  InventoryItem(
    id: 'EL001',
    name: 'Proyektor',
    imagePath: '',
    units: createDummyUnits('PY', bookedNumbers: [1]),
  ),
  InventoryItem(
    id: 'EL002',
    name: 'HDMI',
    imagePath: '',
    units: createDummyUnits('HDMI'),
  ),
  InventoryItem(
    id: 'EL003',
    name: 'Mic wireless',
    imagePath: '',
    units: createDummyUnits('MW'),
  ),
  InventoryItem(
    id: 'EL004',
    name: 'Sound',
    imagePath: '',
    units: createDummyUnits('SD'),
  ),
  InventoryItem(
    id: 'EL005',
    name: 'Kamera',
    imagePath: '',
    units: createDummyUnits('KM'),
  ),
  InventoryItem(
    id: 'EL006',
    name: 'Speaker',
    imagePath: '',
    units: createDummyUnits('SP'),
  ),
];

final List<InventoryItem> furnitureItems = [
  InventoryItem(
    id: 'FR001',
    name: 'Sofa',
    imagePath: '',
    units: createDummyUnits('SF', bookedNumbers: [1]),
  ),
  InventoryItem(
    id: 'FR002',
    name: 'Meja kelas',
    imagePath: '',
    units: createDummyUnits('MK'),
  ),
  InventoryItem(
    id: 'FR003',
    name: 'Kursi merah',
    imagePath: '',
    units: createDummyUnits('KR'),
  ),
  InventoryItem(
    id: 'FR004',
    name: 'Kursi kelas',
    imagePath: '',
    units: createDummyUnits('KK'),
  ),
  InventoryItem(
    id: 'FR005',
    name: 'Meja kecil',
    imagePath: '',
    units: createDummyUnits('MC'),
  ),
  InventoryItem(
    id: 'FR006',
    name: 'Tiang banner',
    imagePath: '',
    units: createDummyUnits('TB'),
  ),
];

final List<InventoryItem> allInventoryItems = [
  ...electronicItems,
  ...furnitureItems,
];
