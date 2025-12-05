enum TableStatus { available, occupied, reserved }

class RestaurantTable {
  final int? id;
  final String tableNumber;
  final int capacity;
  final TableStatus status;

  RestaurantTable({
    this.id,
    required this.tableNumber,
    required this.capacity,
    this.status = TableStatus.available,
  });

  factory RestaurantTable.fromJson(Map<String, dynamic> json) {
    return RestaurantTable(
      id: json['id'],
      tableNumber: json['table_number'] ?? '',
      capacity: json['capacity'] ?? 0,
      status: TableStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => TableStatus.available,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'table_number': tableNumber,
      'capacity': capacity,
      'status': status.name,
    };
  }

  RestaurantTable copyWith({
    int? id,
    String? tableNumber,
    int? capacity,
    TableStatus? status,
  }) {
    return RestaurantTable(
      id: id ?? this.id,
      tableNumber: tableNumber ?? this.tableNumber,
      capacity: capacity ?? this.capacity,
      status: status ?? this.status,
    );
  }

  String get statusLabel {
    switch (status) {
      case TableStatus.available:
        return 'Disponible';
      case TableStatus.occupied:
        return 'Occupée';
      case TableStatus.reserved:
        return 'Réservée';
    }
  }
}
