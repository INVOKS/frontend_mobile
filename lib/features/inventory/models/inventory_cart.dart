import 'inventory_cart_entry.dart';

class InventoryCart {
  final List<InventoryCartEntry> items;

  const InventoryCart({this.items = const []});

  int get count => items.length;

  bool get isEmpty => items.isEmpty;

  bool get isNotEmpty => items.isNotEmpty;

  InventoryCart copyWith({List<InventoryCartEntry>? items}) {
    return InventoryCart(
      items: items ?? this.items,
    );
  }
}
