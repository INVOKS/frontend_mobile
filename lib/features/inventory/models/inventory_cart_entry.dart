import 'inventory_item.dart';

class InventoryCartEntry {
  InventoryCartEntry({
    required this.item,
    required this.unitCode,
    InventoryUnit? unit,
    required Map<DateTime, List<int>> schedule,
  })  : unit = unit ??
            item.units
                .where((u) => u.code == unitCode)
                .cast<InventoryUnit?>()
                .firstOrNull,
        schedule = {
          for (final entry in schedule.entries)
            DateTime(
              entry.key.year,
              entry.key.month,
              entry.key.day,
            ): (List<int>.of(entry.value).toSet().toList()..sort()),
        };

  final InventoryItem item;
  final String unitCode;
  final InventoryUnit? unit;
  final Map<DateTime, List<int>> schedule;

  int get itemUnitId => unit?.id ?? 0;

  int get totalSlots {
    var count = 0;
    for (final hours in schedule.values) {
      count += hours.length;
    }
    return count;
  }

  /// Menghasilkan daftar slot per jam dalam format "YYYY-MM-DDTHH:mm" (WIB, tanpa "Z").
  List<String> buildSlotStrings() {
    final result = <String>[];
    final seen = <String>{};
    final dates = schedule.keys.toList()..sort();
    for (final date in dates) {
      final y = date.year.toString().padLeft(4, '0');
      final m = date.month.toString().padLeft(2, '0');
      final d = date.day.toString().padLeft(2, '0');
      final dateStr = '$y-$m-$d';
      final hours = (schedule[date] ?? const <int>[]).toSet().toList()..sort();
      for (final h in hours) {
        final slot = '${dateStr}T${h.toString().padLeft(2, '0')}:00';
        if (seen.add(slot)) {
          result.add(slot);
        }
      }
    }
    return result;
  }
}
