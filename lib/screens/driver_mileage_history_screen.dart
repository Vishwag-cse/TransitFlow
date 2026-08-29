import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';

class DriverMileageHistoryScreen extends StatefulWidget {
  const DriverMileageHistoryScreen({super.key});

  @override
  State<DriverMileageHistoryScreen> createState() =>
      _DriverMileageHistoryScreenState();
}

class _DriverMileageHistoryScreenState
    extends State<DriverMileageHistoryScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _activeFilter = 'All'; // 'All', 'Today', 'This Week', 'This Month'
  StreamSubscription? _logsSub;
  String _busNumber = 'Bus 01';
  final List<Map<String, dynamic>> _allRecords = [];

  @override
  void initState() {
    super.initState();
    _loadDriverAndLogs();
  }

  @override
  void dispose() {
    _logsSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _loadDriverAndLogs() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance.collection('drivers').doc(user.uid).get();
        if (doc.exists && mounted) {
          final data = doc.data() ?? {};
          _busNumber = data['assignedBus'] ?? data['busNumber'] ?? data['bus'] ?? 'Bus 01';
        }

        // Listen to fuel_entries for the bus in real time
        _logsSub = FirebaseFirestore.instance
            .collection('fuel_entries')
            .where('busNumber', isEqualTo: _busNumber)
            .snapshots()
            .listen((snapshot) {
          if (mounted) {
            _calculateMileageHistory(snapshot.docs);
          }
        });
      } catch (e) {
        debugPrint("Error loading mileage logs: $e");
      }
    }
  }

  void _calculateMileageHistory(List<QueryDocumentSnapshot> docs) {
    // 1. Map to raw entries
    final List<Map<String, dynamic>> entries = [];
    for (var doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final odo = double.tryParse(data['odometerReading']?.toString() ?? data['odometer']?.toString() ?? '0') ?? 0.0;
      final litres = double.tryParse(data['fuelLitres']?.toString() ?? data['litres']?.toString() ?? '0') ?? 0.0;
      final dateStr = data['date']?.toString() ?? 'Today';
      entries.add({
        'odometer': odo,
        'litres': litres,
        'date': dateStr,
      });
    }

    // 2. Sort by odometer reading ascending
    entries.sort((a, b) => (a['odometer'] as double).compareTo(b['odometer'] as double));

    // 3. Calculate mileage for consecutive entries
    final List<Map<String, dynamic>> calculated = [];
    for (int i = 1; i < entries.length; i++) {
      final prev = entries[i - 1];
      final curr = entries[i];

      final double distance = curr['odometer'] - prev['odometer'];
      final double fuel = curr['litres'];

      if (fuel > 0 && distance >= 0) {
        final double mileage = distance / fuel;

        String status = 'Average';
        Color color = Colors.orange;
        if (mileage >= 15.0) {
          status = 'Excellent';
          color = Colors.green;
        } else if (mileage < 10.0) {
          status = 'Low';
          color = Colors.red;
        }

        calculated.add({
          'date': curr['date'],
          'bus': _busNumber,
          'distance': distance,
          'fuel': fuel,
          'status': status,
          'color': color,
        });
      }
    }

    // 4. Update state (reversed so latest is at the top of the history list)
    setState(() {
      _allRecords.clear();
      _allRecords.addAll(calculated.reversed);
    });
  }

  // Filter records based on search query and active filter chip
  List<Map<String, dynamic>> get _filteredRecords {
    List<Map<String, dynamic>> results = _allRecords;

    // Apply search query (bus number or date)
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      results = results.where((r) {
        final dateStr = (r['date'] as String).toLowerCase();
        final busStr = (r['bus'] as String).toLowerCase();
        return dateStr.contains(q) || busStr.contains(q);
      }).toList();
    }

    // Apply dynamic date range filters using current system date
    final now = DateTime.now();
    final List<String> months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final String todayStr = '${now.day.toString().padLeft(2, '0')} ${months[now.month - 1]} ${now.year}';

    if (_activeFilter == 'Today') {
      results = results.where((r) => r['date'] == todayStr).toList();
    } else if (_activeFilter == 'This Week') {
      // Last 7 days
      final List<String> weekDates = [];
      for (int i = 0; i < 7; i++) {
        final d = now.subtract(Duration(days: i));
        weekDates.add('${d.day.toString().padLeft(2, '0')} ${months[d.month - 1]} ${d.year}');
      }
      results = results.where((r) => weekDates.contains(r['date'])).toList();
    } else if (_activeFilter == 'This Month') {
      // Month-Year matching, e.g. "Aug 2026"
      final String monthYearStr = '${months[now.month - 1]} ${now.year}';
      results = results
          .where((r) => (r['date'] as String).contains(monthYearStr))
          .toList();
    }

    return results;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Mileage History'),
        centerTitle: true,
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ── Search Section ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: SearchBar(
                controller: _searchController,
                hintText: 'Search by date or bus number...',
                leading: const Icon(Icons.search, color: Color(0xFF1565C0)),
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

            // ── Filter Chips Row ──
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: Row(
                children: [
                  _buildFilterChip('All'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Today'),
                  const SizedBox(width: 8),
                  _buildFilterChip('This Week'),
                  const SizedBox(width: 8),
                  _buildFilterChip('This Month'),
                ],
              ),
            ),

            // ── Records List ──
            Expanded(
              child: _filteredRecords.isEmpty
                  ? const Center(
                      child: Text(
                        'No records found',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 8.0,
                      ),
                      itemCount: _filteredRecords.length,
                      itemBuilder: (context, index) {
                        final record = _filteredRecords[index];
                        final double distance = record['distance'] as double;
                        final double fuel = record['fuel'] as double;
                        final double mileage = double.parse(
                          (distance / fuel).toStringAsFixed(2),
                        );
                        final String status = record['status'] as String;
                        final Color statusColor = record['color'] as Color;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Top Header Row
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.calendar_today,
                                          size: 16,
                                          color: Colors.grey,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          record['date'] as String,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(
                                              0xFF1565C0,
                                            ).withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Text(
                                            record['bus'] as String,
                                            style: const TextStyle(
                                              color: Color(0xFF1565C0),
                                              fontWeight: FontWeight.bold,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: statusColor.withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        status,
                                        style: TextStyle(
                                          color: statusColor,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 24),

                                // Metrics Grid Row
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    _buildMileInfoCol(
                                      'Distance',
                                      '${distance.toInt()} km',
                                    ),
                                    _buildMileInfoCol(
                                      'Fuel Used',
                                      '${fuel.toStringAsFixed(1)} L',
                                    ),
                                    _buildMileInfoCol(
                                      'Mileage',
                                      '$mileage km/L',
                                      isHighlighted: true,
                                      highlightColor: statusColor,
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
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final bool isSelected = _activeFilter == label;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _activeFilter = label;
          });
        }
      },
      selectedColor: const Color(0xFF1565C0).withOpacity(0.15),
      checkmarkColor: const Color(0xFF1565C0),
      labelStyle: TextStyle(
        color: isSelected ? const Color(0xFF1565C0) : Colors.grey[700],
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      backgroundColor: Colors.grey[100],
      side: BorderSide(
        color: isSelected ? const Color(0xFF1565C0) : Colors.grey[300]!,
        width: 1,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  Widget _buildMileInfoCol(
    String label,
    String value, {
    bool isHighlighted = false,
    Color? highlightColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: isHighlighted ? 16 : 14,
            fontWeight: FontWeight.bold,
            color: isHighlighted ? highlightColor : Colors.black87,
          ),
        ),
      ],
    );
  }
}
