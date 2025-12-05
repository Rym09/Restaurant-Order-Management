import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/menu_item.dart';
import '../models/restaurant_table.dart';
import '../models/order.dart';
import '../models/order_item.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  SupabaseClient get client => Supabase.instance.client;


  Future<List<MenuItem>> getMenuItems() async {
    final response = await client
        .from('menu_items')
        .select()
        .order('category')
        .order('name');
    return (response as List).map((item) => MenuItem.fromJson(item)).toList();
  }

  Future<List<MenuItem>> getMenuItemsByCategory(String category) async {
    final response = await client
        .from('menu_items')
        .select()
        .eq('category', category)
        .order('name');
    return (response as List).map((item) => MenuItem.fromJson(item)).toList();
  }

  Future<List<String>> getCategories() async {
    final response = await client
        .from('menu_items')
        .select('category')
        .order('category');
    final categories = (response as List)
        .map((item) => item['category'] as String)
        .toSet()
        .toList();
    return categories;
  }

  Future<MenuItem> createMenuItem(MenuItem item) async {
    final response = await client
        .from('menu_items')
        .insert(item.toJson())
        .select()
        .single();
    return MenuItem.fromJson(response);
  }

  Future<MenuItem> updateMenuItem(MenuItem item) async {
    final response = await client
        .from('menu_items')
        .update(item.toJson())
        .eq('id', item.id!)
        .select()
        .single();
    return MenuItem.fromJson(response);
  }

  Future<void> deleteMenuItem(int id) async {
    await client.from('menu_items').delete().eq('id', id);
  }


  Future<List<RestaurantTable>> getTables() async {
    final response = await client
        .from('tables')
        .select()
        .order('table_number');
    return (response as List)
        .map((item) => RestaurantTable.fromJson(item))
        .toList();
  }

  Future<RestaurantTable> createTable(RestaurantTable table) async {
    final response = await client
        .from('tables')
        .insert(table.toJson())
        .select()
        .single();
    return RestaurantTable.fromJson(response);
  }

  Future<RestaurantTable> updateTable(RestaurantTable table) async {
    final response = await client
        .from('tables')
        .update(table.toJson())
        .eq('id', table.id!)
        .select()
        .single();
    return RestaurantTable.fromJson(response);
  }

  Future<void> updateTableStatus(int tableId, TableStatus status) async {
    await client
        .from('tables')
        .update({'status': status.name})
        .eq('id', tableId);
  }

  Future<void> deleteTable(int id) async {
    await client.from('tables').delete().eq('id', id);
  }

  // **************** ORDERS **********************

  Future<List<Order>> getOrders() async {
    final response = await client
        .from('orders')
        .select('*, tables(table_number), order_items(*, menu_items(*))')
        .order('created_at', ascending: false);
    return (response as List).map((item) => Order.fromJson(item)).toList();
  }

  Future<List<Order>> getActiveOrders() async {
    final response = await client
        .from('orders')
        .select('*, tables(table_number), order_items(*, menu_items(*))')
        .inFilter('status', ['pending', 'inProgress'])
        .order('created_at', ascending: false);
    return (response as List).map((item) => Order.fromJson(item)).toList();
  }

  Future<List<Order>> getOrdersByTable(int tableId) async {
    final response = await client
        .from('orders')
        .select('*, tables(table_number), order_items(*, menu_items(*))')
        .eq('table_id', tableId)
        .order('created_at', ascending: false);
    return (response as List).map((item) => Order.fromJson(item)).toList();
  }

  Future<Order> getOrderById(int orderId) async {
    final response = await client
        .from('orders')
        .select('*, tables(table_number), order_items(*, menu_items(*))')
        .eq('id', orderId)
        .single();
    return Order.fromJson(response);
  }

  Future<Order> createOrder(Order order) async {
    final response = await client
        .from('orders')
        .insert(order.toJson())
        .select('*, tables(table_number)')
        .single();
    
    // Update table status to occupied
    await updateTableStatus(order.tableId, TableStatus.occupied);
    
    return Order.fromJson(response);
  }

  Future<Order> updateOrder(Order order) async {
    final response = await client
        .from('orders')
        .update(order.toJson())
        .eq('id', order.id!)
        .select('*, tables(table_number), order_items(*, menu_items(*))')
        .single();
    return Order.fromJson(response);
  }

  Future<void> updateOrderStatus(int orderId, OrderStatus status) async {
    final updateData = {
      'status': status.name,
      if (status == OrderStatus.completed) 'completed_at': DateTime.now().toIso8601String(),
    };
    
    await client.from('orders').update(updateData).eq('id', orderId);

    // If order is completed or cancelled, check if we need to free the table
    if (status == OrderStatus.completed || status == OrderStatus.cancelled) {
      final order = await getOrderById(orderId);
      final activeOrders = await getOrdersByTable(order.tableId);
      final hasActiveOrders = activeOrders.any(
        (o) => o.id != orderId && 
               (o.status == OrderStatus.pending || o.status == OrderStatus.inProgress)
      );
      if (!hasActiveOrders) {
        await updateTableStatus(order.tableId, TableStatus.available);
      }
    }
  }

  Future<void> deleteOrder(int id) async {
    // First delete order items
    await client.from('order_items').delete().eq('order_id', id);
    // Then delete the order
    await client.from('orders').delete().eq('id', id);
  }


  Future<OrderItem> addItemToOrder(OrderItem item) async {
    final response = await client
        .from('order_items')
        .insert(item.toJson())
        .select('*, menu_items(*)')
        .single();
    
    await _updateOrderTotal(item.orderId);
    
    return OrderItem.fromJson(response);
  }

  Future<void> updateOrderItem(OrderItem item) async {
    await client
        .from('order_items')
        .update(item.toJson())
        .eq('id', item.id!);
    
    await _updateOrderTotal(item.orderId);
  }

  Future<void> removeItemFromOrder(int orderItemId, int orderId) async {
    await client.from('order_items').delete().eq('id', orderItemId);
    
    await _updateOrderTotal(orderId);
  }

  Future<void> _updateOrderTotal(int orderId) async {
    final order = await getOrderById(orderId);
    final total = order.calculateTotal();
    await client
        .from('orders')
        .update({'total_amount': total})
        .eq('id', orderId);
  }


  Future<double> getDailyRevenue(DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    
    final response = await client
        .from('orders')
        .select('total_amount')
        .eq('status', 'completed')
        .gte('completed_at', startOfDay.toIso8601String())
        .lt('completed_at', endOfDay.toIso8601String());
    
    double total = 0;
    for (var order in (response as List)) {
      total += (order['total_amount'] ?? 0).toDouble();
    }
    return total;
  }

  Future<Map<String, double>> getRevenueBetweenDates(DateTime start, DateTime end) async {
    final response = await client
        .from('orders')
        .select('completed_at, total_amount')
        .eq('status', 'completed')
        .gte('completed_at', start.toIso8601String())
        .lt('completed_at', end.toIso8601String())
        .order('completed_at');
    
    final Map<String, double> revenueByDay = {};
    for (var order in (response as List)) {
      final date = DateTime.parse(order['completed_at']);
      final dateKey = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      revenueByDay[dateKey] = (revenueByDay[dateKey] ?? 0) + (order['total_amount'] ?? 0).toDouble();
    }
    return revenueByDay;
  }

  Future<int> getTodayOrderCount() async {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    
    final response = await client
        .from('orders')
        .select('id')
        .gte('created_at', startOfDay.toIso8601String());
    
    return (response as List).length;
  }

  Future<Map<String, dynamic>> getDailySummary(DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    
    final ordersResponse = await client
        .from('orders')
        .select('*, order_items(*, menu_items(*))')
        .gte('created_at', startOfDay.toIso8601String())
        .lt('created_at', endOfDay.toIso8601String());
    
    final orders = (ordersResponse as List).map((o) => Order.fromJson(o)).toList();
    
    final completedOrders = orders.where((o) => o.status == OrderStatus.completed).toList();
    final totalRevenue = completedOrders.fold(0.0, (sum, o) => sum + o.calculateTotal());
    
    // Most popular items
    final Map<String, int> itemCounts = {};
    for (var order in orders) {
      for (var item in order.items) {
        final name = item.menuItemName ?? 'Unknown';
        itemCounts[name] = (itemCounts[name] ?? 0) + item.quantity;
      }
    }
    
    final sortedItems = itemCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    return {
      'totalOrders': orders.length,
      'completedOrders': completedOrders.length,
      'cancelledOrders': orders.where((o) => o.status == OrderStatus.cancelled).length,
      'totalRevenue': totalRevenue,
      'averageOrderValue': completedOrders.isNotEmpty 
          ? totalRevenue / completedOrders.length 
          : 0.0,
      'popularItems': sortedItems.take(5).map((e) => {'name': e.key, 'count': e.value}).toList(),
    };
  }
}
