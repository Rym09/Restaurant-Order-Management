import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../services/supabase_service.dart';

class DailyRevenuePage extends StatefulWidget {
  const DailyRevenuePage({super.key});

  @override
  State<DailyRevenuePage> createState() => _DailyRevenuePageState();
}

class _DailyRevenuePageState extends State<DailyRevenuePage> {
  final _service = SupabaseService();
  DateTime _date = DateTime.now();
  Map<String, dynamic>? _summary;
  Map<String, double> _weeklyRevenue = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      _summary = await _service.getDailySummary(_date);
      final end = DateTime.now().add(const Duration(days: 1));
      final start = end.subtract(const Duration(days: 7));
      _weeklyRevenue = await _service.getRevenueBetweenDates(start, end);
    } catch (e) {
      _showSnack('Erreur: $e', Colors.red);
    }
    setState(() => _loading = false);
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime.now());
    if (picked != null && picked != _date) {
      setState(() => _date = picked);
      await _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Récapitulatif'),
        backgroundColor: Colors.purple[700],
        foregroundColor: Colors.white,
        actions: [IconButton(icon: const Icon(Icons.calendar_today), onPressed: _pickDate)],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Date header
                  Card(
                    color: Colors.purple[50],
                    child: ListTile(
                      leading: const Icon(Icons.calendar_today),
                      title: Text(DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(_date)),
                      trailing: TextButton(onPressed: _pickDate, child: const Text('Changer')),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Stats grid
                  if (_summary != null) ...[
                    Row(
                      children: [
                        Expanded(child: _StatCard(title: 'CA', value: '${(_summary!['totalRevenue'] as double).toStringAsFixed(3)} DT', icon: Icons.attach_money, color: Colors.green)),
                        const SizedBox(width: 12),
                        Expanded(child: _StatCard(title: 'Commandes', value: '${_summary!['completedOrders']}', icon: Icons.receipt, color: Colors.blue)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _StatCard(title: 'Panier moyen', value: '${(_summary!['averageOrderValue'] as double).toStringAsFixed(3)} DT', icon: Icons.shopping_cart, color: Colors.orange)),
                        const SizedBox(width: 12),
                        Expanded(child: _StatCard(title: 'Annulées', value: '${_summary!['cancelledOrders']}', icon: Icons.cancel, color: Colors.red)),
                      ],
                    ),
                  ],
                  const SizedBox(height: 24),

                  // Chart
                  _buildChart(),
                  const SizedBox(height: 24),

                  // Popular items
                  _buildPopularItems(),
                ],
              ),
            ),
    );
  }

  Widget _buildChart() {
    if (_weeklyRevenue.isEmpty) {
      return const Card(child: Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Pas de données'))));
    }

    final dates = _weeklyRevenue.keys.toList()..sort();
    final spots = <FlSpot>[];
    final labels = <String>[];
    for (var i = 0; i < dates.length; i++) {
      spots.add(FlSpot(i.toDouble(), _weeklyRevenue[dates[i]]!));
      labels.add(DateFormat('E', 'fr_FR').format(DateTime.parse(dates[i])));
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('7 derniers jours', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: LineChart(LineChartData(
                gridData: FlGridData(show: true, drawVerticalLine: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 50,
                    getTitlesWidget: (v, _) => Text('${v.toInt()} DT', style: const TextStyle(fontSize: 10)))),
                  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true,
                    getTitlesWidget: (v, _) => v.toInt() < labels.length ? Text(labels[v.toInt()], style: const TextStyle(fontSize: 10)) : const Text(''))),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: Colors.purple,
                    barWidth: 3,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(show: true, color: Colors.purple.withAlpha(50)),
                  ),
                ],
              )),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPopularItems() {
    if (_summary == null) return const SizedBox.shrink();
    final items = _summary!['popularItems'] as List;
    if (items.isEmpty) return const Card(child: Padding(padding: EdgeInsets.all(24), child: Text('Pas d\'articles populaires')));

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(padding: EdgeInsets.all(16), child: Text('Articles populaires', style: TextStyle(fontWeight: FontWeight.bold))),
          ...items.asMap().entries.map((e) => ListTile(
            leading: CircleAvatar(child: Text('${e.key + 1}')),
            title: Text(e.value['name']),
            trailing: Chip(label: Text('${e.value['count']} vendus')),
          )),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title, value;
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
            Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}
