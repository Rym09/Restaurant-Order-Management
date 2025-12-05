import 'order_item.dart';

enum OrderStatus { pending, inProgress, completed, cancelled }

class Order {
  final int? id;
  final int tableId;
  final String? tableNumber;
  final DateTime createdAt;
  final DateTime? completedAt;
  final OrderStatus status;
  final List<OrderItem> items;
  final double? totalAmount;

  Order({
    this.id,
    required this.tableId,
    this.tableNumber,
    DateTime? createdAt,
    this.completedAt,
    this.status = OrderStatus.pending,
    this.items = const [],
    this.totalAmount,
  }) : createdAt = createdAt ?? DateTime.now();

  factory Order.fromJson(Map<String, dynamic> json) {
    List<OrderItem> orderItems = [];
    if (json['order_items'] != null) {
      orderItems = (json['order_items'] as List)
          .map((item) => OrderItem.fromJson(item))
          .toList();
    }

    return Order(
      id: json['id'],
      tableId: json['table_id'] ?? 0,
      tableNumber: json['tables']?['table_number'],
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'])
          : null,
      status: OrderStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => OrderStatus.pending,
      ),
      items: orderItems,
      totalAmount: (json['total_amount'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'table_id': tableId,
      'created_at': createdAt.toIso8601String(),
      if (completedAt != null) 'completed_at': completedAt!.toIso8601String(),
      'status': status.name,
      'total_amount': calculateTotal(),
    };
  }

  double calculateTotal() {
    if (items.isEmpty) return totalAmount ?? 0;
    return items.fold(0.0, (sum, item) => sum + item.subtotal);
  }

  Order copyWith({
    int? id,
    int? tableId,
    String? tableNumber,
    DateTime? createdAt,
    DateTime? completedAt,
    OrderStatus? status,
    List<OrderItem>? items,
    double? totalAmount,
  }) {
    return Order(
      id: id ?? this.id,
      tableId: tableId ?? this.tableId,
      tableNumber: tableNumber ?? this.tableNumber,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      status: status ?? this.status,
      items: items ?? this.items,
      totalAmount: totalAmount ?? this.totalAmount,
    );
  }

  String get statusLabel {
    switch (status) {
      case OrderStatus.pending:
        return 'En attente';
      case OrderStatus.inProgress:
        return 'En cours';
      case OrderStatus.completed:
        return 'Terminée';
      case OrderStatus.cancelled:
        return 'Annulée';
    }
  }
}
