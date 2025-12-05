import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import '../models/restaurant_table.dart';

class TablesPage extends StatefulWidget {
  const TablesPage({super.key});

  @override
  State<TablesPage> createState() => _TablesPageState();
}

class _TablesPageState extends State<TablesPage> {
  final _service = SupabaseService();
  List<RestaurantTable> _tables = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTables();
  }

  Future<void> _loadTables() async {
    setState(() => _loading = true);
    try {
      _tables = await _service.getTables();
    } catch (e) {
      _showSnack('Erreur: $e', Colors.red);
    }
    setState(() => _loading = false);
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  Color _statusColor(TableStatus s) => switch (s) {
    TableStatus.available => Colors.green,
    TableStatus.occupied => Colors.red,
    TableStatus.reserved => Colors.orange,
  };

  IconData _statusIcon(TableStatus s) => switch (s) {
    TableStatus.available => Icons.check_circle,
    TableStatus.occupied => Icons.people,
    TableStatus.reserved => Icons.schedule,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tables'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _tables.isEmpty
              ? const Center(child: Text('Aucune table'))
              : RefreshIndicator(
                  onRefresh: _loadTables,
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 1.3,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: _tables.length,
                    itemBuilder: (_, i) => _buildTableCard(_tables[i]),
                  ),
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showTableDialog(),
        backgroundColor: Colors.blue[700],
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildTableCard(RestaurantTable table) {
    final color = _statusColor(table.status);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color, width: 2),
      ),
      child: InkWell(
        onTap: () => _showOptions(table),
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.table_restaurant, size: 32, color: color),
            const SizedBox(height: 4),
            Text('Table ${table.tableNumber}', style: const TextStyle(fontWeight: FontWeight.bold)),
            Text('${table.capacity} places', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
            const SizedBox(height: 4),
            Chip(
              label: Text(table.statusLabel, style: TextStyle(color: color, fontSize: 11)),
              backgroundColor: color.withAlpha(30),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }

  void _showOptions(RestaurantTable table) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(leading: const Icon(Icons.edit), title: const Text('Modifier'),
              onTap: () { Navigator.pop(context); _showTableDialog(table: table); }),
            ListTile(leading: const Icon(Icons.swap_horiz), title: const Text('Changer statut'),
              onTap: () { Navigator.pop(context); _showStatusDialog(table); }),
            ListTile(leading: const Icon(Icons.delete, color: Colors.red), 
              title: const Text('Supprimer', style: TextStyle(color: Colors.red)),
              onTap: () { Navigator.pop(context); _deleteTable(table); }),
          ],
        ),
      ),
    );
  }

  void _showStatusDialog(RestaurantTable table) {
    showDialog(
      context: context,
      builder: (_) => SimpleDialog(
        title: const Text('Changer le statut'),
        children: TableStatus.values.map((s) => SimpleDialogOption(
          onPressed: () async {
            Navigator.pop(context);
            try {
              await _service.updateTableStatus(table.id!, s);
              await _loadTables();
            } catch (e) {
              _showSnack('Erreur: $e', Colors.red);
            }
          },
          child: Row(children: [
            Icon(_statusIcon(s), color: _statusColor(s)),
            const SizedBox(width: 12),
            Text(s.name),
          ]),
        )).toList(),
      ),
    );
  }

  Future<void> _deleteTable(RestaurantTable table) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer?'),
        content: Text('Supprimer la table ${table.tableNumber}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Non')),
          TextButton(onPressed: () => Navigator.pop(context, true), 
            child: const Text('Oui', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await _service.deleteTable(table.id!);
        await _loadTables();
      } catch (e) {
        _showSnack('Erreur: $e', Colors.red);
      }
    }
  }

  void _showTableDialog({RestaurantTable? table}) {
    final isEdit = table != null;
    final numCtrl = TextEditingController(text: table?.tableNumber ?? '');
    final capCtrl = TextEditingController(text: table?.capacity.toString() ?? '4');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(isEdit ? 'Modifier' : 'Nouvelle table'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: numCtrl, decoration: const InputDecoration(labelText: 'Numéro')),
            const SizedBox(height: 12),
            TextField(controller: capCtrl, decoration: const InputDecoration(labelText: 'Capacité'), 
              keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              if (numCtrl.text.isEmpty) return;
              final newTable = RestaurantTable(
                id: table?.id,
                tableNumber: numCtrl.text,
                capacity: int.tryParse(capCtrl.text) ?? 4,
                status: table?.status ?? TableStatus.available,
              );
              try {
                if (isEdit) {
                  await _service.updateTable(newTable);
                } else {
                  await _service.createTable(newTable);
                }
                if (context.mounted) Navigator.pop(context);
                await _loadTables();
              } catch (e) {
                _showSnack('Erreur: $e', Colors.red);
              }
            },
            child: Text(isEdit ? 'Modifier' : 'Ajouter'),
          ),
        ],
      ),
    );
  }
}
