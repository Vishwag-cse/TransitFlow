/// Tracking Screen — displays a live bus map visualization.
/// Receives a [role] parameter to adjust the UI (student / driver / admin).
/// Includes a high-fidelity custom-painted map representing streets, stops, and a moving bus.
/// Features interactive refresh animations and updates live location, ETA, and speed metrics.

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TrackingScreen extends StatefulWidget {
  /// 'student', 'driver', or 'admin'
  final String role;

  const TrackingScreen({super.key, required this.role});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> with SingleTickerProviderStateMixin {
  late AnimationController _refreshController;
  bool _isRefreshing = false;

  // ── Simulated Live Data State ──────────────────────────────────────────
  int _currentStepIndex = 1;
  double _busProgress = 0.25; // Progress along the path (0.0 to 1.0)
  double _speed = 42.0;
  int _etaMinutes = 8;
  double _distanceKm = 1.2;

  StreamSubscription? _busSub;
  String _busNumber = 'Bus 01';

  final List<Map<String, dynamic>> _routeStops = [
    {'name': 'Main Gate', 'x': 50.0, 'y': 350.0},
    {'name': 'Hostel Block', 'x': 100.0, 'y': 220.0},
    {'name': 'Library', 'x': 250.0, 'y': 200.0},
    {'name': 'Admin Block', 'x': 280.0, 'y': 80.0},
  ];

  String get _title {
    switch (widget.role) {
      case 'driver':
        return 'Update Bus Location';
      case 'admin':
        return 'Live Bus Tracking (Admin)';
      default:
        return 'Track My Bus';
    }
  }

  @override
  void initState() {
    super.initState();
    _refreshController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
    _loadStudentBusAndListen();
  }

  void _loadStudentBusAndListen() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.email != null) {
      final stuQuery = await FirebaseFirestore.instance
          .collection('students')
          .where('email', isEqualTo: user.email!.trim())
          .limit(1)
          .get();

      if (stuQuery.docs.isNotEmpty) {
        final data = stuQuery.docs.first.data();
        final assignedRoute = data['route'] ?? 'Main Gate → College Block A';

        final busQuery = await FirebaseFirestore.instance
            .collection('buses')
            .where('route', isEqualTo: assignedRoute)
            .limit(1)
            .get();

        if (busQuery.docs.isNotEmpty) {
          final busDoc = busQuery.docs.first;
          _busNumber = busDoc.data()['number'] ?? 'Bus 01';
          _listenToBus(busDoc.id);
        } else {
          _listenToBusByName('Bus 01');
        }
      } else {
        _listenToBusByName('Bus 01');
      }
    } else {
      _listenToBusByName('Bus 01');
    }
  }

  void _listenToBusByName(String busName) async {
    final busQuery = await FirebaseFirestore.instance
        .collection('buses')
        .where('number', isEqualTo: busName)
        .limit(1)
        .get();
    if (busQuery.docs.isNotEmpty) {
      _listenToBus(busQuery.docs.first.id);
    }
  }

  void _listenToBus(String docId) {
    _busSub?.cancel();
    _busSub = FirebaseFirestore.instance
        .collection('buses')
        .doc(docId)
        .snapshots()
        .listen((docSnapshot) {
      if (docSnapshot.exists && mounted) {
        final data = docSnapshot.data();
        if (data != null) {
          setState(() {
            _speed = double.tryParse(data['speed']?.toString() ?? '0.0') ?? 0.0;
            _etaMinutes = int.tryParse(data['etaMinutes']?.toString() ?? '0') ?? 0;
            _distanceKm = double.tryParse(data['remainingDistance']?.toString() ?? '0.0') ?? 0.0;

            final currentStop = data['currentStop'] ?? 'Main Gate';
            final index = _routeStops.indexWhere((stop) =>
                stop['name'].toString().toLowerCase() == currentStop.toString().toLowerCase());
            if (index != -1) {
              _currentStepIndex = index;
              _busProgress = index / (_routeStops.length - 1);
            }
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _busSub?.cancel();
    _refreshController.dispose();
    super.dispose();
  }

  /// Simulates fetching fresh GPS data and updates the bus position on the map.
  Future<void> _refreshLocation() async {
    if (_isRefreshing) return;

    setState(() {
      _isRefreshing = true;
    });

    _refreshController.repeat();

    // Reload info manually
    _loadStudentBusAndListen();
    await Future.delayed(const Duration(milliseconds: 1000));

    if (!mounted) return;

    setState(() {
      _isRefreshing = false;
      _refreshController.stop();
      _refreshController.reset();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.gps_fixed_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text('GPS Position Updated (Bus ${_routeStops[_currentStepIndex]['name']})'),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final String currentStop = _routeStops[math.max(0, _currentStepIndex - 1)]['name'];
    final String nextStop = _routeStops[_currentStepIndex]['name'];

    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        centerTitle: true,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          // Refresh Action button in appbar
          RotationTransition(
            turns: _refreshController,
            child: IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Refresh Location',
              onPressed: _refreshLocation,
            ),
          )
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isLargeScreen = constraints.maxWidth > 700;

          if (isLargeScreen) {
            // Horizontal split for wide devices
            return Row(
              children: [
                Expanded(
                  flex: 3,
                  child: _buildMapSection(colorScheme),
                ),
                Expanded(
                  flex: 2,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: colorScheme.outlineVariant, width: 1)),
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: _buildControlPanel(context, colorScheme, currentStop, nextStop),
                    ),
                  ),
                ),
              ],
            );
          }

          // Vertical stack for mobile devices
          return Column(
            children: [
              Expanded(
                child: _buildMapSection(colorScheme),
              ),
              _buildControlPanel(context, colorScheme, currentStop, nextStop),
            ],
          );
        },
      ),
    );
  }

  // ── Map view panel with customized Street graphics ────────────────────
  Widget _buildMapSection(ColorScheme colorScheme) {
    return Stack(
      children: [
        // Beautiful simulated grid map
        Positioned.fill(
          child: Container(
            color: const Color(0xFFECEFF1), // Light grayish-blue map background
            child: CustomPaint(
              painter: MapPainter(
                routeStops: _routeStops,
                progress: _busProgress,
                primaryColor: Colors.blue,
                accentColor: Colors.teal,
              ),
            ),
          ),
        ),

        // Live Floating badge
        Positioned(
          top: 16,
          left: 16,
          child: Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Live Tracking Enabled',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Map Control buttons (Zoom/Compass mockup)
        Positioned(
          top: 16,
          right: 16,
          child: Column(
            children: [
              _buildMapControlIcon(Icons.add_rounded, 'Zoom In'),
              const SizedBox(height: 8),
              _buildMapControlIcon(Icons.remove_rounded, 'Zoom Out'),
              const SizedBox(height: 8),
              _buildMapControlIcon(Icons.explore_rounded, 'Recenter Compass'),
            ],
          ),
        ),

        // Floating Refresh FAB on Map
        Positioned(
          bottom: 16,
          right: 16,
          child: FloatingActionButton(
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
            elevation: 6,
            shape: const CircleBorder(),
            onPressed: _refreshLocation,
            child: RotationTransition(
              turns: _refreshController,
              child: const Icon(Icons.gps_fixed_rounded),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMapControlIcon(IconData icon, String tooltip) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: IconButton(
        icon: Icon(icon, size: 20, color: Colors.blueGrey[700]),
        tooltip: tooltip,
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$tooltip — simulation only'),
              duration: const Duration(seconds: 1),
            ),
          );
        },
      ),
    );
  }

  // ── Info cards and details selector ───────────────────────────────────
  Widget _buildControlPanel(
    BuildContext context,
    ColorScheme colorScheme,
    String currentStop,
    String nextStop,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header info
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Campus Shuttle - Bus 42',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Driver: Rajesh Kumar • +91 9876543210',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ],
              ),
              CircleAvatar(
                backgroundColor: Colors.blue.withOpacity(0.1),
                child: IconButton(
                  icon: const Icon(Icons.phone_rounded, color: Colors.blue),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Calling Driver Rajesh Kumar...')),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Horizontal Grid cards (ETA, Distance, Speed)
          Row(
            children: [
              _buildDetailMetricCard(
                context,
                Icons.access_time_filled_rounded,
                '$_etaMinutes mins',
                'ETA',
                Colors.blue,
              ),
              const SizedBox(width: 12),
              _buildDetailMetricCard(
                context,
                Icons.social_distance_rounded,
                '$_distanceKm km',
                'Distance',
                Colors.teal,
              ),
              const SizedBox(width: 12),
              _buildDetailMetricCard(
                context,
                Icons.speed_rounded,
                '${_speed.toInt()} km/h',
                'Speed',
                Colors.orange,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Location details (Current and Next stops)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.04),
              border: Border.all(color: Colors.blue.withOpacity(0.1)),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Column(
                  children: [
                    const Icon(Icons.radio_button_checked_rounded, color: Colors.blue, size: 20),
                    Container(
                      width: 2,
                      height: 24,
                      color: Colors.blue.withOpacity(0.3),
                    ),
                    const Icon(Icons.location_on_rounded, color: Colors.redAccent, size: 20),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Current Stop',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        currentStop,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Next Destination',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        nextStop,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailMetricCard(
    BuildContext context,
    IconData icon,
    String value,
    String label,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.06),
          border: Border.all(color: color.withOpacity(0.12)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color.withOpacity(0.9),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Custom Painter to render streets and path ─────────────────────────
class MapPainter extends CustomPainter {
  final List<Map<String, dynamic>> routeStops;
  final double progress;
  final Color primaryColor;
  final Color accentColor;

  MapPainter({
    required this.routeStops,
    required this.progress,
    required this.primaryColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paintRoad = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 24.0
      ..strokeCap = StrokeCap.round;

    final paintRoadBorder = Paint()
      ..color = Colors.grey[300]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 28.0
      ..strokeCap = StrokeCap.round;

    // 1. Draw Streets Grid Background
    _drawStreet(canvas, 30.0, 100.0, size.width - 30, 100.0, paintRoadBorder, paintRoad);
    _drawStreet(canvas, 100.0, 50.0, 100.0, size.height - 50, paintRoadBorder, paintRoad);
    _drawStreet(canvas, 250.0, 50.0, 250.0, size.height - 50, paintRoadBorder, paintRoad);
    _drawStreet(canvas, 30.0, 280.0, size.width - 30, 280.0, paintRoadBorder, paintRoad);

    // 2. Draw Route Path Line
    final path = Path();
    if (routeStops.isNotEmpty) {
      path.moveTo(routeStops[0]['x'] as double, routeStops[0]['y'] as double);
      for (int i = 1; i < routeStops.length; i++) {
        path.lineTo(routeStops[i]['x'] as double, routeStops[i]['y'] as double);
      }
    }

    final paintRouteLine = Paint()
      ..color = primaryColor.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.0
      ..strokeCap = StrokeCap.round;

    final paintRouteSolid = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, paintRouteLine);
    canvas.drawPath(path, paintRouteSolid);

    // 3. Draw Stops
    final paintStopOuter = Paint()..color = Colors.white;
    final paintStopInner = Paint()..color = accentColor;
    
    for (var stop in routeStops) {
      final double x = stop['x'] as double;
      final double y = stop['y'] as double;
      
      canvas.drawCircle(Offset(x, y), 8, paintStopOuter);
      canvas.drawCircle(Offset(x, y), 5, paintStopInner);
      
      // Stop label
      final textPainter = TextPainter(
        text: TextSpan(
          text: stop['name'] as String,
          style: TextStyle(
            color: Colors.blueGrey[800],
            fontSize: 9,
            fontWeight: FontWeight.bold,
            backgroundColor: Colors.white.withOpacity(0.8),
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(x - (textPainter.width / 2), y - 20));
    }

    // 4. Calculate Bus Position and Draw Bus Marker
    Offset busPosition = Offset(routeStops[0]['x'] as double, routeStops[0]['y'] as double);
    if (routeStops.length >= 2) {
      // Linear interpolation based on progress
      double totalSegments = (routeStops.length - 1).toDouble();
      double scaledProgress = progress * totalSegments;
      int currentSegment = scaledProgress.floor();
      double segmentPct = scaledProgress - currentSegment;

      if (currentSegment >= routeStops.length - 1) {
        currentSegment = routeStops.length - 2;
        segmentPct = 1.0;
      }

      final start = routeStops[currentSegment];
      final end = routeStops[currentSegment + 1];

      final double startX = start['x'] as double;
      final double startY = start['y'] as double;
      final double endX = end['x'] as double;
      final double endY = end['y'] as double;

      busPosition = Offset(
        startX + (endX - startX) * segmentPct,
        startY + (endY - startY) * segmentPct,
      );
    }

    // Draw glowing shadow for bus
    final paintBusShadow = Paint()
      ..color = Colors.green.withOpacity(0.4)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(busPosition, 16, paintBusShadow);

    // Draw bus body
    final paintBusBody = Paint()..color = Colors.green;
    canvas.drawCircle(busPosition, 10, paintBusBody);

    // Draw bus icon indicator
    final paintBusInner = Paint()..color = Colors.white;
    canvas.drawCircle(busPosition, 5, paintBusInner);
  }

  void _drawStreet(
    Canvas canvas,
    double x1,
    double y1,
    double x2,
    double y2,
    Paint borderPaint,
    Paint fillPaint,
  ) {
    canvas.drawLine(Offset(x1, y1), Offset(x2, y2), borderPaint);
    canvas.drawLine(Offset(x1, y1), Offset(x2, y2), fillPaint);
  }

  @override
  bool shouldRepaint(covariant MapPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
