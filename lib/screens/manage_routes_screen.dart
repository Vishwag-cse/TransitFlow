import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/route_model.dart';
import '../repositories/route_repository.dart';

class ManageRoutesScreen extends StatefulWidget {
  const ManageRoutesScreen({super.key});

  @override
  State<ManageRoutesScreen> createState() => _ManageRoutesScreenState();
}

class _ManageRoutesScreenState extends State<ManageRoutesScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isLoading = false;
  bool _isSeeding = false;

  final List<String> _availableBuses = ['Unassigned'];
  final List<String> _availableDrivers = ['Unassigned'];
  final RouteRepository _routeRepository = RouteRepository();

  @override
  void initState() {
    super.initState();
    _loadBusesAndDrivers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadBusesAndDrivers() async {
    try {
      final busSnap = await FirebaseFirestore.instance.collection('buses').get();
      final driverSnap = await FirebaseFirestore.instance.collection('drivers').get();
      if (mounted) {
        setState(() {
          _availableBuses.clear();
          _availableBuses.addAll(busSnap.docs
              .map((doc) => (doc.data()['busNumber'] ?? doc.data()['number'])?.toString() ?? '')
              .where((n) => n.isNotEmpty));
          if (!_availableBuses.contains('Unassigned')) {
            _availableBuses.add('Unassigned');
          }

          _availableDrivers.clear();
          _availableDrivers.addAll(driverSnap.docs
              .map((doc) => doc.data()['name']?.toString() ?? '')
              .where((n) => n.isNotEmpty));
          if (!_availableDrivers.contains('Unassigned')) {
            _availableDrivers.add('Unassigned');
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading buses/drivers: $e');
    }
  }

  void _checkAndSeed(List<RouteModel> routesList) async {
    if (routesList.isEmpty && !_isSeeding) {
      _isSeeding = true;
      final initial = [
        {'id': 'RT-01', 'name': 'Route A', 'from': 'Main Gate', 'to': 'College Block A', 'stops': 'Main Gate, Admin Block, Library, College Block A', 'bus': 'Bus 01', 'driver': 'Rajesh Kumar', 'distance': '8.4 km'},
        {'id': 'RT-02', 'name': 'Route B', 'from': 'Railway Station', 'to': 'Hostel', 'stops': 'Railway Station, Market, College Road, Hostel', 'bus': 'Bus 02', 'driver': 'Suresh Babu', 'distance': '12.2 km'},
        {'id': 'RT-03', 'name': 'Route C', 'from': 'City Centre', 'to': 'Campus', 'stops': 'City Centre, Bus Stand, Hospital, Campus', 'bus': 'Bus 03', 'driver': 'Arjun Das', 'distance': '15.6 km'},
        {'id': 'RT-04', 'name': 'Route D', 'from': 'North Block', 'to': 'Library', 'stops': 'North Block, Canteen, Library', 'bus': 'Bus 04', 'driver': 'Kiran Raj', 'distance': '3.2 km'},
      ];
      for (var r in initial) {
        final stops = r['stops']!.split(',').map((e) => e.trim()).toList();
        final cleanedDistance = r['distance']!.replaceAll(RegExp(r'[^0-9.]'), '');
        final distDouble = double.tryParse(cleanedDistance) ?? 0.0;
        final route = RouteModel(
          routeId: r['id']!,
          routeName: r['name']!,
          startPoint: r['from']!,
          endPoint: r['to']!,
          stops: stops,
          distance: distDouble,
          estimatedTime: '30 mins',
          assignedBus: r['bus']!,
          assignedDriver: r['driver']!,
          status: 'Active',
          createdAt: DateTime.now(),
        );
        try {
          await _routeRepository.addRoute(route);
        } catch (_) {}
      }
    }
  }

  String _generateNextRouteId(List<RouteModel> currentRoutes) {
    int maxNum = 0;
    for (var route in currentRoutes) {
      final match = RegExp(r'^RT-(\d+)$').firstMatch(route.routeId);
      if (match != null) {
        final num = int.tryParse(match.group(1) ?? '');
        if (num != null && num > maxNum) {
          maxNum = num;
        }
      }
    }
    final nextNum = maxNum + 1;
    final suffix = nextNum.toString().padLeft(2, '0');
    return 'RT-$suffix';
  }

  void _showAddRouteDialog(List<RouteModel> currentRoutes) {
    final nameCtrl = TextEditingController();
    final fromCtrl = TextEditingController();
    final toCtrl = TextEditingController();
    final stopsCtrl = TextEditingController();
    final distanceCtrl = TextEditingController();
    final timeCtrl = TextEditingController(text: '30 mins');
    String bus = 'Unassigned';
    String driver = 'Unassigned';
    String status = 'Active';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Add New Route',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Route Name (e.g. Route E)',
                    prefixIcon: Icon(Icons.route),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: fromCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Start Point',
                    prefixIcon: Icon(Icons.location_on),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: toCtrl,
                  decoration: const InputDecoration(
                    labelText: 'End Point',
                    prefixIcon: Icon(Icons.location_off),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: stopsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Stops (comma separated)',
                    prefixIcon: Icon(Icons.flag),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: distanceCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Distance (in km, e.g. 5.5)',
                    prefixIcon: Icon(Icons.social_distance),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: timeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Estimated Time (e.g. 30 mins)',
                    prefixIcon: Icon(Icons.timer),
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
                  value: driver,
                  decoration: const InputDecoration(
                    labelText: 'Assign Driver',
                    prefixIcon: Icon(Icons.person),
                  ),
                  items: _availableDrivers
                      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                      .toList(),
                  onChanged: (val) => setDialogState(() => driver = val!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: status,
                  decoration: const InputDecoration(
                    labelText: 'Status',
                    prefixIcon: Icon(Icons.info_outline),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Active', child: Text('Active')),
                    DropdownMenuItem(value: 'Inactive', child: Text('Inactive')),
                  ],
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
                final rName = nameCtrl.text.trim();
                final rFrom = fromCtrl.text.trim();
                final rTo = toCtrl.text.trim();
                final rStops = stopsCtrl.text.trim();
                final rDistStr = distanceCtrl.text.trim();
                final rTime = timeCtrl.text.trim();

                if (rName.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Route Name is required.'), backgroundColor: Colors.red),
                  );
                  return;
                }
                if (rFrom.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Start Point is required.'), backgroundColor: Colors.red),
                  );
                  return;
                }
                if (rTo.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('End Point is required.'), backgroundColor: Colors.red),
                  );
                  return;
                }
                final dist = double.tryParse(rDistStr);
                if (dist == null || dist <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Distance must be a valid number greater than 0.'), backgroundColor: Colors.red),
                  );
                  return;
                }
                if (rStops.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('At least one stop is required.'), backgroundColor: Colors.red),
                  );
                  return;
                }

                // Check for duplicate Route Names
                final isDuplicate = currentRoutes.any((r) => r.routeName.toLowerCase() == rName.toLowerCase());
                if (isDuplicate) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Route Name already exists.'), backgroundColor: Colors.red),
                  );
                  return;
                }

                Navigator.pop(context);
                setState(() => _isLoading = true);

                try {
                  final newId = _generateNextRouteId(currentRoutes);
                  final parsedStops = rStops.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

                  final newRoute = RouteModel(
                    routeId: newId,
                    routeName: rName,
                    startPoint: rFrom,
                    endPoint: rTo,
                    stops: parsedStops,
                    distance: dist,
                    estimatedTime: rTime.isEmpty ? '30 mins' : rTime,
                    assignedBus: bus,
                    assignedDriver: driver,
                    status: status,
                    createdAt: DateTime.now(),
                  );

                  await _routeRepository.addRoute(newRoute);

                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Route $rName added successfully'),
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

  void _showEditRouteDialog(RouteModel route, List<RouteModel> currentRoutes) {
    final nameCtrl = TextEditingController(text: route.routeName);
    final fromCtrl = TextEditingController(text: route.startPoint);
    final toCtrl = TextEditingController(text: route.endPoint);
    final stopsCtrl = TextEditingController(text: route.stops.join(', '));
    final distanceCtrl = TextEditingController(text: route.distance.toString());
    final timeCtrl = TextEditingController(text: route.estimatedTime);
    String bus = route.assignedBus;
    String driver = route.assignedDriver;
    String status = route.status;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Edit Route Details',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Route Name',
                    prefixIcon: Icon(Icons.route),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: fromCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Start Point',
                    prefixIcon: Icon(Icons.location_on),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: toCtrl,
                  decoration: const InputDecoration(
                    labelText: 'End Point',
                    prefixIcon: Icon(Icons.location_off),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: stopsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Stops (comma separated)',
                    prefixIcon: Icon(Icons.flag),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: distanceCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Distance (in km)',
                    prefixIcon: Icon(Icons.social_distance),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: timeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Estimated Time',
                    prefixIcon: Icon(Icons.timer),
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
                  value: _availableDrivers.contains(driver) ? driver : 'Unassigned',
                  decoration: const InputDecoration(
                    labelText: 'Assign Driver',
                    prefixIcon: Icon(Icons.person),
                  ),
                  items: _availableDrivers
                      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                      .toList(),
                  onChanged: (val) => setDialogState(() => driver = val!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: status,
                  decoration: const InputDecoration(
                    labelText: 'Status',
                    prefixIcon: Icon(Icons.info_outline),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Active', child: Text('Active')),
                    DropdownMenuItem(value: 'Inactive', child: Text('Inactive')),
                  ],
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
                final rName = nameCtrl.text.trim();
                final rFrom = fromCtrl.text.trim();
                final rTo = toCtrl.text.trim();
                final rStops = stopsCtrl.text.trim();
                final rDistStr = distanceCtrl.text.trim();
                final rTime = timeCtrl.text.trim();

                if (rName.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Route Name is required.'), backgroundColor: Colors.red),
                  );
                  return;
                }
                if (rFrom.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Start Point is required.'), backgroundColor: Colors.red),
                  );
                  return;
                }
                if (rTo.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('End Point is required.'), backgroundColor: Colors.red),
                  );
                  return;
                }
                final dist = double.tryParse(rDistStr);
                if (dist == null || dist <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Distance must be a valid number greater than 0.'), backgroundColor: Colors.red),
                  );
                  return;
                }
                if (rStops.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('At least one stop is required.'), backgroundColor: Colors.red),
                  );
                  return;
                }

                // Prevent duplicate Route Names when edited (exclude current route)
                final isDuplicate = currentRoutes.any((r) => r.routeId != route.routeId && r.routeName.toLowerCase() == rName.toLowerCase());
                if (isDuplicate) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Another route with this name already exists.'), backgroundColor: Colors.red),
                  );
                  return;
                }

                Navigator.pop(context);
                setState(() => _isLoading = true);

                try {
                  final parsedStops = rStops.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                  final updatedRoute = RouteModel(
                    routeId: route.routeId,
                    routeName: rName,
                    startPoint: rFrom,
                    endPoint: rTo,
                    stops: parsedStops,
                    distance: dist,
                    estimatedTime: rTime.isEmpty ? '30 mins' : rTime,
                    assignedBus: bus,
                    assignedDriver: driver,
                    status: status,
                    createdAt: route.createdAt,
                  );

                  await _routeRepository.updateRoute(updatedRoute);

                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Route $rName updated successfully'),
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
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _deleteRoute(RouteModel route) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Route'),
        content: Text('Are you sure you want to delete ${route.routeName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(context);
              setState(() => _isLoading = true);

              try {
                await _routeRepository.deleteRoute(route.routeId);

                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Route ${route.routeName} deleted successfully'),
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
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<RouteModel>>(
      stream: _routeRepository.getRoutes(),
      builder: (context, snapshot) {
        final allRoutes = snapshot.data ?? [];

        // Check and seed in a post frame callback
        if (snapshot.connectionState != ConnectionState.waiting) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _checkAndSeed(allRoutes));
        }

        // Apply local search filter
        final filteredRoutes = allRoutes.where((route) {
          if (_searchQuery.isEmpty) return true;
          final query = _searchQuery.toLowerCase();
          return route.routeName.toLowerCase().contains(query) ||
              route.startPoint.toLowerCase().contains(query) ||
              route.endPoint.toLowerCase().contains(query) ||
              route.assignedBus.toLowerCase().contains(query) ||
              route.stops.any((stop) => stop.toLowerCase().contains(query));
        }).toList();

        final bool showLoading = (snapshot.connectionState == ConnectionState.waiting && allRoutes.isEmpty);

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            title: const Text('Manage Routes'),
            centerTitle: true,
            backgroundColor: const Color(0xFF1E3A8A),
            foregroundColor: Colors.white,
          ),
          body: SafeArea(
            child: Stack(
              children: [
                if (showLoading)
                  const Center(child: CircularProgressIndicator())
                else
                  Column(
                    children: [
                      // Search field
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: SearchBar(
                          controller: _searchController,
                          hintText: 'Search routes by name or stops...',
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

                      // Route list summary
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
                                'Total Routes: ${allRoutes.length}',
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

                      // Route items list
                      Expanded(
                        child: filteredRoutes.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.route_outlined,
                                      size: 64,
                                      color: Colors.grey,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      _searchQuery.isEmpty ? 'No Routes Found' : 'No matching routes found',
                                      style: const TextStyle(
                                        color: Colors.grey,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                                itemCount: filteredRoutes.length,
                                itemBuilder: (context, index) {
                                  final route = filteredRoutes[index];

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
                                          // Top row
                                          Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(8),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFF1E3A8A).withOpacity(0.1),
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                child: const Icon(
                                                  Icons.route_rounded,
                                                  color: Color(0xFF1E3A8A),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      route.routeName,
                                                      style: const TextStyle(
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 16,
                                                      ),
                                                    ),
                                                    Text(
                                                      'ID: ${route.routeId} • Distance: ${route.distance} km',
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
                                                  color: const Color(0xFF1E3A8A).withOpacity(0.1),
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  route.assignedBus,
                                                  style: const TextStyle(
                                                    color: Color(0xFF1E3A8A),
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const Divider(height: 20),

                                          // Start and End Locations
                                          Row(
                                            children: [
                                              const Icon(Icons.location_on_outlined, size: 16, color: Colors.grey),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  '${route.startPoint} ➔ ${route.endPoint}',
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.black87,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),

                                          // Extra Info: Stops Count, Estimated Time, Status
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              _buildInfoChip(Icons.flag_outlined, 'Stops: ${route.stops.length}'),
                                              _buildInfoChip(Icons.timer_outlined, route.estimatedTime),
                                              _buildStatusBadge(route.status),
                                            ],
                                          ),
                                          const Divider(height: 20),

                                          // Route stops visual timeline
                                          _buildStopsTimeline(route.stops),
                                          const SizedBox(height: 8),

                                          // Driver Assignment info
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.person_outline_rounded,
                                                size: 16,
                                                color: Colors.grey,
                                              ),
                                              const SizedBox(width: 8),
                                              const Text(
                                                'Assigned Driver: ',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              Text(
                                                route.assignedDriver,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  color: Colors.black87,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const Divider(height: 20),

                                          // Actions
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.end,
                                            children: [
                                              IconButton(
                                                icon: const Icon(Icons.edit_outlined),
                                                color: const Color(0xFF1E3A8A),
                                                tooltip: 'Edit Route Details',
                                                onPressed: () => _showEditRouteDialog(route, allRoutes),
                                              ),
                                              const SizedBox(width: 8),
                                              IconButton(
                                                icon: const Icon(Icons.delete_outline_rounded),
                                                color: Colors.red[800],
                                                tooltip: 'Delete Route',
                                                onPressed: () => _deleteRoute(route),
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
                  const Center(child: CircularProgressIndicator()),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddRouteDialog(allRoutes),
            icon: const Icon(Icons.add_road_rounded),
            label: const Text(
              'Add Route',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: const Color(0xFF1E3A8A),
            foregroundColor: Colors.white,
          ),
        );
      },
    );
  }

  Widget _buildInfoChip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.grey[600]),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[700],
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(String status) {
    final isActive = status == 'Active';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isActive ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isActive ? Colors.green.withOpacity(0.5) : Colors.red.withOpacity(0.5),
          width: 0.5,
        ),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: isActive ? Colors.green[800] : Colors.red[800],
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildStopsTimeline(List<String> stops) {
    if (stops.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.location_on_outlined, size: 16, color: Colors.grey),
              SizedBox(width: 8),
              Text(
                'Sequence of Stops:',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(stops.length, (index) {
                final bool isLast = index == stops.length - 1;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: isLast ? const Color(0xFF1E3A8A) : Colors.white,
                        border: Border.all(
                          color: const Color(0xFF1E3A8A),
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        stops[index],
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isLast ? Colors.white : const Color(0xFF1E3A8A),
                        ),
                      ),
                    ),
                    if (!isLast)
                      Container(
                        width: 20,
                        height: 2,
                        color: const Color(0xFF1E3A8A).withOpacity(0.5),
                      ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
