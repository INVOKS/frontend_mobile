class InventoryUnit {
  const InventoryUnit({required this.code, this.isBooked = false});

  final String code;
  final bool isBooked;
}

class InventoryItem {
  const InventoryItem({
    required this.id,
    required this.name,
    required this.imagePath,
    this.units = const [],
  });

  final String id;
  final String name;
  final String imagePath;
  final List<InventoryUnit> units;

  int get totalUnits => units.length;

  int get availableUnits => units.where((unit) => !unit.isBooked).length;

  int get bookedUnits => units.where((unit) => unit.isBooked).length;
}
