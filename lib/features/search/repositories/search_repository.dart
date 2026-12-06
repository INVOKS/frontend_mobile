import '../../../data/repositories/inventory_dummy.dart';
import '../../../data/services/dummy_data.dart';
import '../../inventory/models/inventory_item.dart';
import '../models/search_result.dart';

abstract class SearchRepository {
  Future<List<SearchResult>> search({
    required String query,
    SearchFilter filter = SearchFilter.all,
  });
}

class DummySearchRepository implements SearchRepository {
  @override
  Future<List<SearchResult>> search({
    required String query,
    SearchFilter filter = SearchFilter.all,
  }) async {
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) {
      return const [];
    }

    final results = <SearchResult>[];

    if (filter == SearchFilter.all || filter == SearchFilter.inventory) {
      void collectItems(List<InventoryItem> items, String category) {
        for (final item in items) {
          final unitCodes = item.units.map((u) => u.code).join(' ');
          final searchable = '${item.name} $category $unitCodes'.toLowerCase();

          if (searchable.contains(normalizedQuery)) {
            results.add(
              SearchResult(
                type: SearchResultType.inventory,
                id: item.id,
                title: item.name,
                subtitle:
                    '$category • ${item.availableUnits}/${item.totalUnits} unit tersedia',
                imagePath: item.imagePath,
                categoryLabel: category,
                inventoryItem: item,
              ),
            );
          }
        }
      }

      collectItems(electronicItems, 'Elektronik');
      collectItems(furnitureItems, 'Furnitur');
    }

    if (filter == SearchFilter.all || filter == SearchFilter.room) {
      for (final building in buildingNames) {
        final floors = roomsByFloor(building);
        for (final floorEntry in floors.entries) {
          final floorName = floorEntry.key;
          for (final room in floorEntry.value) {
            final shortName = room.name.replaceFirst('Ruang ', '');
            final searchable =
                '$building ${room.name} $building $shortName $floorName ${room.capacityLabel}'
                    .toLowerCase();

            if (searchable.contains(normalizedQuery)) {
              results.add(
                SearchResult(
                  type: SearchResultType.room,
                  id: room.id,
                  title: room.name,
                  subtitle: room.capacityLabel,
                  imagePath: room.imagePath,
                  categoryLabel: '$building • $floorName',
                  room: room,
                  buildingName: building,
                  floorName: floorName,
                ),
              );
            }
          }
        }
      }
    }

    return results;
  }
}
