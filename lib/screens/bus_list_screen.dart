/// Bus List Screen — shows a searchable list of all buses.
/// [isAdmin] flag enables admin-only edit/delete actions.

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';


class BusListScreen extends StatefulWidget {
  final bool isAdmin;

  const BusListScreen({super.key, this.isAdmin = false});

  @override
  State<BusListScreen> createState() => _BusListScreenState();
}

class _BusListScreenState extends State<BusListScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  StreamSubscription? _busesSub;

  final List<Map<String, dynamic>> _buses = [];

  @override
  void initState() {
    super.initState();
    _listenToBuses();
  }

  void _listenToBuses() {
    _busesSub?.cancel();
    _busesSub = FirebaseFirestore.instance.collection('buses').snapshots().listen((snapshot) {
      if (mounted) {
        setState(() {
          _buses.clear();
          for (var doc in snapshot.docs) {
            final data = doc.data();
            final number = data['number'] ?? 'Unassigned';
            final status = data['status'] ?? 'Idle';
            
            Color statusColor = Colors.blueGrey;
            if (status == 'On Route') statusColor = Colors.green;
            if (status == 'Full') statusColor = Colors.red;
            if (status == 'Delayed') statusColor = Colors.orange;

            _buses.add({
              'number': number,
              'route': data['route'] ?? 'Unassigned',
              'driver': data['driver'] ?? 'Unassigned',
              'status': status,
              'statusColor': statusColor,
            });
          }
        });
      }
    });
  }

  List<Map<String, dynamic>> get _filtered {
    if (_searchQuery.isEmpty) return _buses;
    return _buses.where((b) {
      final q = _searchQuery.toLowerCase();
      return (b['number'] as String).toLowerCase().contains(q) ||
          (b['route'] as String).toLowerCase().contains(q) ||
          (b['driver'] as String).toLowerCase().contains(q);
    }).toList();
  }

  @override
  void dispose() {
    _busesSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isAdmin ? 'Manage Buses' : 'Bus List'),
        centerTitle: true,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: widget.isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _showAddBusDialog(context),
              icon: const Icon(Icons.add),
              label: const Text('Add Bus'),
            )
          : null,
      body: Column(
        children: [
          // ── Search Bar ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(16),
            child: SearchBar(
              controller: _searchController,
              hintText: 'Search buses, routes, drivers…',
              leading: const Icon(Icons.search),
              trailing: [
                if (_searchQuery.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  ),
              ],
              onChanged: (val) => setState(() => _searchQuery = val),
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 16),
              ),
            ),
          ),

          // ── Summary chips ─────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _summaryChip('${_buses.length} Buses', Colors.blue),
                const SizedBox(width: 8),
                _summaryChip(
                    '${_buses.where((b) => b['status'] == 'On Route').length} On Route',
                    Colors.green),
                const SizedBox(width: 8),
                _summaryChip(
                    '${_buses.where((b) => b['status'] == 'Delayed').length} Delayed',
                    Colors.orange),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── Bus List ───────────────────────────────────────────────
          Expanded(
            child: _filtered.isEmpty
                ? const Center(child: Text('No buses found'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _filtered.length,
                    itemBuilder: (context, index) =>
                        _buildBusCard(context, _filtered[index], colorScheme),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildBusCard(BuildContext context,
      Map<String, dynamic> bus, ColorScheme colorScheme) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.directions_bus_rounded,
                      color: Colors.blue),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bus['number'] as String,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        bus['route'] as String,
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                // Status badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color:
                        (bus['statusColor'] as Color).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    bus['status'] as String,
                    style: TextStyle(
                      color: bus['statusColor'] as Color,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                _detailItem(Icons.person_rounded, bus['driver'] as String,
                    colorScheme),

                if (widget.isAdmin) ...[
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.edit_rounded, size: 20),
                    color: Colors.blue,
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content:
                              Text('Edit ${bus['number']} — coming soon')),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_rounded, size: 20),
                    color: Colors.red,
                    onPressed: () => _confirmDelete(context, bus),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailItem(IconData icon, String text, ColorScheme colorScheme) {
    return Row(
      children: [
        Icon(icon, size: 16, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(text,
            style: TextStyle(
                fontSize: 13, color: colorScheme.onSurfaceVariant)),
      ],
    );
  }

  Widget _summaryChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 12, color: color, fontWeight: FontWeight.w600)),
    );
  }

  void _showAddBusDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add New Bus'),
        content: const Text('Bus creation form — coming soon with backend.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, Map<String, dynamic> bus) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove Bus'),
        content: Text('Remove ${bus['number']} from the system?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }
}
