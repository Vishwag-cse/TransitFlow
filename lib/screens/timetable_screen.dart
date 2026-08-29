import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  StreamSubscription? _timetableSub;
  bool _isAdmin = false;

  final List<String> _tabs = ['Morning', 'Evening'];
  final Set<String> _expandedIds = {};

  // Timetable data grouped by shift
  final Map<String, List<Map<String, dynamic>>> _schedule = {
    'Morning': [],
    'Evening': [],
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _checkUserRoleAndListen();
  }

  Future<void> _checkUserRoleAndListen() async {
    // Check if user is Admin
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final role = await AuthService().getUserRole(user.uid);
        if (mounted) {
          setState(() {
            _isAdmin = (role == 'Administrator');
          });
        }
      } catch (e) {
        debugPrint('Error fetching user role: $e');
      }
    }

    // Seed data if empty, then start listening
    await _seedTimetableIfEmpty();
    _listenToTimetable();
  }

  /// Seeds realistic college routes that terminate at Sri Shakthi Institute
  Future<void> _seedTimetableIfEmpty() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('timetable').get();
      bool needsReseed = false;
      if (snapshot.docs.isEmpty) {
        needsReseed = true;
      } else {
        // Check if there are old routes (like Bus 02) or if there are afternoon shifts
        for (var doc in snapshot.docs) {
          final data = doc.data();
          final bus = data['busNumber']?.toString() ?? '';
          final scheduleType = data['scheduleType']?.toString() ?? '';
          if (bus == 'Bus 02' || scheduleType == 'Afternoon' || !['Bus 01', 'Bus 03', 'Bus 04', 'Bus 05', 'Bus 07', 'Bus 24'].contains(bus)) {
            needsReseed = true;
            break;
          }
        }
      }

      if (needsReseed) {
        // Delete any existing timetable entries to perform a clean migration
        for (var doc in snapshot.docs) {
          await doc.reference.delete();
        }

        final List<Map<String, dynamic>> defaultTimetables = [];

        // Define our 6 buses and their routes
        final List<Map<String, dynamic>> routesConfig = [
          {
            'bus': 'Bus 07',
            'name': 'Pollachi Route',
            'stops': [
              'Pollachi',
              'Mahalingapuram',
              'Kinathukadavu',
              'Eachanari',
              'Sundarapuram',
              'Ukkadam',
              'Coimbatore',
              'Sri Shakthi Institute of Engineering and Technology'
            ],
            'mTimes': ['07:00 AM', '07:08 AM', '07:20 AM', '07:35 AM', '07:42 AM', '07:52 AM', '08:02 AM', '08:20 AM'],
            'aTimes': ['12:10 PM', '12:18 PM', '12:30 PM', '12:45 PM', '12:52 PM', '01:02 PM', '01:12 PM', '01:30 PM'],
            'eTimes': ['04:30 PM', '04:38 PM', '04:50 PM', '05:05 PM', '05:12 PM', '05:22 PM', '05:32 PM', '05:50 PM'],
          },
          {
            'bus': 'Bus 24',
            'name': 'Coimbatore Route',
            'stops': [
              'Gandhipuram',
              'Peelamedu',
              'Hope College',
              'Singanallur',
              'Ondipudur',
              'Eachanari',
              'Sri Shakthi Institute of Engineering and Technology'
            ],
            'mTimes': ['07:15 AM', '07:25 AM', '07:32 AM', '07:42 AM', '07:50 AM', '08:05 AM', '08:20 AM'],
            'aTimes': ['12:25 PM', '12:35 PM', '12:42 PM', '12:52 PM', '01:00 PM', '01:15 PM', '01:30 PM'],
            'eTimes': ['04:45 PM', '04:55 PM', '05:02 PM', '05:12 PM', '05:20 PM', '05:35 PM', '05:50 PM'],
          },
          {
            'bus': 'Bus 03',
            'name': 'Mettupalayam Route',
            'stops': [
              'Mettupalayam',
              'Karamadai',
              'Periyanaickenpalayam',
              'Narasimhanaickenpalayam',
              'Thudiyalur',
              'Kovilpalayam',
              'Sri Shakthi Institute of Engineering and Technology'
            ],
            'mTimes': ['06:50 AM', '07:00 AM', '07:15 AM', '07:22 AM', '07:35 AM', '07:55 AM', '08:20 AM'],
            'aTimes': ['12:00 PM', '12:10 PM', '12:25 PM', '12:32 PM', '12:45 PM', '01:05 PM', '01:30 PM'],
            'eTimes': ['04:20 PM', '04:30 PM', '04:45 PM', '04:52 PM', '05:05 PM', '05:25 PM', '05:50 PM'],
          },
          {
            'bus': 'Bus 01',
            'name': 'Annur Route',
            'stops': [
              'Annur',
              'Kanjampalli',
              'Kovilpalayam',
              'Saravanampatti',
              'Ganapathy',
              'Peelamedu',
              'Sri Shakthi Institute of Engineering and Technology'
            ],
            'mTimes': ['07:10 AM', '07:20 AM', '07:35 AM', '07:50 AM', '08:00 AM', '08:10 AM', '08:20 AM'],
            'aTimes': ['12:20 PM', '12:30 PM', '12:45 PM', '01:00 PM', '01:10 PM', '01:20 PM', '01:30 PM'],
            'eTimes': ['04:40 PM', '04:50 PM', '05:05 PM', '05:20 PM', '05:30 PM', '05:40 PM', '05:50 PM'],
          },
          {
            'bus': 'Bus 04',
            'name': 'Pollachi South Route',
            'stops': [
              'Pollachi',
              'Negamam',
              'Kinathukadavu',
              'Madukkarai',
              'Eachanari',
              'Sundarapuram',
              'Sri Shakthi Institute of Engineering and Technology'
            ],
            'mTimes': ['06:55 AM', '07:10 AM', '07:25 AM', '07:45 AM', '07:55 AM', '08:02 AM', '08:20 AM'],
            'aTimes': ['12:05 PM', '12:20 PM', '12:35 PM', '12:55 PM', '01:05 PM', '01:12 PM', '01:30 PM'],
            'eTimes': ['04:25 PM', '04:40 PM', '04:55 PM', '05:15 PM', '05:25 PM', '05:32 PM', '05:50 PM'],
          },
          {
            'bus': 'Bus 05',
            'name': 'Sulur Route',
            'stops': [
              'Sulur',
              'Irugur',
              'Singanallur',
              'Ramanathapuram',
              'Ukkadam',
              'Eachanari',
              'Sri Shakthi Institute of Engineering and Technology'
            ],
            'mTimes': ['07:15 AM', '07:25 AM', '07:35 AM', '07:45 AM', '07:55 AM', '08:05 AM', '08:20 AM'],
            'aTimes': ['12:25 PM', '12:35 PM', '12:45 PM', '12:55 PM', '01:05 PM', '01:15 PM', '01:30 PM'],
            'eTimes': ['04:45 PM', '04:55 PM', '05:05 PM', '05:15 PM', '05:25 PM', '05:35 PM', '05:50 PM'],
          },
        ];

        for (var config in routesConfig) {
          final busNum = config['bus'] as String;
          final routeName = config['name'] as String;
          final stops = config['stops'] as List<String>;

          // Morning Shift
          final mTimes = config['mTimes'] as List<String>;
          defaultTimetables.add({
            'busNumber': busNum,
            'routeName': '$routeName (Morning)',
            'scheduleType': 'Morning',
            'departureTime': mTimes.first,
            'arrivalTime': mTimes.last,
            'stops': List.generate(stops.length, (i) => {'stopName': stops[i], 'time': mTimes[i]}),
          });



          // Evening Shift
          final eTimes = config['eTimes'] as List<String>;
          defaultTimetables.add({
            'busNumber': busNum,
            'routeName': '$routeName (Evening)',
            'scheduleType': 'Evening',
            'departureTime': eTimes.first,
            'arrivalTime': eTimes.last,
            'stops': List.generate(stops.length, (i) => {'stopName': stops[i], 'time': eTimes[i]}),
          });
        }

        for (var t in defaultTimetables) {
          await FirebaseFirestore.instance.collection('timetable').add(t);
        }
      }
    } catch (e) {
      debugPrint('Error seeding default timetables: $e');
    }
  }

  void _listenToTimetable() {
    _timetableSub = FirebaseFirestore.instance.collection('timetable').snapshots().listen((snapshot) {
      if (mounted) {
        setState(() {
          _schedule['Morning']!.clear();
          _schedule['Evening']!.clear();

          for (var doc in snapshot.docs) {
            final data = doc.data();
            final docId = doc.id;
            final busNumber = data['busNumber'] as String? ?? 'Bus';
            final routeName = data['routeName'] as String? ?? '';
            final scheduleType = data['scheduleType'] as String? ?? 'Morning';
            final departureTime = data['departureTime'] as String? ?? '';
            final arrivalTime = data['arrivalTime'] as String? ?? '';

            final List<Map<String, String>> stops = [];
            final rawStops = data['stops'] as List?;
            if (rawStops != null) {
              for (var s in rawStops) {
                if (s is Map) {
                  stops.add({
                    'stopName': s['stopName']?.toString() ?? '',
                    'time': s['time']?.toString() ?? '',
                  });
                }
              }
            }

            if (_schedule.containsKey(scheduleType)) {
              _schedule[scheduleType]!.add({
                'id': docId,
                'bus': busNumber,
                'route': routeName,
                'depart': departureTime,
                'arrive': arrivalTime,
                'stops': stops,
                'scheduleType': scheduleType,
              });
            }
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _timetableSub?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  void _confirmDelete(String id) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Timetable', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('Are you sure you want to delete this timetable entry?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              final scaffoldMessenger = ScaffoldMessenger.of(context);
              Navigator.pop(dialogContext);
              try {
                await FirebaseFirestore.instance.collection('timetable').doc(id).delete();
                scaffoldMessenger.showSnackBar(
                  const SnackBar(content: Text('Timetable deleted successfully')),
                );
              } catch (e) {
                scaffoldMessenger.showSnackBar(
                  SnackBar(content: Text('Failed to delete timetable: $e')),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showAddEditDialog({Map<String, dynamic>? entry}) {
    final bool isEdit = entry != null;
    final busController = TextEditingController(text: isEdit ? entry['bus'] : '');
    final routeController = TextEditingController(text: isEdit ? entry['route'] : '');

    String selectedShift = isEdit ? (entry['scheduleType'] ?? _tabs[_tabController.index]) : _tabs[_tabController.index];

    List<Map<String, String>> stops = [];
    if (isEdit && entry['stops'] != null) {
      final List<dynamic> rawStops = entry['stops'];
      for (var s in rawStops) {
        stops.add({
          'stopName': s['stopName']?.toString() ?? '',
          'time': s['time']?.toString() ?? '',
        });
      }
    }

    if (stops.isEmpty) {
      stops = [
        {'stopName': '', 'time': ''},
        {'stopName': 'Sri Shakthi Institute of Engineering and Technology', 'time': ''},
      ];
    }

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                isEdit ? 'Edit Timetable' : 'Add Timetable',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: busController,
                        decoration: const InputDecoration(labelText: 'Bus Number (e.g. Bus 01)'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: routeController,
                        decoration: const InputDecoration(labelText: 'Route Name (e.g. Pollachi → Campus)'),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedShift,
                        items: _tabs.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() {
                              selectedShift = val;
                            });
                          }
                        },
                        decoration: const InputDecoration(labelText: 'Schedule Shift'),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Stops',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          TextButton.icon(
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Add Stop'),
                            onPressed: () {
                              setDialogState(() {
                                if (stops.isNotEmpty) {
                                  stops.insert(stops.length - 1, {'stopName': '', 'time': ''});
                                } else {
                                  stops.add({'stopName': '', 'time': ''});
                                }
                              });
                            },
                          )
                        ],
                      ),
                      const SizedBox(height: 8),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: stops.length,
                        itemBuilder: (context, idx) {
                          final isLast = idx == stops.length - 1;
                          final isFirst = idx == 0;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: TextFormField(
                                    initialValue: stops[idx]['stopName'],
                                    decoration: InputDecoration(
                                      labelText: isLast
                                          ? 'Terminal Stop (Locked)'
                                          : (isFirst ? 'Start Stop' : 'Stop ${idx + 1}'),
                                      hintText: 'Stop Name',
                                    ),
                                    onChanged: (val) {
                                      stops[idx]['stopName'] = val;
                                    },
                                    enabled: !isLast,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 2,
                                  child: TextFormField(
                                    initialValue: stops[idx]['time'],
                                    decoration: const InputDecoration(
                                      labelText: 'Time',
                                      hintText: 'e.g. 07:00 AM',
                                    ),
                                    onChanged: (val) {
                                      stops[idx]['time'] = val;
                                    },
                                  ),
                                ),
                                if (!isLast && !isFirst)
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: () {
                                      setDialogState(() {
                                        stops.removeAt(idx);
                                      });
                                    },
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    if (busController.text.trim().isEmpty || routeController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please fill all the details')),
                      );
                      return;
                    }

                    if (stops.isEmpty ||
                        !stops.last['stopName']!
                            .toLowerCase()
                            .contains('sri shakthi institute')) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Terminal stop must finish at Sri Shakthi Institute of Engineering and Technology',
                          ),
                        ),
                      );
                      return;
                    }

                    final departure = stops.first['time'] ?? '';
                    final arrival = stops.last['time'] ?? '';

                    final Map<String, dynamic> data = {
                      'busNumber': busController.text.trim(),
                      'routeName': routeController.text.trim(),
                      'scheduleType': selectedShift,
                      'departureTime': departure,
                      'arrivalTime': arrival,
                      'stops': stops,
                    };

                    final scaffoldMessenger = ScaffoldMessenger.of(context);
                    final navigator = Navigator.of(dialogContext);

                    try {
                      if (isEdit) {
                        await FirebaseFirestore.instance.collection('timetable').doc(entry['id']).update(data);
                      } else {
                        await FirebaseFirestore.instance.collection('timetable').add(data);
                      }
                      
                      navigator.pop();
                      scaffoldMessenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            isEdit ? 'Timetable updated successfully' : 'Timetable added successfully',
                          ),
                        ),
                      );
                    } catch (e) {
                      scaffoldMessenger.showSnackBar(
                        SnackBar(content: Text('Failed to save timetable: $e')),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Bus Timetable'),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: _tabs.map((shift) {
          final entries = _schedule[shift] ?? [];
          if (entries.isEmpty) {
            return Center(
              child: Text(
                'No schedule for $shift shift.',
                style: const TextStyle(color: Colors.black54, fontSize: 14),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: entries.length,
            itemBuilder: (context, index) =>
                _buildTimeRow(context, entries[index], index),
          );
        }).toList(),
      ),
      floatingActionButton: _isAdmin
          ? FloatingActionButton(
              backgroundColor: Colors.indigo,
              foregroundColor: Colors.white,
              onPressed: () => _showAddEditDialog(),
              tooltip: 'Add Timetable',
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget _buildTimeRow(
      BuildContext context, Map<String, dynamic> entry, int index) {
    final colorScheme = Theme.of(context).colorScheme;
    final String entryId = entry['id'] ?? '';
    final bool isExpanded = _expandedIds.contains(entryId);
    final List<dynamic> stopsList = entry['stops'] as List<dynamic>? ?? [];

    return GestureDetector(
      onTap: () {
        setState(() {
          if (isExpanded) {
            _expandedIds.remove(entryId);
          } else {
            _expandedIds.add(entryId);
          }
        });
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Time column
                  Column(
                    children: [
                      Text(
                        entry['depart']!,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Colors.indigo,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 1,
                        height: 20,
                        color: Colors.indigo.withOpacity(0.3),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        entry['arrive']!,
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  // Vertical divider
                  Container(
                    width: 2,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.indigo.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Route details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.indigo.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                entry['bus']!,
                                style: const TextStyle(
                                  color: Colors.indigo,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          entry['route']!,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  if (_isAdmin) ...[
                    const SizedBox(width: 8),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.indigo, size: 20),
                          onPressed: () => _showAddEditDialog(entry: entry),
                          tooltip: 'Edit Timetable',
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
                          onPressed: () => _confirmDelete(entryId),
                          tooltip: 'Delete Timetable',
                        ),
                      ],
                    ),
                  ],
                ],
              ),
              if (isExpanded && stopsList.isNotEmpty) ...[
                const Divider(height: 24),
                const Text(
                  'Stopping Points & Arrival Times:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Colors.indigo,
                  ),
                ),
                const SizedBox(height: 8),
                ...stopsList.map((stop) {
                  final stopName = stop['stopName'] ?? '';
                  final time = stop['time'] ?? '';
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.circle, size: 8, color: Colors.indigo),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            stopName,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ),
                        Text(
                          time,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.indigo,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ]
            ],
          ),
        ),
      ),
    );
  }
}
