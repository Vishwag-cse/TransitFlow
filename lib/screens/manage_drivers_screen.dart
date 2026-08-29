import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import '../models/driver_model.dart';
import '../repositories/driver_repository.dart';

class ManageDriversScreen extends StatefulWidget {
  const ManageDriversScreen({super.key});

  @override
  State<ManageDriversScreen> createState() => _ManageDriversScreenState();
}

class _ManageDriversScreenState extends State<ManageDriversScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  StreamSubscription? _driversSub;

  // Real-time driver data synchronized from Firestore
  final List<Map<String, dynamic>> _drivers = [];
  final DriverRepository _driverRepository = DriverRepository();
  bool _isLoading = false;

  final List<String> _availableBuses = ['Unassigned'];
  final List<String> _availableRoutes = ['Unassigned'];

  @override
  void initState() {
    super.initState();
    _loadBusesAndRoutes();
    _driversSub = _driverRepository.streamDrivers().listen((driversList) async {
      if (driversList.isEmpty) {
        // Seed initial drivers if database is empty
        final initial = [
          {'id': 'DRV-001', 'name': 'Rajesh Kumar', 'license': 'DL-1420240098765', 'phone': '+91 98765 43210', 'bus': 'Bus 01', 'route': 'Main Gate → College Block A', 'experience': '12 Years', 'email': 'rajesh@example.com'},
          {'id': 'DRV-002', 'name': 'Suresh Babu', 'license': 'DL-1420240012345', 'phone': '+91 98002 22222', 'bus': 'Bus 02', 'route': 'Railway Station → Hostel', 'experience': '8 Years', 'email': 'suresh@example.com'},
          {'id': 'DRV-003', 'name': 'Arjun Das', 'license': 'DL-1420240067890', 'phone': '+91 98003 33333', 'bus': 'Bus 03', 'route': 'City Centre → Campus', 'experience': '5 Years', 'email': 'arjun@example.com'},
          {'id': 'DRV-004', 'name': 'Kiran Raj', 'license': 'DL-1420240054321', 'phone': '+91 98004 44444', 'bus': 'Bus 04', 'route': 'North Block → Library', 'experience': '3 Years', 'email': 'kiran@example.com'},
          {'id': 'DRV-005', 'name': 'Mahesh S', 'license': 'DL-1420240011223', 'phone': '+91 98005 55555', 'bus': 'Bus 05', 'route': 'East Gate → Canteen', 'experience': '7 Years', 'email': 'mahesh@example.com'},
        ];
        for (var d in initial) {
          final driver = DriverModel(
            driverId: d['id']!,
            name: d['name']!,
            phone: d['phone']!,
            email: d['email']!,
            licenseNumber: d['license']!,
            assignedBus: d['bus']!,
            assignedRoute: d['route']!,
            experience: d['experience']!,
            status: 'Active',
          );
          try {
            await _driverRepository.addDriver(driver);
          } catch (_) {}
        }
      }
      if (mounted) {
        setState(() {
          _drivers.clear();
          for (var driver in driversList) {
            _drivers.add(driver.toFirestore());
          }
        });
      }
    });
  }

  void _loadBusesAndRoutes() async {
    final busSnap = await FirebaseFirestore.instance.collection('buses').get();
    final routeSnap = await FirebaseFirestore.instance.collection('routes').get();
    if (mounted) {
      setState(() {
        _availableBuses.clear();
        _availableBuses.addAll(busSnap.docs
            .map((doc) => (doc.data()['busNumber'] ?? doc.data()['number'])?.toString() ?? '')
            .where((n) => n.isNotEmpty));
        if (!_availableBuses.contains('Unassigned')) {
          _availableBuses.add('Unassigned');
        }

        _availableRoutes.clear();
        _availableRoutes.addAll(routeSnap.docs
            .map((doc) => (doc.data()['routeName'] ?? doc.data()['name'])?.toString() ?? '')
            .where((n) => n.isNotEmpty));
        if (!_availableRoutes.contains('Unassigned')) {
          _availableRoutes.add('Unassigned');
        }
      });
    }
  }

  List<Map<String, dynamic>> get _filtered {
    if (_searchQuery.isEmpty) return _drivers;
    return _drivers.where((d) {
      final q = _searchQuery.toLowerCase();
      return (d['name'] as String).toLowerCase().contains(q) ||
          (d['id'] as String).toLowerCase().contains(q) ||
          (d['bus'] as String).toLowerCase().contains(q);
    }).toList();
  }

  @override
  void dispose() {
    _driversSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _showAddDriverDialog() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final licenseCtrl = TextEditingController();
    final expCtrl = TextEditingController();
    String bus = 'Unassigned';
    String route = 'Unassigned';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Add New Driver',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Driver Name',
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone',
                    prefixIcon: Icon(Icons.phone),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: licenseCtrl,
                  decoration: const InputDecoration(
                    labelText: 'License Number',
                    prefixIcon: Icon(Icons.badge),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: expCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Experience (e.g. 5 Years)',
                    prefixIcon: Icon(Icons.work),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: bus,
                  decoration: const InputDecoration(
                    labelText: 'Assign Bus',
                    prefixIcon: Icon(Icons.directions_bus),
                  ),
                  items: _availableBuses
                      .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                      .toList(),
                  onChanged: (val) => setDialogState(() => bus = val!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: route,
                  decoration: const InputDecoration(
                    labelText: 'Assign Route',
                    prefixIcon: Icon(Icons.route),
                  ),
                  items: _availableRoutes
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (val) => setDialogState(() => route = val!),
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
                final dName = nameCtrl.text.trim();
                final dPhone = phoneCtrl.text.trim();
                final dLicense = licenseCtrl.text.trim();
                final dExp = expCtrl.text.trim();

                if (dName.isEmpty || dPhone.isEmpty || dLicense.isEmpty || dExp.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('All fields are required.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                // Phone length check
                if (dPhone.replaceAll(' ', '').length < 8) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Invalid phone number format.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                Navigator.pop(context);
                setState(() => _isLoading = true);

                try {
                  final newId = 'DRV-00${_drivers.length + 1}';
                  final email = dName.toLowerCase().replaceAll(' ', '') + '@example.com';
                  
                  final newDriver = DriverModel(
                    driverId: newId,
                    name: dName,
                    phone: dPhone,
                    email: email,
                    licenseNumber: dLicense,
                    assignedBus: bus,
                    assignedRoute: route,
                    experience: dExp,
                    status: 'Active',
                  );

                  await _driverRepository.addDriver(newDriver);

                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Driver $dName added successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } on FirebaseException catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: ${e.message}'),
                      backgroundColor: Colors.red,
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: ${e.toString()}'),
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

  void _showEditDriverDialog(int index, Map<String, dynamic> driver) {
    final nameCtrl = TextEditingController(text: driver['name']);
    final phoneCtrl = TextEditingController(text: driver['phone']);
    final licenseCtrl = TextEditingController(text: driver['license']);
    final expCtrl = TextEditingController(text: driver['experience']);
    String bus = driver['bus'];
    String route = driver['route'];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Edit Driver Details',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Driver Name',
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone',
                    prefixIcon: Icon(Icons.phone),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: licenseCtrl,
                  decoration: const InputDecoration(
                    labelText: 'License Number',
                    prefixIcon: Icon(Icons.badge),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: expCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Experience',
                    prefixIcon: Icon(Icons.work),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _availableBuses.contains(bus) ? bus : 'Unassigned',
                  decoration: const InputDecoration(
                    labelText: 'Assign Bus',
                    prefixIcon: Icon(Icons.directions_bus),
                  ),
                  items: _availableBuses
                      .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                      .toList(),
                  onChanged: (val) => setDialogState(() => bus = val!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _availableRoutes.contains(route)
                      ? route
                      : 'Unassigned',
                  decoration: const InputDecoration(
                    labelText: 'Assign Route',
                    prefixIcon: Icon(Icons.route),
                  ),
                  items: _availableRoutes
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (val) => setDialogState(() => route = val!),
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
                final docId = driver['docId'];
                final dName = nameCtrl.text.trim();
                final dPhone = phoneCtrl.text.trim();
                final dLicense = licenseCtrl.text.trim();
                final dExp = expCtrl.text.trim();

                if (dName.isEmpty || dPhone.isEmpty || dLicense.isEmpty || dExp.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('All fields are required.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                if (dPhone.replaceAll(' ', '').length < 8) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Invalid phone number format.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                if (docId != null) {
                  Navigator.pop(context);
                  setState(() => _isLoading = true);

                  try {
                    final updatedDriver = DriverModel(
                      driverId: docId,
                      name: dName,
                      phone: dPhone,
                      email: driver['email'] as String? ?? (dName.toLowerCase().replaceAll(' ', '') + '@example.com'),
                      licenseNumber: dLicense,
                      assignedBus: bus,
                      assignedRoute: route,
                      experience: dExp,
                      status: driver['status'] as String? ?? 'Active',
                    );

                    await _driverRepository.updateDriver(updatedDriver);

                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Driver $dName updated successfully'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  } on FirebaseException catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error: ${e.message}'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  } catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error: ${e.toString()}'),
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

  void _deleteDriver(int index, String driverName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Driver'),
        content: Text('Are you sure you want to remove $driverName?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              final docId = _drivers[index]['docId'];
              if (docId != null) {
                Navigator.pop(context);
                setState(() => _isLoading = true);

                try {
                  await _driverRepository.deleteDriver(docId);

                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Driver $driverName deleted successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } on FirebaseException catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: ${e.message}'),
                      backgroundColor: Colors.red,
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: ${e.toString()}'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Manage Drivers'),
        centerTitle: true,
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDriverDialog,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text(
          'Add Driver',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // Search Bar
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: SearchBar(
                    controller: _searchController,
                    hintText: 'Search drivers by name, bus, ID...',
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

                // Driver list summary counter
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
                          'Total Drivers: ${_drivers.length}',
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

                // Driver records list
                Expanded(
              child: _filtered.isEmpty
                  ? const Center(
                      child: Text(
                        'No drivers found',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      itemCount: _filtered.length,
                      itemBuilder: (context, index) {
                        final driver = _filtered[index];
                        final actualIndex = _drivers.indexOf(driver);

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
                                // Header Row
                                Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: const Color(
                                        0xFF1E3A8A,
                                      ).withOpacity(0.12),
                                      child: const Icon(
                                        Icons.drive_eta_rounded,
                                        color: Color(0xFF1E3A8A),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            driver['name'] as String,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'ID: ${driver['id']} • Exp: ${driver['experience']}',
                                            style: const TextStyle(
                                              color: Colors.grey,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: driver['bus'] == 'Unassigned'
                                            ? Colors.grey[200]
                                            : const Color(
                                                0xFF1E3A8A,
                                              ).withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        driver['bus'] as String,
                                        style: TextStyle(
                                          color: driver['bus'] == 'Unassigned'
                                              ? Colors.grey[700]
                                              : const Color(0xFF1E3A8A),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 20),

                                // License & Phone
                                _infoRow(
                                  Icons.badge_outlined,
                                  'License',
                                  driver['license'] as String,
                                ),
                                const SizedBox(height: 6),
                                _infoRow(
                                  Icons.phone_android_rounded,
                                  'Phone',
                                  driver['phone'] as String,
                                ),
                                const SizedBox(height: 6),
                                _infoRow(
                                  Icons.route_outlined,
                                  'Route',
                                  driver['route'] as String,
                                ),
                                const Divider(height: 20),

                                // Edit / Delete Row
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined),
                                      color: const Color(0xFF1E3A8A),
                                      tooltip: 'Edit / Assign Driver',
                                      onPressed: () => _showEditDriverDialog(
                                        actualIndex,
                                        driver,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline_rounded),
                                      color: Colors.red[800],
                                      tooltip: 'Remove Driver',
                                      onPressed: () => _deleteDriver(
                                        actualIndex,
                                        driver['name'] as String,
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
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
            fontWeight: FontWeight.w500,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.black87,
              fontWeight: FontWeight.bold,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
