import 'inventory_item.dart';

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
