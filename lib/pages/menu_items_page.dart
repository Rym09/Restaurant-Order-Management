import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import '../models/menu_item.dart';

class MenuItemsPage extends StatefulWidget {
  const MenuItemsPage({super.key});

  @override
  State<MenuItemsPage> createState() => _MenuItemsPageState();
}

class _MenuItemsPageState extends State<MenuItemsPage> {
  final _service = SupabaseService();
  List<MenuItem> _items = [];
  List<String> _categories = [];
  String? _filter;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      _categories = await _service.getCategories();
      _items = _filter != null
          ? await _service.getMenuItemsByCategory(_filter!)
          : await _service.getMenuItems();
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
        title: const Text('Menu'),
        backgroundColor: Colors.orange[700],
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (cat) {
              setState(() => _filter = cat == 'Tous' ? null : cat);
              _loadData();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'Tous', child: Text('Tous')),
              ..._categories.map((c) => PopupMenuItem(value: c, child: Text(c))),
            ],
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(child: Text('Aucun plat'))
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _items.length,
                    itemBuilder: (_, i) => _buildItem(_items[i]),
                  ),
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showItemDialog(),
        backgroundColor: Colors.orange[700],
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildItem(MenuItem item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: item.isAvailable ? Colors.green[100] : Colors.red[100],
          child: Icon(Icons.restaurant_menu, color: item.isAvailable ? Colors.green : Colors.red),
        ),
        title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.description, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Row(
              children: [
                Chip(label: Text(item.category, style: const TextStyle(fontSize: 11)), 
                  visualDensity: VisualDensity.compact),
                const Spacer(),
                Text('${item.price.toStringAsFixed(3)} DT',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green[700], fontSize: 16)),
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (v) async {
            if (v == 'edit') _showItemDialog(item: item);
            else if (v == 'toggle') await _toggleAvail(item);
            else if (v == 'delete') await _deleteItem(item);
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Text('Modifier')),
            PopupMenuItem(value: 'toggle', child: Text(item.isAvailable ? 'Indisponible' : 'Disponible')),
            const PopupMenuItem(value: 'delete', child: Text('Supprimer', style: TextStyle(color: Colors.red))),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleAvail(MenuItem item) async {
    try {
      await _service.updateMenuItem(item.copyWith(isAvailable: !item.isAvailable));
      await _loadData();
    } catch (e) {
      _showSnack('Erreur: $e', Colors.red);
    }
  }

  Future<void> _deleteItem(MenuItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer?'),
        content: Text('Supprimer "${item.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Non')),
          TextButton(onPressed: () => Navigator.pop(context, true), 
            child: const Text('Oui', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok == true) {
      try {
        await _service.deleteMenuItem(item.id!);
        await _loadData();
      } catch (e) {
        _showSnack('Erreur: $e', Colors.red);
      }
    }
  }

  void _showItemDialog({MenuItem? item}) {
    final isEdit = item != null;
    final nameCtrl = TextEditingController(text: item?.name ?? '');
    final descCtrl = TextEditingController(text: item?.description ?? '');
    final priceCtrl = TextEditingController(text: item?.price.toString() ?? '');
    final catCtrl = TextEditingController(text: item?.category ?? '');
    bool avail = item?.isAvailable ?? true;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(isEdit ? 'Modifier' : 'Nouveau plat'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nom')),
                TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description'), maxLines: 2),
                TextField(controller: priceCtrl, decoration: const InputDecoration(labelText: 'Prix (DT)'), keyboardType: TextInputType.number),
                TextField(controller: catCtrl, decoration: const InputDecoration(labelText: 'Catégorie')),
                SwitchListTile(title: const Text('Disponible'), value: avail, 
                  onChanged: (v) => setDlgState(() => avail = v)),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.isEmpty || priceCtrl.text.isEmpty) return;
                final newItem = MenuItem(
                  id: item?.id,
                  name: nameCtrl.text,
                  description: descCtrl.text,
                  price: double.tryParse(priceCtrl.text) ?? 0,
                  category: catCtrl.text.isEmpty ? 'Autre' : catCtrl.text,
                  isAvailable: avail,
                );
                try {
                  if (isEdit) await _service.updateMenuItem(newItem);
                  else await _service.createMenuItem(newItem);
                  if (ctx.mounted) Navigator.pop(ctx);
                  await _loadData();
                } catch (e) {
                  _showSnack('Erreur: $e', Colors.red);
                }
              },
              child: Text(isEdit ? 'Modifier' : 'Ajouter'),
            ),
          ],
        ),
      ),
    );
  }
}
