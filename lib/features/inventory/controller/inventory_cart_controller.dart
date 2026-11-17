import 'package:flutter/foundation.dart';

import '../models/inventory_item.dart';

class InventoryCartEntry {
  InventoryCartEntry({
    required this.item,
    required this.unitCode,
    required Map<DateTime, List<int>> schedule,
  }) : schedule = {
         for (final entry in schedule.entries)
           DateTime(
             entry.key.year,
             entry.key.month,
             entry.key.day,
           ): List<int>.of(entry.value)
             ..sort(),
       };

  final InventoryItem item;
  final String unitCode;
  final Map<DateTime, List<int>> schedule;
}

class InventoryCartController extends ChangeNotifier {
  InventoryCartController._();

  static final InventoryCartController instance = InventoryCartController._();

  final List<InventoryCartEntry> _entries = [];

  List<InventoryCartEntry> get entries => List.unmodifiable(_entries);

  int get count => _entries.length;

  bool get isEmpty => _entries.isEmpty;

  void addOrUpdate({
    required InventoryItem item,
    required String unitCode,
    required Map<DateTime, List<int>> schedule,
  }) {
    if (schedule.isEmpty || schedule.values.any((hours) => hours.isEmpty)) {
      return;
    }

    final unitAvailable = item.units.any(
      (unit) => unit.code == unitCode && !unit.isBooked,
    );

    if (!unitAvailable) return;

    final entry = InventoryCartEntry(
      item: item,
      unitCode: unitCode,
      schedule: schedule,
    );

    final index = _entries.indexWhere(
      (existing) =>
          existing.item.id == item.id && existing.unitCode == unitCode,
    );

    if (index >= 0) {
      _entries[index] = entry;
    } else {
      _entries.add(entry);
    }

    notifyListeners();
  }

  void removeUnit(String itemId, String unitCode) {
    _entries.removeWhere(
      (entry) => entry.item.id == itemId && entry.unitCode == unitCode,
    );
    notifyListeners();
  }

  void clear() {
    _entries.clear();
    notifyListeners();
  }
}
