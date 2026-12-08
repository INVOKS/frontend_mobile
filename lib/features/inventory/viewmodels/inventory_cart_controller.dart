import 'package:flutter/foundation.dart';
import '../models/inventory_cart.dart';
import '../models/inventory_cart_entry.dart';
import '../models/inventory_item.dart';
export '../models/inventory_cart.dart';
export '../models/inventory_cart_entry.dart';

class InventoryCartController extends ChangeNotifier {
  InventoryCartController._();

  @visibleForTesting
  InventoryCartController.forTesting();

  static final InventoryCartController instance = InventoryCartController._();

  static const int maxUnitsPerBorrowing = 20;
  static const int maxSlotsPerUnit = 50;

  InventoryCart _cart = const InventoryCart();

  InventoryCart get cart => _cart;

  /// Menambahkan atau memperbarui unit di keranjang.
  /// Mengembalikan null jika berhasil, atau pesan error jika melanggar aturan.
  String? addOrUpdate({
    required InventoryItem item,
    InventoryUnit? unit,
    required String unitCode,
    required Map<DateTime, List<int>> schedule,
  }) {
    if (schedule.isEmpty || schedule.values.any((hours) => hours.isEmpty)) {
      return 'Pilih minimal 1 tanggal dan 1 slot waktu.';
    }

    final resolvedUnit = unit ??
        item.units
            .where((u) => u.code == unitCode)
            .cast<InventoryUnit?>()
            .firstOrNull;

    if (resolvedUnit != null && !resolvedUnit.isSelectable) {
      return 'Unit tidak aktif atau tidak dalam kondisi baik.';
    }

    final entry = InventoryCartEntry(
      item: item,
      unit: resolvedUnit,
      unitCode: unitCode,
      schedule: schedule,
    );

    if (entry.totalSlots == 0) {
      return 'Pilih minimal 1 slot waktu.';
    }

    if (entry.totalSlots > maxSlotsPerUnit) {
      return 'Maksimal $maxSlotsPerUnit slot per unit.';
    }

    final currentList = List<InventoryCartEntry>.from(_cart.items);
    final index = currentList.indexWhere((existing) {
      if (entry.itemUnitId > 0 && existing.itemUnitId > 0) {
        return existing.itemUnitId == entry.itemUnitId;
      }
      return existing.item.id == item.id && existing.unitCode == unitCode;
    });

    if (index >= 0) {
      currentList[index] = entry;
    } else {
      if (currentList.length >= maxUnitsPerBorrowing) {
        return 'Maksimal $maxUnitsPerBorrowing unit barang per peminjaman.';
      }
      currentList.add(entry);
    }

    _cart = _cart.copyWith(items: currentList);
    notifyListeners();
    return null;
  }

  void removeUnit(String itemId, String unitCode, {int? itemUnitId}) {
    final currentList = List<InventoryCartEntry>.from(_cart.items)
      ..removeWhere((entry) {
        if (itemUnitId != null && itemUnitId > 0 && entry.itemUnitId > 0) {
          return entry.itemUnitId == itemUnitId;
        }
        return entry.item.id == itemId && entry.unitCode == unitCode;
      });

    _cart = _cart.copyWith(items: currentList);
    notifyListeners();
  }

  List<ItemBorrowingUnitRequest> buildBorrowingUnits() {
    return _cart.items
        .where((e) => e.itemUnitId > 0)
        .map(
          (e) => ItemBorrowingUnitRequest(
            itemUnitId: e.itemUnitId,
            slots: e.buildSlotStrings(),
          ),
        )
        .toList();
  }

  void clear() {
    _cart = const InventoryCart();
    notifyListeners();
  }
}
