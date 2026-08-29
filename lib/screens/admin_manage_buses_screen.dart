import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import '../models/bus_model.dart';
import '../repositories/bus_repository.dart';

class AdminManageBusesScreen extends StatefulWidget {
  const AdminManageBusesScreen({super.key});

  @override
  State<AdminManageBusesScreen> createState() => _AdminManageBusesScreenState();
}

class _AdminManageBusesScreenState extends State<AdminManageBusesScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  // Real-time bus data synchronized from Firestore
  final List<Map<String, dynamic>> _buses = [];
  final BusRepository _busRepository = BusRepository();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
  }

  bool _isSeeding = false;
  Future<void> _seedInitialBuses() async {
    if (_isSeeding) return;
    _isSeeding = true;
    try {
      final initial = [
        {'number': 'Bus 01', 'capacity': '40', 'driver': 'Rajesh Kumar', 'route': 'Main Gate → College Block A', 'status': 'On Route'},
        {'number': 'Bus 02', 'capacity': '52', 'driver': 'Suresh Babu', 'route': 'Railway Station → Hostel', 'status': 'Full'},
        {'number': 'Bus 03', 'capacity': '45', 'driver': 'Arjun Das', 'route': 'City Centre → Campus', 'status': 'On Route'},
        {'number': 'Bus 04', 'capacity': '40', 'driver': 'Kiran Raj', 'route': 'North Block → Library', 'status': 'Idle'},
        {'number': 'Bus 05', 'capacity': '48', 'driver': 'Mahesh S', 'route': 'East Gate → Canteen', 'status': 'Delayed'},
      ];
      for (var b in initial) {
        final docRef = FirebaseFirestore.instance.collection('buses').doc();
        final bus = BusModel(
          busId: docRef.id,
          busNumber: b['number']!,
          busName: b['number']!,
          registrationNumber: 'REG-${b['number']!.replaceAll(' ', '')}',
          driverId: b['driver']!,
          routeId: b['route']!,
          status: b['status']!,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        await _busRepository.addBus(bus);
      }
    } catch (_) {}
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
    _searchController.dispose();
    super.dispose();
  }

  void _showBusDetails(Map<String, dynamic> bus) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.directions_bus_rounded, color: Color(0xFF1E3A8A)),
            const SizedBox(width: 8),
            Text(
              bus['number'] as String,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            _detailRow('Driver', bus['driver'] as String),
            _detailRow('Route', bus['route'] as String),
            _detailRow('Current Status', bus['status'] as String),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  void _showAddBusDialog() {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final numberCtrl = TextEditingController();
    final driverCtrl = TextEditingController();
    final routeCtrl = TextEditingController();
    String status = 'Inactive';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Add New Bus',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: numberCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Bus Number (e.g. Bus 06)',
                    prefixIcon: Icon(Icons.numbers),
                  ),
                ),

                const SizedBox(height: 12),
                TextField(
                  controller: driverCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Driver Name',
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: routeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Route (e.g. Gate → Block B)',
                    prefixIcon: Icon(Icons.route),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: status,
                  decoration: const InputDecoration(
                    labelText: 'Status',
                    prefixIcon: Icon(Icons.info),
                  ),
                  items: ['On Route', 'Inactive', 'Maintenance']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (val) => setDialogState(() => status = val!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final busNum = numberCtrl.text.trim();
                final driverName = driverCtrl.text.trim();
                final routeName = routeCtrl.text.trim();

                if (busNum.isEmpty) {
                  scaffoldMessenger.showSnackBar(
                    const SnackBar(
                      content: Text('Bus Number cannot be empty.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                if (routeName.isEmpty) {
                  scaffoldMessenger.showSnackBar(
                    const SnackBar(
                      content: Text('Route cannot be empty.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                if (driverName.isEmpty) {
                  scaffoldMessenger.showSnackBar(
                    const SnackBar(
                      content: Text('Driver cannot be empty.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                Navigator.pop(context);
                setState(() => _isLoading = true);

                try {
                  final docRef = FirebaseFirestore.instance.collection('buses').doc();
                  final newBus = BusModel(
                    busId: docRef.id,
                    busNumber: busNum,
                    busName: busNum,
                    registrationNumber: 'REG-${busNum.replaceAll(' ', '')}',
                    driverId: driverName,
                    routeId: routeName,
                    status: status,
                    createdAt: DateTime.now(),
                    updatedAt: DateTime.now(),
                  );

                  await _busRepository.addBus(newBus);

                  if (!mounted) return;
                  scaffoldMessenger.showSnackBar(
                    const SnackBar(
                      content: Text('Bus Added Successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } on FirebaseException catch (e) {
                  if (!mounted) return;
                  final msg = e.message ?? 'Firestore Error';
                  scaffoldMessenger.showSnackBar(
                    SnackBar(
                      content: Text(msg.contains('Exists') ? 'Bus Already Exists' : msg),
                      backgroundColor: Colors.red,
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Network Error'),
                      backgroundColor: Colors.red,
                    ),
                  );
                } finally {
                  if (mounted) {
                    setState(() => _isLoading = false);
                  }
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditBusDialog(int index, Map<String, dynamic> bus) {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final numberCtrl = TextEditingController(text: bus['number']);
    final driverCtrl = TextEditingController(text: bus['driver']);
    final routeCtrl = TextEditingController(text: bus['route']);
    String status = bus['status'];
    if (!['On Route', 'Inactive', 'Maintenance'].contains(status)) {
      status = 'Inactive';
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Edit Bus Details',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: numberCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Bus Number',
                    prefixIcon: Icon(Icons.numbers),
                  ),
                ),
                const SizedBox(height: 12),
                const SizedBox(height: 12),
                TextField(
                  controller: driverCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Driver Name',
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: routeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Route',
                    prefixIcon: Icon(Icons.route),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: status,
                  decoration: const InputDecoration(
                    labelText: 'Status',
                    prefixIcon: Icon(Icons.info),
                  ),
                  items: ['On Route', 'Inactive', 'Maintenance']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (val) => setDialogState(() => status = val!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final docId = bus['documentId'] ?? bus['busId'];
                final busNum = numberCtrl.text.trim();
                final driverName = driverCtrl.text.trim();
                final routeName = routeCtrl.text.trim();

                if (busNum.isEmpty) {
                  scaffoldMessenger.showSnackBar(
                    const SnackBar(
                      content: Text('Bus Number cannot be empty.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                if (routeName.isEmpty) {
                  scaffoldMessenger.showSnackBar(
                    const SnackBar(
                      content: Text('Route cannot be empty.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                if (driverName.isEmpty) {
                  scaffoldMessenger.showSnackBar(
                    const SnackBar(
                      content: Text('Driver cannot be empty.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                if (docId != null) {
                  Navigator.pop(context);
                  setState(() => _isLoading = true);

                  try {
                    final updatedBus = BusModel(
                      busId: docId,
                      busNumber: busNum,
                      busName: busNum,
                      registrationNumber: bus['registrationNumber'] as String? ?? 'REG-${busNum.replaceAll(' ', '')}',
                      driverId: driverName,
                      routeId: routeName,
                      status: status,
                      updatedAt: DateTime.now(),
                    );

                    await _busRepository.updateBus(updatedBus);

                    if (!mounted) return;
                    scaffoldMessenger.showSnackBar(
                      const SnackBar(
                        content: Text('Bus Updated Successfully'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  } on FirebaseException catch (e) {
                    if (!mounted) return;
                    final msg = e.message ?? 'Firestore Error';
                    scaffoldMessenger.showSnackBar(
                      SnackBar(
                        content: Text(msg.contains('Exists') ? 'Bus Already Exists' : msg),
                        backgroundColor: Colors.red,
                      ),
                    );
                  } catch (e) {
                    if (!mounted) return;
                    scaffoldMessenger.showSnackBar(
                      const SnackBar(
                        content: Text('Network Error'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  } finally {
                    if (mounted) {
                      setState(() => _isLoading = false);
                    }
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _deleteBus(int index, String busNumber) {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Bus?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              final docId = _buses[index]['documentId'] ?? _buses[index]['busId'];
              if (docId != null) {
                Navigator.pop(context);
                setState(() => _isLoading = true);

                try {
                  await _busRepository.deleteBus(docId);

                  if (!mounted) return;
                  scaffoldMessenger.showSnackBar(
                    const SnackBar(
                      content: Text('Bus Deleted Successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } on FirebaseException catch (e) {
                  if (!mounted) return;
                  scaffoldMessenger.showSnackBar(
                    SnackBar(
                      content: Text('Error: ${e.message}'),
                      backgroundColor: Colors.red,
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  scaffoldMessenger.showSnackBar(
                    const SnackBar(
                      content: Text('Firestore Error'),
                      backgroundColor: Colors.red,
                    ),
                  );
                } finally {
                  if (mounted) {
                    setState(() => _isLoading = false);
                  }
                }
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'On Route':
        return Colors.green;
      case 'Maintenance':
        return Colors.orange;
      case 'Inactive':
        return Colors.grey;
      default:
        return Colors.blueGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Manage Buses'),
        centerTitle: true,
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddBusDialog,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add Bus',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<BusModel>>(
        stream: _busRepository.streamBuses(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && _buses.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final busesList = snapshot.data ?? [];
          if (busesList.isEmpty) {
            _seedInitialBuses();
          }

          _buses.clear();
          for (var bus in busesList) {
            final map = bus.toFirestore();
            _buses.add(map);
          }

          final filteredBuses = _filtered;

          return SafeArea(
            child: Stack(
              children: [
                Column(
                  children: [
                    // Search field
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: SearchBar(
                        controller: _searchController,
                        hintText: 'Search by bus no, route, driver...',
                        leading: const Icon(Icons.search, color: Color(0xFF1E3A8A)),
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
                        elevation: const WidgetStatePropertyAll(1),
                        padding: const WidgetStatePropertyAll(
                          EdgeInsets.symmetric(horizontal: 16),
                        ),
                      ),
                    ),

                    // Bus count summary
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 4.0,
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E3A8A).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Total Buses: ${_buses.length}',
                              style: const TextStyle(
                                color: Color(0xFF1E3A8A),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Buses list
                    Expanded(
                      child: filteredBuses.isEmpty
                          ? const Center(
                              child: Text(
                                'No buses matching search',
                                style: TextStyle(color: Colors.grey),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 16.0),
                              itemCount: filteredBuses.length,
                              itemBuilder: (context, index) {
                                final bus = filteredBuses[index];
                                final actualIndex = _buses.indexOf(bus);
                                final statusColor = _getStatusColor(
                                  bus['status'] as String,
                                );

                                return Card(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // Header row
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: const Color(
                                                  0xFF1E3A8A,
                                                ).withOpacity(0.1),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: const Icon(
                                                Icons.directions_bus_filled_rounded,
                                                color: Color(0xFF1E3A8A),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Text(
                                                bus['number'] as String,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: statusColor.withOpacity(0.1),
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                bus['status'] as String,
                                                style: TextStyle(
                                                  color: statusColor,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const Divider(height: 20),

                                        // Details
                                        Text(
                                          'Route: ${bus['route']}',
                                          style: TextStyle(
                                            color: Colors.grey[800],
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Driver: ${bus['driver']}',
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 13,
                                          ),
                                        ),
                                        const Divider(height: 20),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.end,
                                          children: [
                                            IconButton(
                                              icon: const Icon(Icons.visibility_outlined),
                                              color: const Color(0xFF1E3A8A),
                                              tooltip: 'View Details',
                                              onPressed: () => _showBusDetails(bus),
                                            ),
                                            const SizedBox(width: 4),
                                            IconButton(
                                              icon: const Icon(Icons.edit_outlined),
                                              color: const Color(0xFF1E3A8A),
                                              tooltip: 'Edit Details',
                                              onPressed: () => _showEditBusDialog(actualIndex, bus),
                                            ),
                                            const SizedBox(width: 4),
                                            IconButton(
                                              icon: const Icon(Icons.delete_outline),
                                              color: Colors.red[800],
                                              tooltip: 'Delete Bus',
                                              onPressed: () => _deleteBus(
                                                actualIndex,
                                                bus['number'] as String,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
                if (_isLoading)
                  Container(
                    color: Colors.black26,
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
