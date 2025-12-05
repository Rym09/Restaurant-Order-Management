import 'menu_item.dart';

class OrderItem {
  final int? id;
  final int orderId;
  final int menuItemId;
  final String? menuItemName;
  final double? menuItemPrice;
  final int quantity;
  final String? notes;
  final MenuItem? menuItem;

  OrderItem({
    this.id,
    required this.orderId,
    required this.menuItemId,
    this.menuItemName,
    this.menuItemPrice,
    this.quantity = 1,
    this.notes,
    this.menuItem,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    MenuItem? menuItem;
    if (json['menu_items'] != null) {
      menuItem = MenuItem.fromJson(json['menu_items']);
    }

    return OrderItem(
      id: json['id'],
      orderId: json['order_id'] ?? 0,
      menuItemId: json['menu_item_id'] ?? 0,
      menuItemName: menuItem?.name ?? json['menu_item_name'],
      menuItemPrice: menuItem?.price ?? (json['menu_item_price'] ?? 0).toDouble(),
      quantity: json['quantity'] ?? 1,
      notes: json['notes'],
      menuItem: menuItem,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'order_id': orderId,
      'menu_item_id': menuItemId,
      'quantity': quantity,
      'notes': notes,
    };
  }

  double get subtotal {
    final price = menuItem?.price ?? menuItemPrice ?? 0;
    return price * quantity;
  }

  OrderItem copyWith({
    int? id,
    int? orderId,
    int? menuItemId,
    String? menuItemName,
    double? menuItemPrice,
    int? quantity,
    String? notes,
    MenuItem? menuItem,
  }) {
    return OrderItem(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      menuItemId: menuItemId ?? this.menuItemId,
      menuItemName: menuItemName ?? this.menuItemName,
      menuItemPrice: menuItemPrice ?? this.menuItemPrice,
      quantity: quantity ?? this.quantity,
      notes: notes ?? this.notes,
      menuItem: menuItem ?? this.menuItem,
    );
  }
}
