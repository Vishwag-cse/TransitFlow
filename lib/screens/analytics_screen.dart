import 'package:flutter/material.dart';
import '../repositories/analytics_repository.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final AnalyticsRepository _analyticsRepository = AnalyticsRepository();
  int _retryKey = 0;

  void _retry() {
    setState(() {
      _retryKey++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Analytics Dashboard'),
        centerTitle: true,
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: StreamBuilder<AnalyticsData>(
          key: ValueKey(_retryKey),
          stream: _analyticsRepository.streamAnalytics(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: Colors.red,
                        size: 60,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Unable to load analytics.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF1E3A8A),
                        ),
                        onPressed: _retry,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final data = snapshot.data;
            
            // Build dynamic KPIs from Firestore values
            final List<Map<String, dynamic>> kpis = [
              {
                'title': 'Total Buses',
                'value': '${data?.totalBuses ?? 0}',
                'icon': Icons.directions_bus_rounded,
                'desc': 'Fleet total',
              },
              {
                'title': 'Running Buses',
                'value': '${data?.runningBuses ?? 0}',
                'icon': Icons.directions_run_rounded,
                'desc': 'Active now',
              },
              {
                'title': 'Delayed Buses',
                'value': '${data?.delayedBuses ?? 0}',
                'icon': Icons.warning_amber_rounded,
                'desc': 'Need attention',
              },
              {
                'title': 'Inactive Buses',
                'value': '${data?.inactiveBuses ?? 0}',
                'icon': Icons.pause_circle_rounded,
                'desc': 'Stopped / Maintenance',
              },
              {
                'title': 'Total Drivers',
                'value': '${data?.totalDrivers ?? 0}',
                'icon': Icons.person_rounded,
                'desc': 'Fleet drivers',
              },
              {
                'title': 'Total Students',
                'value': '${data?.totalStudents ?? 0}',
                'icon': Icons.people_rounded,
                'desc': 'Registered students',
              },
              {
                'title': 'Total Routes',
                'value': '${data?.totalRoutes ?? 0}',
                'icon': Icons.route_rounded,
                'desc': 'Active routes',
              },
              {
                'title': 'Fuel Consumed',
                'value': '${data?.fuelConsumed.toStringAsFixed(1) ?? "0.0"} L',
                'icon': Icons.local_gas_station_rounded,
                'desc': 'Total logs sum',
              },
              {
                'title': 'Trips Today',
                'value': '${data?.tripsToday ?? 0}',
                'icon': Icons.today_rounded,
                'desc': 'Completed today',
              },
              {
                'title': 'Students Carried',
                'value': '${data?.studentsCarried ?? 0}',
                'icon': Icons.hail_rounded,
                'desc': 'Completed trip passengers',
              },
            ];

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Key Performance Metrics',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // KPI Grid
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.5,
                    ),
                    itemCount: kpis.length,
                    itemBuilder: (context, index) {
                      final kpi = kpis[index];
                      final isAlert = kpi['title'] == 'Delayed Buses' && kpi['value'] != '0';
                      return Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    kpi['icon'] as IconData,
                                    color: isAlert ? Colors.orange[800] : const Color(0xFF1E3A8A),
                                    size: 20,
                                  ),
                                  const Spacer(),
                                  Text(
                                    kpi['value'] as String,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: isAlert ? Colors.orange[800] : Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                kpi['title'] as String,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                kpi['desc'] as String,
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 10,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // Fuel Consumption chart
                  Text(
                    'Weekly Fuel Consumption (Litres)',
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
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            height: 120,
                            child: CustomPaint(
                              painter: FuelBarChartPainter(),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Text('Mon', style: TextStyle(fontSize: 11, color: Colors.grey)),
                              Text('Tue', style: TextStyle(fontSize: 11, color: Colors.grey)),
                              Text('Wed', style: TextStyle(fontSize: 11, color: Colors.grey)),
                              Text('Thu', style: TextStyle(fontSize: 11, color: Colors.grey)),
                              Text('Fri', style: TextStyle(fontSize: 11, color: Colors.grey)),
                              Text('Sat', style: TextStyle(fontSize: 11, color: Colors.grey)),
                              Text('Sun', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Daily Trip Trends
                  Text(
                    'Completed Daily Trips (Last 7 Days)',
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
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            height: 120,
                            child: CustomPaint(
                              painter: TripLineChartPainter(),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Text('23 Jul', style: TextStyle(fontSize: 11, color: Colors.grey)),
                              Text('24 Jul', style: TextStyle(fontSize: 11, color: Colors.grey)),
                              Text('25 Jul', style: TextStyle(fontSize: 11, color: Colors.grey)),
                              Text('26 Jul', style: TextStyle(fontSize: 11, color: Colors.grey)),
                              Text('27 Jul', style: TextStyle(fontSize: 11, color: Colors.grey)),
                              Text('28 Jul', style: TextStyle(fontSize: 11, color: Colors.grey)),
                              Text('29 Jul', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// ── Custom Bar Chart Painter ──
class FuelBarChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final barPaint = Paint()
      ..color = const Color(0xFF1E3A8A)
      ..style = PaintingStyle.fill;

    final gridPaint = Paint()
      ..color = Colors.grey[200]!
      ..strokeWidth = 1.0;

    for (int i = 0; i <= 3; i++) {
      final double y = size.height - (i * (size.height / 3));
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final double widthSegment = size.width / 7;
    final List<double> values = [42.0, 35.0, 50.0, 48.0, 38.0, 20.0, 12.0];
    final double maxValue = 55.0;

    for (int i = 0; i < values.length; i++) {
      final double barHeight = (values[i] / maxValue) * (size.height - 10);
      final double left = (i * widthSegment) + (widthSegment * 0.25);
      final double right = ((i + 1) * widthSegment) - (widthSegment * 0.25);
      final double top = size.height - barHeight;
      final double bottom = size.height;

      final barRRect = RRect.fromRectAndCorners(
        Rect.fromLTRB(left, top, right, bottom),
        topLeft: const Radius.circular(4),
        topRight: const Radius.circular(4),
      );
      canvas.drawRRect(barRRect, barPaint);

      final textPainter = TextPainter(
        text: TextSpan(
          text: '${values[i].toInt()}',
          style: const TextStyle(
            fontSize: 9,
            color: Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(left + (right - left - textPainter.width) / 2, top - 12),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Custom Line Chart Painter ──
class TripLineChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = const Color(0xFF1E3A8A)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    final dotPaint = Paint()
      ..color = const Color(0xFF1E3A8A)
      ..style = PaintingStyle.fill;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFF1E3A8A).withOpacity(0.3),
          const Color(0xFF1E3A8A).withOpacity(0.0),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final gridPaint = Paint()
      ..color = Colors.grey[200]!
      ..strokeWidth = 1.0;

    for (int i = 0; i <= 3; i++) {
      final double y = size.height - (i * (size.height / 3));
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final double widthSegment = size.width / 7;
    final List<double> values = [40.0, 45.0, 42.0, 48.0, 46.0, 35.0, 48.0];
    final double maxValue = 55.0;

    final Path path = Path();
    final Path areaPath = Path();

    final double firstX = (0 * widthSegment) + (widthSegment / 2);
    final double firstY = size.height - ((values[0] / maxValue) * (size.height - 15));

    path.moveTo(firstX, firstY);
    areaPath.moveTo(firstX, size.height);
    areaPath.lineTo(firstX, firstY);

    for (int i = 1; i < values.length; i++) {
      final double x = (i * widthSegment) + (widthSegment / 2);
      final double y = size.height - ((values[i] / maxValue) * (size.height - 15));
      path.lineTo(x, y);
      areaPath.lineTo(x, y);
    }

    final double lastX = ((values.length - 1) * widthSegment) + (widthSegment / 2);
    areaPath.lineTo(lastX, size.height);
    areaPath.close();

    canvas.drawPath(areaPath, fillPaint);
    canvas.drawPath(path, linePaint);

    for (int i = 0; i < values.length; i++) {
      final double x = (i * widthSegment) + (widthSegment / 2);
      final double y = size.height - ((values[i] / maxValue) * (size.height - 15));

      canvas.drawCircle(Offset(x, y), 5.0, dotPaint);

      final textPainter = TextPainter(
        text: TextSpan(
          text: '${values[i].toInt()}',
          style: const TextStyle(
            fontSize: 9,
            color: Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(x - textPainter.width / 2, y - 14));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
