import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/delay_model.dart';
import '../repositories/delay_repository.dart';

class AdminDelaysScreen extends StatefulWidget {
  const AdminDelaysScreen({super.key});

  @override
  State<AdminDelaysScreen> createState() => _AdminDelaysScreenState();
}

class _AdminDelaysScreenState extends State<AdminDelaysScreen> {
  final DelayRepository _delayRepository = DelayRepository();
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _statusFilter = 'All'; // 'All', 'Active', 'Cleared'
  String? _selectedBus;
  String? _selectedRoute;
  String? _selectedDriver;

  List<Map<String, String>> _busesList = [];
  List<Map<String, String>> _driversList = [];
  List<Map<String, String>> _routesList = [];
  bool _isLoadingMetadata = true;

  @override
  void initState() {
    super.initState();
    _loadMetadata();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMetadata() async {
    try {
      final results = await Future.wait([
        FirebaseFirestore.instance.collection('buses').get(),
        FirebaseFirestore.instance.collection('drivers').get(),
        FirebaseFirestore.instance.collection('routes').get(),
      ]);

      if (mounted) {
        setState(() {
          _busesList = results[0].docs.map((doc) {
            final data = doc.data();
            final busNumber = data['busNumber']?.toString() ?? data['number']?.toString() ?? doc.id;
            return {
              'id': doc.id,
              'busNumber': busNumber,
              'busName': data['busName']?.toString() ?? busNumber,
            };
          }).toList();

          _driversList = results[1].docs.map((doc) {
            final data = doc.data();
            return {
              'id': doc.id,
              'name': data['name']?.toString() ?? doc.id,
            };
          }).toList();

          _routesList = results[2].docs.map((doc) {
            final data = doc.data();
            return {
              'id': doc.id,
              'routeName': data['routeName']?.toString() ?? data['name']?.toString() ?? doc.id,
            };
          }).toList();

          _isLoadingMetadata = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingMetadata = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Firestore Error: Failed to load dropdown data ($e)'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _resolveDelay(DelayModel delay) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    try {
      final updated = delay.copyWith(status: 'Cleared');
      await _delayRepository.update(updated);
      scaffoldMessenger.showSnackBar(
        const SnackBar(
          content: Text('Delay Updated'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Firestore Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _confirmDelete(String delayId) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Delay?'),
          content: const Text('Are you sure you want to delete this delay report?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                final scaffoldMessenger = ScaffoldMessenger.of(context);
                final navigator = Navigator.of(context);
                navigator.pop();
                try {
                  await _delayRepository.delete(delayId);
                  scaffoldMessenger.showSnackBar(
                    const SnackBar(
                      content: Text('Delay Deleted'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } catch (e) {
                  scaffoldMessenger.showSnackBar(
                    SnackBar(
                      content: Text('Firestore Error: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  void _showDelayFormDialog([DelayModel? delay]) {
    final isEdit = delay != null;
    final formKey = GlobalKey<FormState>();

    String? localBusId = isEdit ? delay.busId : null;
    String? localDriverId = isEdit ? delay.driverId : null;
    String? localRouteId = isEdit ? delay.routeId : null;

    final minutesController = TextEditingController(
      text: isEdit ? delay.delayMinutes.toString() : '',
    );
    final reasonController = TextEditingController(
      text: isEdit ? delay.reason : '',
    );
    String? localStatus = isEdit ? delay.status : 'Active';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text(isEdit ? 'Edit Delay Report' : 'Create Delay Report'),
              content: SizedBox(
                width: MediaQuery.of(context).size.width * 0.9,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isEdit) ...[
                          _buildReadOnlyField('Bus', delay.busNumber),
                          const SizedBox(height: 16),
                          _buildReadOnlyField('Driver', delay.driverName),
                          const SizedBox(height: 16),
                          _buildReadOnlyField('Route', delay.routeName),
                        ] else ...[
                          DropdownButtonFormField<String>(
                            value: localBusId,
                            decoration: const InputDecoration(
                              labelText: 'Select Bus *',
                              border: OutlineInputBorder(),
                            ),
                            items: _busesList.map((b) {
                              return DropdownMenuItem(
                                value: b['id'],
                                child: Text(b['busNumber']!),
                              );
                            }).toList(),
                            onChanged: (val) => setDialogState(() => localBusId = val),
                            validator: (val) => val == null ? 'Bus is required' : null,
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            value: localDriverId,
                            decoration: const InputDecoration(
                              labelText: 'Select Driver *',
                              border: OutlineInputBorder(),
                            ),
                            items: _driversList.map((d) {
                              return DropdownMenuItem(
                                value: d['id'],
                                child: Text(d['name']!),
                              );
                            }).toList(),
                            onChanged: (val) => setDialogState(() => localDriverId = val),
                            validator: (val) => val == null ? 'Driver is required' : null,
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            value: localRouteId,
                            decoration: const InputDecoration(
                              labelText: 'Select Route *',
                              border: OutlineInputBorder(),
                            ),
                            items: _routesList.map((r) {
                              return DropdownMenuItem(
                                value: r['id'],
                                child: Text(r['routeName']!),
                              );
                            }).toList(),
                            onChanged: (val) => setDialogState(() => localRouteId = val),
                            validator: (val) => val == null ? 'Route is required' : null,
                          ),
                        ],
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: minutesController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Delay Minutes *',
                            border: OutlineInputBorder(),
                          ),
                          validator: (val) {
                            if (val == null || val.isEmpty) {
                              return 'Delay minutes is required';
                            }
                            final mins = int.tryParse(val);
                            if (mins == null) {
                              return 'Must be numeric';
                            }
                            if (mins <= 0) {
                              return 'Must be greater than 0';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: reasonController,
                          decoration: const InputDecoration(
                            labelText: 'Reason for Delay *',
                            border: OutlineInputBorder(),
                          ),
                          validator: (val) => val == null || val.trim().isEmpty
                              ? 'Reason is required'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: localStatus,
                          decoration: const InputDecoration(
                            labelText: 'Status',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'Active', child: Text('Active')),
                            DropdownMenuItem(value: 'Cleared', child: Text('Cleared')),
                          ],
                          onChanged: (val) => setDialogState(() => localStatus = val),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Validation Error'),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    final scaffoldMessenger = ScaffoldMessenger.of(context);
                    final navigator = Navigator.of(context);
                    try {
                      if (isEdit) {
                        final updatedDelay = delay.copyWith(
                          delayMinutes: int.parse(minutesController.text),
                          reason: reasonController.text.trim(),
                          status: localStatus ?? 'Active',
                        );
                        await _delayRepository.update(updatedDelay);
                        scaffoldMessenger.showSnackBar(
                          const SnackBar(
                            content: Text('Delay Updated'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      } else {
                        final selectedBus = _busesList.firstWhere((b) => b['id'] == localBusId);
                        final selectedDriver = _driversList.firstWhere((d) => d['id'] == localDriverId);
                        final selectedRoute = _routesList.firstWhere((r) => r['id'] == localRouteId);

                        final newDelay = DelayModel(
                          delayId: '',
                          busId: selectedBus['id']!,
                          busNumber: selectedBus['busNumber']!,
                          driverId: selectedDriver['id']!,
                          driverName: selectedDriver['name']!,
                          routeId: selectedRoute['id']!,
                          routeName: selectedRoute['routeName']!,
                          delayMinutes: int.parse(minutesController.text),
                          reason: reasonController.text.trim(),
                          status: localStatus ?? 'Active',
                          reportedAt: DateTime.now(),
                          reportedBy: 'Admin',
                        );
                        await _delayRepository.add(newDelay);
                        scaffoldMessenger.showSnackBar(
                          const SnackBar(
                            content: Text('Delay Added'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                      navigator.pop();
                    } catch (e) {
                      scaffoldMessenger.showSnackBar(
                        SnackBar(
                          content: Text('Firestore Error: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildReadOnlyField(String label, String value) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        filled: true,
        fillColor: Colors.grey[100],
      ),
      child: Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
      ),
    );
  }

  Color _getDelayColor(int mins) {
    if (mins <= 15) {
      return Colors.yellow[800]!;
    } else if (mins <= 30) {
      return Colors.orange[800]!;
    } else {
      return Colors.red[800]!;
    }
  }

  String _getDelayText(int mins) {
    if (mins <= 15) {
      return 'Minor Delay ($mins min)';
    } else if (mins <= 30) {
      return 'Moderate Delay ($mins min)';
    } else {
      return 'Major Delay ($mins min)';
    }
  }

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return 'N/A';
    final String day = dt.day.toString().padLeft(2, '0');
    final String month = dt.month.toString().padLeft(2, '0');
    final String year = dt.year.toString();
    final String hour = dt.hour.toString().padLeft(2, '0');
    final String minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoadingMetadata) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Active Delays Management'),
        centerTitle: true,
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showDelayFormDialog(),
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
        child: const Icon(Icons.add_rounded),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by bus, driver, route, or reason...',
                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF1E3A8A)),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onChanged: (val) {
                setState(() => _searchQuery = val);
              },
            ),
          ),

          // Filters Section Card
          Card(
            margin: const EdgeInsets.all(16),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.grey[200]!),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Filters',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF1E3A8A),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _selectedBus = null;
                            _selectedRoute = null;
                            _selectedDriver = null;
                            _statusFilter = 'All';
                          });
                        },
                        child: const Text('Reset Filters'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final bool isNarrow = constraints.maxWidth < 600;
                      if (isNarrow) {
                        return Column(
                          children: [
                            DropdownButtonFormField<String>(
                              value: _selectedBus,
                              decoration: const InputDecoration(
                                labelText: 'Bus',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              ),
                              items: [
                                const DropdownMenuItem<String>(value: null, child: Text('All Buses')),
                                ..._busesList.map((b) => DropdownMenuItem(value: b['id'], child: Text(b['busNumber']!))),
                              ],
                              onChanged: (val) => setState(() => _selectedBus = val),
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              value: _selectedRoute,
                              decoration: const InputDecoration(
                                labelText: 'Route',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              ),
                              items: [
                                const DropdownMenuItem<String>(value: null, child: Text('All Routes')),
                                ..._routesList.map((r) => DropdownMenuItem(
                                      value: r['id'],
                                      child: Text(
                                        r['routeName']!,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    )),
                              ],
                              onChanged: (val) => setState(() => _selectedRoute = val),
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              value: _selectedDriver,
                              decoration: const InputDecoration(
                                labelText: 'Driver',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              ),
                              items: [
                                const DropdownMenuItem<String>(value: null, child: Text('All Drivers')),
                                ..._driversList.map((drv) => DropdownMenuItem(
                                      value: drv['id'],
                                      child: Text(
                                        drv['name']!,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    )),
                              ],
                              onChanged: (val) => setState(() => _selectedDriver = val),
                            ),
                          ],
                        );
                      } else {
                        return Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _selectedBus,
                                decoration: const InputDecoration(
                                  labelText: 'Bus',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                ),
                                items: [
                                  const DropdownMenuItem<String>(value: null, child: Text('All Buses')),
                                  ..._busesList.map((b) => DropdownMenuItem(value: b['id'], child: Text(b['busNumber']!))),
                                ],
                                onChanged: (val) => setState(() => _selectedBus = val),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _selectedRoute,
                                decoration: const InputDecoration(
                                  labelText: 'Route',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                ),
                                items: [
                                  const DropdownMenuItem<String>(value: null, child: Text('All Routes')),
                                  ..._routesList.map((r) => DropdownMenuItem(
                                        value: r['id'],
                                        child: Text(
                                          r['routeName']!,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      )),
                                ],
                                onChanged: (val) => setState(() => _selectedRoute = val),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _selectedDriver,
                                decoration: const InputDecoration(
                                  labelText: 'Driver',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                ),
                                items: [
                                  const DropdownMenuItem<String>(value: null, child: Text('All Drivers')),
                                  ..._driversList.map((drv) => DropdownMenuItem(
                                        value: drv['id'],
                                        child: Text(
                                          drv['name']!,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      )),
                                  ],
                                  onChanged: (val) => setState(() => _selectedDriver = val),
                                ),
                              ),
                            ],
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        const Text('Status: ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black54)),
                        ChoiceChip(
                          label: const Text('All'),
                          selected: _statusFilter == 'All',
                          onSelected: (val) {
                            if (val) setState(() => _statusFilter = 'All');
                          },
                        ),
                        ChoiceChip(
                          label: const Text('Active'),
                          selected: _statusFilter == 'Active',
                          onSelected: (val) {
                            if (val) setState(() => _statusFilter = 'Active');
                          },
                        ),
                        ChoiceChip(
                          label: const Text('Cleared'),
                          selected: _statusFilter == 'Cleared',
                          onSelected: (val) {
                            if (val) setState(() => _statusFilter = 'Cleared');
                          },
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),

          // Active Delays List
          Expanded(
            child: StreamBuilder<List<DelayModel>>(
              stream: _delayRepository.stream(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text('Firestore Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)),
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allDelays = snapshot.data ?? [];

                // Filter in memory based on local state
                final filteredDelays = allDelays.where((delay) {
                  if (_statusFilter == 'Active' && delay.status != 'Active') return false;
                  if (_statusFilter == 'Cleared' && delay.status != 'Cleared') return false;

                  if (_selectedBus != null && delay.busId != _selectedBus) return false;
                  if (_selectedRoute != null && delay.routeId != _selectedRoute) return false;
                  if (_selectedDriver != null && delay.driverId != _selectedDriver) return false;

                  if (_searchQuery.isNotEmpty) {
                    final query = _searchQuery.toLowerCase();
                    final busNum = delay.busNumber.toLowerCase();
                    final driverName = delay.driverName.toLowerCase();
                    final routeName = delay.routeName.toLowerCase();
                    final reason = delay.reason.toLowerCase();
                    return busNum.contains(query) ||
                        driverName.contains(query) ||
                        routeName.contains(query) ||
                        reason.contains(query);
                  }
                  return true;
                }).toList();

                if (filteredDelays.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_outline_rounded, color: Colors.green[400], size: 48),
                        const SizedBox(height: 16),
                        const Text(
                          'No Active Delay Reports',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.black54),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filteredDelays.length,
                  itemBuilder: (context, index) {
                    final delay = filteredDelays[index];
                    final int mins = delay.delayMinutes;
                    final Color delayColor = _getDelayColor(mins);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: Colors.grey[200]!),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Text(
                                    delay.busNumber,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E3A8A)),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 4,
                                  runSpacing: 4,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: delayColor.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        _getDelayText(mins),
                                        style: TextStyle(color: delayColor, fontWeight: FontWeight.bold, fontSize: 11),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit_rounded, size: 20, color: Color(0xFF1E3A8A)),
                                      onPressed: () => _showDelayFormDialog(delay),
                                      tooltip: 'Edit Delay',
                                      constraints: const BoxConstraints(),
                                      padding: const EdgeInsets.all(4),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline_rounded, size: 20, color: Colors.red),
                                      onPressed: () => _confirmDelete(delay.delayId),
                                      tooltip: 'Delete Delay',
                                      constraints: const BoxConstraints(),
                                      padding: const EdgeInsets.all(4),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const Divider(height: 20),
                            _buildDetailRow('Driver', delay.driverName),
                            const SizedBox(height: 6),
                            _buildDetailRow('Route', delay.routeName),
                            const SizedBox(height: 6),
                            _buildDetailRow('Delay', '$mins Minutes'),
                            const SizedBox(height: 6),
                            _buildDetailRow('Reason', delay.reason),
                            const SizedBox(height: 6),
                            _buildDetailRow('Status', delay.status, isStatus: true),
                            const SizedBox(height: 6),
                            _buildDetailRow('Time', _formatDateTime(delay.reportedAt)),
                            const SizedBox(height: 12),
                            if (delay.status == 'Active')
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () => _resolveDelay(delay),
                                  icon: const Icon(Icons.check_rounded, size: 18),
                                  label: const Text('Resolve Delay'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.green[700],
                                    side: BorderSide(color: Colors.green[600]!),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isStatus = false}) {
    Color valColor = Colors.black87;
    if (isStatus) {
      valColor = value == 'Active' ? Colors.red[700]! : Colors.green[700]!;
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black54, fontSize: 13)),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: valColor,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}
