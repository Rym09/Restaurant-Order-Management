import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import '../models/order.dart';
import 'order_detail_page.dart';
import 'create_order_page.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> with SingleTickerProviderStateMixin {
  final _service = SupabaseService();
  late TabController _tabController;
  List<Order> _allOrders = [];
  List<Order> _activeOrders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadOrders();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadOrders() async {
    setState(() => _loading = true);
    try {
      _allOrders = await _service.getOrders();
      _activeOrders = await _service.getActiveOrders();
    } catch (e) {
      _showSnack('Erreur: $e', Colors.red);
    }
    setState(() => _loading = false);
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Commandes'),
        backgroundColor: Colors.green[700],
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(text: 'Actives (${_activeOrders.length})'),
            Tab(text: 'Toutes (${_allOrders.length})'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildList(_activeOrders),
                _buildList(_allOrders),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateOrderPage()));
          if (result == true) _loadOrders();
        },
        backgroundColor: Colors.green[700],
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Nouvelle commande', style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _buildList(List<Order> orders) {
    if (orders.isEmpty) return const Center(child: Text('Aucune commande'));
    return RefreshIndicator(
      onRefresh: _loadOrders,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: orders.length,
        itemBuilder: (_, i) => _OrderCard(
          order: orders[i],
          onTap: () async {
            final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailPage(orderId: orders[i].id!)));
            if (result == true) _loadOrders();
          },
          onStatusChange: (status) => _updateStatus(orders[i], status),
        ),
      ),
    );
  }

  Future<void> _updateStatus(Order order, OrderStatus status) async {
    try {
      await _service.updateOrderStatus(order.id!, status);
      await _loadOrders();
      if (mounted) _showSnack('Commande mise à jour', Colors.green);
    } catch (e) {
      _showSnack('Erreur: $e', Colors.red);
    }
  }
}

// Order card widget
class _OrderCard extends StatelessWidget {
  final Order order;
  final VoidCallback onTap;
  final Function(OrderStatus) onStatusChange;

  const _OrderCard({required this.order, required this.onTap, required this.onStatusChange});

  Color get _statusColor => switch (order.status) {
    OrderStatus.pending => Colors.orange,
    OrderStatus.inProgress => Colors.blue,
    OrderStatus.completed => Colors.green,
    OrderStatus.cancelled => Colors.red,
  };

  IconData get _statusIcon => switch (order.status) {
    OrderStatus.pending => Icons.hourglass_empty,
    OrderStatus.inProgress => Icons.restaurant,
    OrderStatus.completed => Icons.check_circle,
    OrderStatus.cancelled => Icons.cancel,
  };

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Header row
              Row(
                children: [
                  Icon(_statusIcon, color: _statusColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Commande #${order.id}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        Text('Table ${order.tableNumber ?? order.tableId}', style: TextStyle(color: Colors.grey[600])),
                      ],
                    ),
                  ),
                  Chip(label: Text(order.statusLabel), backgroundColor: _statusColor.withAlpha(50)),
                ],
              ),
              const Divider(height: 24),
              // Footer row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${order.items.length} article(s)', style: TextStyle(color: Colors.grey[600])),
                  Text('${order.calculateTotal().toStringAsFixed(3)} DT',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.green[700])),
                ],
              ),
              // Action buttons
              if (order.status == OrderStatus.pending || order.status == OrderStatus.inProgress) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => onStatusChange(OrderStatus.cancelled),
                        style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                        child: const Text('Annuler'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => onStatusChange(
                          order.status == OrderStatus.pending ? OrderStatus.inProgress : OrderStatus.completed,
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: order.status == OrderStatus.pending ? Colors.blue : Colors.green,
                          foregroundColor: Colors.white,
                        ),
                        child: Text(order.status == OrderStatus.pending ? 'Démarrer' : 'Terminer'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
