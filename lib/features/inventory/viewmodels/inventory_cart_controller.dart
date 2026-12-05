import 'package:flutter/foundation.dart';
import '../models/inventory_cart.dart';
import '../models/inventory_cart_entry.dart';
import '../models/inventory_item.dart';
export '../models/inventory_cart.dart';
export '../models/inventory_cart_entry.dart';

class InventoryCartController extends ChangeNotifier {
  InventoryCartController._();

  static final InventoryCartController instance = InventoryCartController._();

  InventoryCart _cart = const InventoryCart();

  InventoryCart get cart => _cart;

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

    final currentList = List<InventoryCartEntry>.from(_cart.items);
    final index = currentList.indexWhere(
      (existing) =>
          existing.item.id == item.id && existing.unitCode == unitCode,
    );

    if (index >= 0) {
      currentList[index] = entry;
    } else {
      currentList.add(entry);
    }

    _cart = _cart.copyWith(items: currentList);
    notifyListeners();
  }

  void removeUnit(String itemId, String unitCode) {
    final currentList = List<InventoryCartEntry>.from(_cart.items)
      ..removeWhere(
        (entry) => entry.item.id == itemId && entry.unitCode == unitCode,
      );

    _cart = _cart.copyWith(items: currentList);
    notifyListeners();
  }

  void clear() {
    _cart = const InventoryCart();
    notifyListeners();
  }
}
