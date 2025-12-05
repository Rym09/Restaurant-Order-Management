import 'package:flutter/material.dart';
import 'menu_items_page.dart';
import 'tables_page.dart';
import 'orders_page.dart';
import 'daily_revenue_page.dart';
import '../services/supabase_service.dart';

class RestaurantHomePage extends StatefulWidget {
  const RestaurantHomePage({super.key});

  @override
  State<RestaurantHomePage> createState() => _RestaurantHomePageState();
}

class _RestaurantHomePageState extends State<RestaurantHomePage> {
  final _service = SupabaseService();
  double _revenue = 0;
  int _orders = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final revenue = await _service.getDailyRevenue(DateTime.now());
      final orders = await _service.getTodayOrderCount();
      if (mounted) {
        setState(() {
          _revenue = revenue;
          _orders = orders;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Restaurant Manager'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: _loadStats,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.deepOrange,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                children: [
                  Icon(Icons.restaurant, size: 48, color: Colors.white),
                  SizedBox(height: 8),
                  Text('Bienvenue !', 
                    style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                  Text('Gérez votre restaurant', style: TextStyle(color: Colors.white70)),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Stats Row
            if (_error != null)
              Card(
                color: Colors.red[50],
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Erreur: $_error', style: const TextStyle(color: Colors.red)),
                ),
              )
            else
              Row(
                children: [
                  Expanded(child: _StatCard(
                    title: 'Revenu du jour',
                    value: _loading ? '...' : '${_revenue.toStringAsFixed(3)} DT',
                    icon: Icons.attach_money,
                    color: Colors.green,
                  )),
                  const SizedBox(width: 12),
                  Expanded(child: _StatCard(
                    title: 'Commandes',
                    value: _loading ? '...' : '$_orders',
                    icon: Icons.receipt_long,
                    color: Colors.blue,
                  )),
                ],
              ),
            const SizedBox(height: 24),

            // Menu Grid
            const Text('Menu Principal', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              children: [
                _MenuCard(title: 'Menu', icon: Icons.restaurant_menu, color: Colors.orange,
                  onTap: () => _navigate(const MenuItemsPage())),
                _MenuCard(title: 'Tables', icon: Icons.table_restaurant, color: Colors.blue,
                  onTap: () => _navigate(const TablesPage())),
                _MenuCard(title: 'Commandes', icon: Icons.receipt_long, color: Colors.green,
                  onTap: () => _navigate(const OrdersPage())),
                _MenuCard(title: 'Recettes', icon: Icons.bar_chart, color: Colors.purple,
                  onTap: () => _navigate(const DailyRevenuePage())),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _navigate(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }
}

// Simple reusable stat card
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({required this.title, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 8),
            Text(title, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}

// Simple menu card
class _MenuCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _MenuCard({required this.title, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
      ),
    );
  }
}
