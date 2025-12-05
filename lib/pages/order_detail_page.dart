import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import '../models/order.dart';
import '../models/order_item.dart';
import '../models/menu_item.dart';

class OrderDetailPage extends StatefulWidget {
  final int orderId;
  const OrderDetailPage({super.key, required this.orderId});

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  final _service = SupabaseService();
  Order? _order;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadOrder();
  }

  Future<void> _loadOrder() async {
    setState(() => _loading = true);
    try {
      _order = await _service.getOrderById(widget.orderId);
    } catch (e) {
      _showSnack('Erreur: $e', Colors.red);
    }
    setState(() => _loading = false);
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  Color get _statusColor => switch (_order?.status) {
    OrderStatus.pending => Colors.orange,
    OrderStatus.inProgress => Colors.blue,
    OrderStatus.completed => Colors.green,
    OrderStatus.cancelled => Colors.red,
    null => Colors.grey,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Commande #${widget.orderId}'),
        backgroundColor: Colors.green[700],
        foregroundColor: Colors.white,
        actions: [
          if (_order != null && (_order!.status == OrderStatus.pending || _order!.status == OrderStatus.inProgress))
            IconButton(icon: const Icon(Icons.add), onPressed: _showAddItemDialog),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _order == null
              ? const Center(child: Text('Commande non trouvée'))
              : RefreshIndicator(
                  onRefresh: _loadOrder,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.table_restaurant),
                          title: Text('Table ${_order!.tableNumber ?? _order!.tableId}'),
                          trailing: Chip(label: Text(_order!.statusLabel), backgroundColor: _statusColor.withAlpha(50)),
                        ),
                      ),
                      const SizedBox(height: 16),

                      Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text('Articles (${_order!.items.length})', style: const TextStyle(fontWeight: FontWeight.bold)),
                            ),
                            if (_order!.items.isEmpty)
                              const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Aucun article')))
                            else
                              ..._order!.items.map(_buildItemTile),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Total
                      Card(
                        color: Colors.green[50],
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Total', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                              Text('${_order!.calculateTotal().toStringAsFixed(3)} DT',
                                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.green[700])),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      if (_order!.status == OrderStatus.pending || _order!.status == OrderStatus.inProgress)
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _updateStatus(OrderStatus.cancelled),
                                style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                                child: const Text('Annuler'),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => _updateStatus(
                                  _order!.status == OrderStatus.pending ? OrderStatus.inProgress : OrderStatus.completed),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _order!.status == OrderStatus.pending ? Colors.blue : Colors.green,
                                  foregroundColor: Colors.white,
                                ),
                                child: Text(_order!.status == OrderStatus.pending ? 'Démarrer' : 'Terminer'),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildItemTile(OrderItem item) {
    final canEdit = _order!.status == OrderStatus.pending || _order!.status == OrderStatus.inProgress;
    return ListTile(
      leading: CircleAvatar(child: Text('${item.quantity}x')),
      title: Text(item.menuItemName ?? 'Article #${item.menuItemId}'),
      subtitle: item.notes?.isNotEmpty == true ? Text(item.notes!) : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${item.subtotal.toStringAsFixed(3)} DT', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green[700])),
          if (canEdit)
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'edit') _showEditItemDialog(item);
                else if (v == 'delete') _removeItem(item);
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'edit', child: Text('Modifier')),
                const PopupMenuItem(value: 'delete', child: Text('Supprimer', style: TextStyle(color: Colors.red))),
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _updateStatus(OrderStatus status) async {
    try {
      await _service.updateOrderStatus(_order!.id!, status);
      await _loadOrder();
      if (mounted) {
        _showSnack('Statut mis à jour', Colors.green);
        if (status == OrderStatus.completed || status == OrderStatus.cancelled) {
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      _showSnack('Erreur: $e', Colors.red);
    }
  }

  void _showAddItemDialog() async {
    List<MenuItem> items = [];
    try {
      items = (await _service.getMenuItems()).where((i) => i.isAvailable).toList();
    } catch (e) {
      _showSnack('Erreur: $e', Colors.red);
      return;
    }

    showModalBottomSheet(
      context: context,
      builder: (_) => ListView(
        children: [
          const Padding(padding: EdgeInsets.all(16), child: Text('Ajouter un article', style: TextStyle(fontWeight: FontWeight.bold))),
          ...items.map((item) => ListTile(
            title: Text(item.name),
            trailing: Text('${item.price.toStringAsFixed(3)} DT'),
            onTap: () {
              Navigator.pop(context);
              _addItem(item);
            },
          )),
        ],
      ),
    );
  }

  Future<void> _addItem(MenuItem item) async {
    try {
      await _service.addItemToOrder(OrderItem(orderId: _order!.id!, menuItemId: item.id!, quantity: 1));
      await _loadOrder();
      if (mounted) _showSnack('Article ajouté', Colors.green);
    } catch (e) {
      _showSnack('Erreur: $e', Colors.red);
    }
  }

  void _showEditItemDialog(OrderItem item) {
    int qty = item.quantity;
    final notesCtrl = TextEditingController(text: item.notes ?? '');

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(item.menuItemName ?? 'Modifier'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(icon: const Icon(Icons.remove), onPressed: () => setDlgState(() => qty = (qty - 1).clamp(1, 99))),
                  Text('$qty', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  IconButton(icon: const Icon(Icons.add), onPressed: () => setDlgState(() => qty++)),
                ],
              ),
              TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
            ElevatedButton(onPressed: () async {
              Navigator.pop(context);
              try {
                await _service.updateOrderItem(item.copyWith(quantity: qty, notes: notesCtrl.text));
                await _loadOrder();
              } catch (e) {
                _showSnack('Erreur: $e', Colors.red);
              }
            }, child: const Text('Modifier')),
          ],
        ),
      ),
    );
  }

  Future<void> _removeItem(OrderItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Non')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Oui', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok == true) {
      try {
        await _service.removeItemFromOrder(item.id!, _order!.id!);
        await _loadOrder();
      } catch (e) {
        _showSnack('Erreur: $e', Colors.red);
      }
    }
  }
}
