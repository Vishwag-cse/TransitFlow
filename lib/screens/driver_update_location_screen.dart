import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/demo_tracking_service.dart';

class DriverUpdateLocationScreen extends StatefulWidget {
  const DriverUpdateLocationScreen({super.key});

  @override
  State<DriverUpdateLocationScreen> createState() =>
      _DriverUpdateLocationScreenState();
}

class _DriverUpdateLocationScreenState extends State<DriverUpdateLocationScreen>
    with SingleTickerProviderStateMixin {
  bool _isTripActive = false;
  String _gpsStatus = 'Inactive';
  String _lastUpdatedTime = '--:--';
  String _busNumber = 'Bus Loading...';
  String _routeName = 'Route Loading...';
  String? _docId;

  // Route stops definition
  List<String> _stops = [
    'Main Gate',
    'Hostel Block',
    'Library',
    'Admin Block',
    'College Block A',
  ];

  int _currentStopIndex = 0;
  double _distanceCovered = 0.0;
  double _remainingDistance = 12.5;
  int _etaMinutes = 25;
  double _currentSpeed = 0.0;

  Timer? _simTimer;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _loadDriverAndBus();
  }

  void _loadDriverAndBus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.email != null) {
      final query = await FirebaseFirestore.instance
          .collection('drivers')
          .where('email', isEqualTo: user.email!.trim())
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        final driverData = query.docs.first.data();
        final busName = driverData['bus'] ?? driverData['assignedBus'] ?? 'Unassigned';
        final routeName = driverData['route'] ?? driverData['routeName'] ?? 'Unassigned';

        setState(() {
          _busNumber = busName;
          _routeName = routeName;
          
          // Dynamically load the stops for the bus from our demo data
          final normalized = DemoTrackingService.normalizeBusNumber(busName);
          final demoRoute = DemoTrackingService.routes[normalized];
          if (demoRoute != null) {
            _stops = demoRoute.stops.map((s) => s.name).toList();
          }
        });

        final busQuery = await FirebaseFirestore.instance
            .collection('buses')
            .where('number', isEqualTo: busName)
            .limit(1)
            .get();

        if (busQuery.docs.isNotEmpty) {
          _docId = busQuery.docs.first.id;
        }
      } else {
        // Fallback for demo when not found in Firestore
        setState(() {
          _busNumber = 'Bus 07';
          _routeName = DemoTrackingService.routes['Bus 07']!.routeName;
          _stops = DemoTrackingService.routes['Bus 07']!.stops.map((s) => s.name).toList();
        });
      }
    } else {
      // Offline fallback
      setState(() {
        _busNumber = 'Bus 07';
        _routeName = DemoTrackingService.routes['Bus 07']!.routeName;
        _stops = DemoTrackingService.routes['Bus 07']!.stops.map((s) => s.name).toList();
      });
    }
  }

  @override
  void dispose() {
    _simTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _startTrip() {
    setState(() {
      _isTripActive = true;
      _gpsStatus = 'Active';
      _currentStopIndex = 0;
      _distanceCovered = 0.0;
      _remainingDistance = 12.5;
      _etaMinutes = 25;
      _currentSpeed = 40.0;
      _updateTimestamp();
    });

    // Start Demo Mode Trip locally
    DemoTrackingService.instance.startDemoTrip(_busNumber, _routeName, 'Rajesh Kumar');
    DemoTrackingService.instance.updateDemoStopIndex(_busNumber, _currentStopIndex);

    _updateLocationInFirestore();

    // Start periodic simulation timer
    _simTimer?.cancel();
    _simTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (!mounted) return;
      setState(() {
        if (_isTripActive && _currentStopIndex < _stops.length - 1) {
          // Fluctuate speed slightly
          _currentSpeed = 35.0 + math.Random().nextInt(20);

          // Increment distance covered
          _distanceCovered = double.parse(
            (_distanceCovered + 0.1).toStringAsFixed(1),
          );
          _remainingDistance = double.parse(
            math.max(0.0, 12.5 - _distanceCovered).toStringAsFixed(1),
          );

          // Decrease ETA
          _etaMinutes = math.max(1, (25 - (_distanceCovered * 2).toInt()));

          _updateTimestamp();
          
          // Sync double progress with Demo Service
          final double progressFraction = (_distanceCovered / 12.5) * (_stops.length - 1);
          DemoTrackingService.instance.updateDemoProgress(_busNumber, progressFraction);
          
          _updateLocationInFirestore();
        }
      });
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Trip started. GPS tracking active.')),
    );
  }

  void _updateCurrentStop() {
    if (!_isTripActive) return;
    if (_currentStopIndex < _stops.length - 1) {
      setState(() {
        _currentStopIndex++;
        _distanceCovered = double.parse(
          (_currentStopIndex * (12.5 / (_stops.length - 1))).toStringAsFixed(1),
        );
        _remainingDistance = double.parse(
          math.max(0.0, 12.5 - _distanceCovered).toStringAsFixed(1),
        );
        _etaMinutes = math.max(2, 25 - (_currentStopIndex * (25 ~/ (_stops.length - 1))));
        _updateTimestamp();
      });
      
      // Update Demo Service stop index
      DemoTrackingService.instance.updateDemoStopIndex(_busNumber, _currentStopIndex);
      
      _updateLocationInFirestore();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Current stop updated to: ${_stops[_currentStopIndex]}',
          ),
        ),
      );
    }
  }

  void _reachNextStop() {
    if (!_isTripActive) return;
    _updateCurrentStop();
  }

  void _endTrip() {
    _simTimer?.cancel();
    setState(() {
      _isTripActive = false;
      _gpsStatus = 'Inactive';
      _currentSpeed = 0.0;
      _currentStopIndex = _stops.length - 1;
      _distanceCovered = 12.5;
      _remainingDistance = 0.0;
      _etaMinutes = 0;
      _updateTimestamp();
    });
    
    // Stop local demo trip
    DemoTrackingService.instance.stopDemoTrip(_busNumber);

    _updateLocationInFirestore();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Trip completed. GPS tracking stopped.')),
    );
  }

  void _updateTimestamp() {
    final now = DateTime.now();
    _lastUpdatedTime =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
  }

  void _updateLocationInFirestore() async {
    // Resolve lat/lng from DemoTrackingService if available
    final normalized = DemoTrackingService.normalizeBusNumber(_busNumber);
    final demoRoute = DemoTrackingService.routes[normalized];
    
    double lat = 11.1075;
    double lng = 77.1005;
    if (demoRoute != null && _currentStopIndex < demoRoute.stops.length) {
      lat = demoRoute.stops[_currentStopIndex].latitude;
      lng = demoRoute.stops[_currentStopIndex].longitude;
    } else {
      // Mock latitude/longitude coords matching stops fallback
      final List<Map<String, double>> coordinates = [
        {'lat': 12.9716, 'lng': 77.5946},
        {'lat': 12.9780, 'lng': 77.5980},
        {'lat': 12.9820, 'lng': 77.6010},
        {'lat': 12.9870, 'lng': 77.6040},
        {'lat': 12.9920, 'lng': 77.6080},
      ];
      final stopIndex = math.min(_currentStopIndex, coordinates.length - 1);
      lat = coordinates[stopIndex]['lat']!;
      lng = coordinates[stopIndex]['lng']!;
    }

    if (_docId != null) {
      final user = FirebaseAuth.instance.currentUser;
      String routeId = _routeName;
      try {
        final busSnap = await FirebaseFirestore.instance.collection('buses').doc(_docId).get();
        if (busSnap.exists) {
          final busData = busSnap.data() as Map<String, dynamic>;
          routeId = busData['routeId'] ?? busData['route'] ?? _routeName;
        }
      } catch (e) {
        debugPrint('Error getting bus route: $e');
      }

      try {
        await FirebaseFirestore.instance.collection('buses').doc(_docId).update({
          'status': _isTripActive ? 'On Route' : 'Idle',
          'currentStop': _stops[_currentStopIndex],
          'distanceCovered': _distanceCovered,
          'remainingDistance': _remainingDistance,
          'etaMinutes': _etaMinutes,
          'speed': _currentSpeed,
          'lat': lat,
          'lng': lng,
          'currentLatitude': lat,
          'currentLongitude': lng,
          'latitude': lat,
          'longitude': lng,
          'lastUpdated': FieldValue.serverTimestamp(),
          'timestamp': FieldValue.serverTimestamp(),
          'driverId': user?.uid ?? '',
          'routeId': routeId,
        });
      } catch (e) {
        debugPrint("Error updating location in Firestore: $e");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Update Bus Location'),
        centerTitle: true,
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Bus Information Header Card ──
              Card(
                color: const Color(0xFFF5F9FD),
                shape: RoundedRectangleBorder(
                  side: BorderSide(
                    color: const Color(0xFF1565C0).withOpacity(0.1),
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1565C0).withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.directions_bus_rounded,
                          color: Color(0xFF1565C0),
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Assigned Bus: $_busNumber',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1565C0),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Route: $_routeName',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.grey[700],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ── Active Trip Metrics Block ──
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      // Status row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              AnimatedBuilder(
                                animation: _pulseController,
                                builder: (context, child) {
                                  return Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _gpsStatus == 'Active'
                                          ? Colors.green.withOpacity(
                                              _pulseController.value,
                                            )
                                          : Colors.grey,
                                      border: Border.all(
                                        color: _gpsStatus == 'Active'
                                            ? Colors.green
                                            : Colors.grey,
                                        width: 1.5,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'GPS Status: $_gpsStatus',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            'Last Updated: $_lastUpdatedTime',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),

                      // Metrics Grid
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildMetricColumn(
                            'Distance',
                            '$_distanceCovered km',
                            Icons.map_rounded,
                          ),
                          _buildMetricColumn(
                            'Remaining',
                            '$_remainingDistance km',
                            Icons.navigation_rounded,
                          ),
                          _buildMetricColumn(
                            'ETA',
                            '$_etaMinutes min',
                            Icons.timer_rounded,
                          ),
                          _buildMetricColumn(
                            'Speed',
                            '${_currentSpeed.toInt()} km/h',
                            Icons.speed_rounded,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // ── Stop Information Panel ──
              Card(
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'CURRENT STOP',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _stops[_currentStopIndex],
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1565C0),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(height: 40, width: 1, color: Colors.grey[300]),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'NEXT STOP',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _currentStopIndex < _stops.length - 1
                                  ? _stops[_currentStopIndex + 1]
                                  : 'Terminated',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _currentStopIndex < _stops.length - 1
                                    ? Colors.black87
                                    : Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // ── Animated Route Visualization ──
              Text(
                'Route Progress',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Card(
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 24.0,
                    horizontal: 16.0,
                  ),
                  child: CustomPaint(
                    size: const Size(double.infinity, 80),
                    painter: RoutePainter(
                      totalStops: _stops.length,
                      currentStopIndex: _currentStopIndex,
                      progress: _isTripActive
                          ? (_currentStopIndex / (_stops.length - 1))
                          : (_currentStopIndex == _stops.length - 1
                                ? 1.0
                                : 0.0),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // ── Controls Block ──
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!_isTripActive)
                    ElevatedButton.icon(
                      onPressed: _startTrip,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text(
                        'Start Trip',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1565C0),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    )
                  else ...[
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _updateCurrentStop,
                            icon: const Icon(Icons.location_on_rounded),
                            label: const Text('Update Stop'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange[800],
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _reachNextStop,
                            icon: const Icon(Icons.skip_next_rounded),
                            label: const Text('Reach Next'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1565C0),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _endTrip,
                      icon: const Icon(Icons.stop_rounded, color: Colors.red),
                      label: const Text(
                        'End Trip',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricColumn(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF1565C0).withOpacity(0.8), size: 24),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}

// ── Custom Route Painter for Animated Path ──
class RoutePainter extends CustomPainter {
  final int totalStops;
  final int currentStopIndex;
  final double progress;

  RoutePainter({
    required this.totalStops,
    required this.currentStopIndex,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = Colors.grey[300]!
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round;

    final progressPaint = Paint()
      ..color = const Color(0xFF1565C0)
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round;

    final stopOuterPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final stopBorderPaint = Paint()
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final double startX = 20.0;
    final double endX = size.width - 20.0;
    final double centerY = size.height / 2;
    final double segmentWidth = (endX - startX) / (totalStops - 1);

    // Draw background path
    canvas.drawLine(Offset(startX, centerY), Offset(endX, centerY), linePaint);

    // Draw progress path
    final currentProgressX = startX + (endX - startX) * progress;
    canvas.drawLine(
      Offset(startX, centerY),
      Offset(currentProgressX, centerY),
      progressPaint,
    );

    // Draw stops
    for (int i = 0; i < totalStops; i++) {
      final double stopX = startX + i * segmentWidth;
      final bool isVisited = i <= currentStopIndex;
      final bool isCurrent = i == currentStopIndex;

      // Color coding for stops
      stopBorderPaint.color = isCurrent
          ? Colors.orange[800]!
          : (isVisited ? const Color(0xFF1565C0) : Colors.grey[400]!);

      // Draw stop point circle
      canvas.drawCircle(Offset(stopX, centerY), 9.0, stopOuterPaint);
      canvas.drawCircle(Offset(stopX, centerY), 9.0, stopBorderPaint);

      // Draw inner core for active/current stops
      if (isVisited) {
        final corePaint = Paint()
          ..color = isCurrent ? Colors.orange[800]! : const Color(0xFF1565C0)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(Offset(stopX, centerY), 5.5, corePaint);
      }
    }

    // Draw moving bus indicator above/on centerY
    final busPositionX = currentProgressX;
    final busIconPaint = Paint()..color = const Color(0xFF1565C0);

    // Simple custom drawing of a bus shape (rounded rect + tires)
    final RRect busBody = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(busPositionX, centerY - 14),
        width: 26,
        height: 16,
      ),
      const Radius.circular(4),
    );
    canvas.drawRRect(busBody, busIconPaint);

    // Front window
    final windowPaint = Paint()..color = Colors.white;
    canvas.drawRect(
      Rect.fromLTWH(busPositionX + 5, centerY - 20, 6, 8),
      windowPaint,
    );

    // Tires
    final tirePaint = Paint()..color = Colors.black87;
    canvas.drawCircle(Offset(busPositionX - 6, centerY - 5), 3.0, tirePaint);
    canvas.drawCircle(Offset(busPositionX + 6, centerY - 5), 3.0, tirePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
