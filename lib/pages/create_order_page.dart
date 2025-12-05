import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import '../models/restaurant_table.dart';
import '../models/menu_item.dart';
import '../models/order.dart';
import '../models/order_item.dart';

class CreateOrderPage extends StatefulWidget {
  const CreateOrderPage({super.key});

  @override
  State<CreateOrderPage> createState() => _CreateOrderPageState();
}

class _CreateOrderPageState extends State<CreateOrderPage> {
  final _service = SupabaseService();
  List<RestaurantTable> _tables = [];
  List<MenuItem> _menuItems = [];
  RestaurantTable? _selectedTable;
  final Map<int, int> _cart = {}; // menuItemId -> quantity
  final Map<int, String> _notes = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      _tables = await _service.getTables();
      _menuItems = (await _service.getMenuItems()).where((i) => i.isAvailable).toList();
    } catch (e) {
      _showSnack('Erreur: $e', Colors.red);
    }
    setState(() => _loading = false);
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  double get _total => _cart.entries.fold(0.0, (sum, e) {
    final item = _menuItems.firstWhere((m) => m.id == e.key);
    return sum + item.price * e.value;
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nouvelle commande'),
        backgroundColor: Colors.green[700],
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildTableSelection(),
                      const SizedBox(height: 16),
                      _buildMenu(),
                    ],
                  ),
                ),
                if (_cart.isNotEmpty) _buildBottomBar(),
              ],
            ),
    );
  }

  Widget _buildTableSelection() {
    final available = _tables.where((t) => t.status == TableStatus.available).toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Sélectionner une table', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (available.isEmpty)
              const Text('Aucune table disponible', style: TextStyle(color: Colors.orange))
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: available.map((t) => ChoiceChip(
                  label: Text('Table ${t.tableNumber}'),
                  selected: _selectedTable?.id == t.id,
                  onSelected: (sel) => setState(() => _selectedTable = sel ? t : null),
                )).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenu() {
    final byCategory = <String, List<MenuItem>>{};
    for (var item in _menuItems) {
      byCategory.putIfAbsent(item.category, () => []).add(item);
    }

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Menu', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ),
          ...byCategory.entries.expand((e) => [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.grey[200],
              child: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            ...e.value.map(_buildMenuItem),
          ]),
        ],
      ),
    );
  }

  Widget _buildMenuItem(MenuItem item) {
    final qty = _cart[item.id] ?? 0;
    return ListTile(
      title: Text(item.name),
      subtitle: Text('${item.price.toStringAsFixed(3)} DT', style: TextStyle(color: Colors.green[700])),
      trailing: qty > 0
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(icon: const Icon(Icons.remove), onPressed: () => _updateQty(item.id!, -1)),
                Text('$qty', style: const TextStyle(fontWeight: FontWeight.bold)),
                IconButton(icon: const Icon(Icons.add), onPressed: () => _updateQty(item.id!, 1)),
              ],
            )
          : IconButton(icon: Icon(Icons.add_circle, color: Colors.green[700]), onPressed: () => _updateQty(item.id!, 1)),
      onLongPress: qty > 0 ? () => _showNotesDialog(item) : null,
    );
  }

  void _updateQty(int id, int delta) {
    setState(() {
      final newQty = (_cart[id] ?? 0) + delta;
      if (newQty <= 0) {
        _cart.remove(id);
        _notes.remove(id);
      } else {
        _cart[id] = newQty;
      }
    });
  }

  void _showNotesDialog(MenuItem item) {
    final ctrl = TextEditingController(text: _notes[item.id] ?? '');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Notes: ${item.name}'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'Ex: sans oignon...')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(onPressed: () {
            setState(() => _notes[item.id!] = ctrl.text);
            Navigator.pop(context);
          }, child: const Text('OK')),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)]),
      child: SafeArea(
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${_cart.values.fold(0, (a, b) => a + b)} article(s)'),
                Text('${_total.toStringAsFixed(3)} DT', 
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green[700])),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton(
                onPressed: _selectedTable == null ? null : _createOrder,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[700],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Créer la commande'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createOrder() async {
    try {
      final order = await _service.createOrder(Order(tableId: _selectedTable!.id!, status: OrderStatus.pending));
      for (var e in _cart.entries) {
        await _service.addItemToOrder(OrderItem(orderId: order.id!, menuItemId: e.key, quantity: e.value, notes: _notes[e.key]));
      }
      if (mounted) {
        _showSnack('Commande créée!', Colors.green);
        Navigator.pop(context, true);
      }
    } catch (e) {
      _showSnack('Erreur: $e', Colors.red);
    }
  }
}
