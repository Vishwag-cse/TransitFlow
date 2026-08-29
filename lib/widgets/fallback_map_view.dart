import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/demo_tracking_service.dart';

class FallbackMapView extends StatefulWidget {
  final List<DemoStop> stops;
  final double currentLat;
  final double currentLng;
  final String busNumber;
  final String currentStop;
  final String nextStop;
  final bool isOnline;

  const FallbackMapView({
    super.key,
    required this.stops,
    required this.currentLat,
    required this.currentLng,
    required this.busNumber,
    required this.currentStop,
    required this.nextStop,
    required this.isOnline,
  });

  @override
  State<FallbackMapView> createState() => _FallbackMapViewState();
}

class _FallbackMapViewState extends State<FallbackMapView>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  
  double _zoomScale = 1.2; 
  Offset _panOffset = Offset.zero;

  double _baseZoomScale = 1.2;
  Offset _basePanOffset = Offset.zero;
  Offset _dragStartPoint = Offset.zero;

  @override
  void initState() {
    super.initState();
    _zoomScale = _calculateInitialZoom();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant FallbackMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.busNumber != widget.busNumber || oldWidget.isOnline != widget.isOnline) {
      setState(() {
        _zoomScale = _calculateInitialZoom();
        _panOffset = Offset.zero;
      });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  double _calculateInitialZoom() {
    if (widget.stops.isEmpty) return 1.2;
    
    if (widget.isOnline) {
      int nextStopIdx = widget.stops.indexWhere((s) => s.name == widget.nextStop);
      if (nextStopIdx == -1) {
        nextStopIdx = widget.stops.indexWhere((s) => s.name == widget.currentStop);
      }
      if (nextStopIdx == -1) nextStopIdx = 0;
      
      final targetStop = widget.stops[nextStopIdx];
      final double latDiff = (widget.currentLat - targetStop.latitude).abs();
      final double lngDiff = (widget.currentLng - targetStop.longitude).abs();
      final double maxDiff = math.max(latDiff, lngDiff);
      
      double minLng = widget.stops.map((s) => s.longitude).reduce(math.min);
      double maxLng = widget.stops.map((s) => s.longitude).reduce(math.max);
      double xSpan = maxLng - minLng;
      if (xSpan <= 0) xSpan = 0.01;
      
      if (maxDiff > 0.0001) {
        double calculatedZoom = 0.35 * (xSpan / maxDiff);
        return math.max(1.1, math.min(2.5, calculatedZoom));
      }
      return 1.8;
    }
    
    return 1.1;
  }

  void _recenterMap() {
    setState(() {
      _zoomScale = _calculateInitialZoom();
      _panOffset = Offset.zero;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.stops.isEmpty) {
      return Container(
        color: Colors.grey[50],
        child: const Center(
          child: Text('No route details available to draw fallback map.'),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Container(
          color: const Color(0xFFF1F5F9), // Subtle grey-blue landmass color
          child: GestureDetector(
            onScaleStart: (details) {
              _baseZoomScale = _zoomScale;
              _basePanOffset = _panOffset;
              _dragStartPoint = details.localFocalPoint;
            },
            onScaleUpdate: (details) {
              setState(() {
                _zoomScale = math.max(0.4, math.min(5.0, _baseZoomScale * details.scale));
                final Offset translation = details.localFocalPoint - _dragStartPoint;
                _panOffset = _basePanOffset + translation;
              });
            },
            onDoubleTap: () {
              setState(() {
                _zoomScale = math.min(5.0, _zoomScale * 1.5);
              });
            },
            child: Stack(
              children: [
                // Main roadmap drawing (Painter handles background, roads, route, and markers)
                CustomPaint(
                  size: Size.infinite,
                  painter: FallbackMapPainter(
                    stops: widget.stops,
                    currentLat: widget.currentLat,
                    currentLng: widget.currentLng,
                    busNumber: widget.busNumber,
                    currentStopName: widget.currentStop,
                    nextStopName: widget.nextStop,
                    isOnline: widget.isOnline,
                    pulseValue: _pulseController.value,
                    zoomScale: _zoomScale,
                    panOffset: _panOffset,
                  ),
                ),
                // Map label overlay
                Positioned(
                  top: 10,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1565C0).withOpacity(0.9),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        )
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.navigation_rounded, color: Colors.white, size: 12),
                        const SizedBox(width: 6),
                        Text(
                          'Demo Live Map (${widget.busNumber})',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Zoom Controls overlay
                Positioned(
                  bottom: 12,
                  left: 12,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MapZoomButton(
                        icon: Icons.add_rounded,
                        onTap: () {
                          setState(() {
                            _zoomScale = math.min(5.0, _zoomScale + 0.3);
                          });
                        },
                      ),
                      const SizedBox(height: 8),
                      MapZoomButton(
                        icon: Icons.remove_rounded,
                        onTap: () {
                          setState(() {
                            _zoomScale = math.max(0.4, _zoomScale - 0.3);
                          });
                        },
                      ),
                      const SizedBox(height: 8),
                      MapZoomButton(
                        icon: Icons.my_location_rounded,
                        onTap: _recenterMap,
                      ),
                    ],
                  ),
                ),
                // Legend overlay
                Positioned(
                  bottom: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[200]!),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        )
                      ],
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LegendItem(color: Colors.green, text: 'Passed Stop'),
                        SizedBox(height: 4),
                        LegendItem(color: Colors.orange, text: 'Next Stop'),
                        SizedBox(height: 4),
                        LegendItem(color: Color(0xFF1565C0), text: 'Bus Location'),
                      ],
                    ),
                  ),
                )
              ],
            ),
          ),
        );
      },
    );
  }
}

class MapZoomButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const MapZoomButton({super.key, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.grey[300]!),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 4,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Icon(icon, color: const Color(0xFF1565C0), size: 20),
      ),
    );
  }
}

class LegendItem extends StatelessWidget {
  final Color color;
  final String text;

  const LegendItem({super.key, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black87),
        ),
      ],
    );
  }
}

class FallbackMapPainter extends CustomPainter {
  final List<DemoStop> stops;
  final double currentLat;
  final double currentLng;
  final String busNumber;
  final String currentStopName;
  final String nextStopName;
  final bool isOnline;
  final double pulseValue;
  final double zoomScale;
  final Offset panOffset;

  FallbackMapPainter({
    required this.stops,
    required this.currentLat,
    required this.currentLng,
    required this.busNumber,
    required this.currentStopName,
    required this.nextStopName,
    required this.isOnline,
    required this.pulseValue,
    required this.zoomScale,
    required this.panOffset,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Calculate Bounds
    double minLat = stops.map((s) => s.latitude).reduce(math.min);
    double maxLat = stops.map((s) => s.latitude).reduce(math.max);
    double minLng = stops.map((s) => s.longitude).reduce(math.min);
    double maxLng = stops.map((s) => s.longitude).reduce(math.max);

    // Expand bounds to fit current bus coordinates if needed
    minLat = math.min(minLat, currentLat);
    maxLat = math.max(maxLat, currentLat);
    minLng = math.min(minLng, currentLng);
    maxLng = math.max(maxLng, currentLng);

    // Add some padding to bounds
    final double latSpan = maxLat - minLat;
    final double lngSpan = maxLng - minLng;
    minLat -= (latSpan * 0.15 + 0.001);
    maxLat += (latSpan * 0.15 + 0.001);
    minLng -= (lngSpan * 0.15 + 0.001);
    maxLng += (lngSpan * 0.15 + 0.001);

    // Helper conversion mapping function, applying translation and zoom scale.
    // Panning is centered automatically on the active bus, or the center of the route stops if offline.
    Offset convertCoords(double lat, double lng) {
      final double xSpan = maxLng - minLng;
      final double ySpan = maxLat - minLat;

      double x = 30.0 + ((lng - minLng) / xSpan) * (size.width - 60.0);
      double y = size.height - (30.0 + ((lat - minLat) / ySpan) * (size.height - 60.0));

      if (x.isNaN) x = size.width / 2;
      if (y.isNaN) y = size.height / 2;
      
      final rawOffset = Offset(x, y);

      final Offset mapCenter = isOnline 
          ? Offset(
              30.0 + ((currentLng - minLng) / xSpan) * (size.width - 60.0),
              size.height - (30.0 + ((currentLat - minLat) / ySpan) * (size.height - 60.0))
            )
          : Offset(
              30.0 + (0.5) * (size.width - 60.0),
              size.height - (30.0 + (0.5) * (size.height - 60.0))
            );

      return Offset(
        (rawOffset.dx - mapCenter.dx) * zoomScale + size.width / 2 + panOffset.dx,
        (rawOffset.dy - mapCenter.dy) * zoomScale + size.height / 2 + panOffset.dy,
      );
    }

    // 2. Draw Map Background (River, Lake, Parks, and Named Streets)
    _drawBackgroundLayers(canvas, size, convertCoords);

    // 3. Draw Route Path Polyline
    final routePaint = Paint()
      ..color = const Color(0xFF1565C0).withOpacity(0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.0
      ..strokeCap = StrokeCap.round;

    final routeInnerPaint = Paint()
      ..color = const Color(0xFF2196F3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    final routePath = Path();
    for (int i = 0; i < stops.length; i++) {
      final offset = convertCoords(stops[i].latitude, stops[i].longitude);
      if (i == 0) {
        routePath.moveTo(offset.dx, offset.dy);
      } else {
        routePath.lineTo(offset.dx, offset.dy);
      }
    }
    canvas.drawPath(routePath, routePaint);
    canvas.drawPath(routePath, routeInnerPaint);

    // 4. Draw Completed Path in Green (up to the bus location)
    if (isOnline) {
      final passedPaint = Paint()
        ..color = Colors.green[600]!.withOpacity(0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round;

      final busOffset = convertCoords(currentLat, currentLng);
      int currentStopIdx = stops.indexWhere((s) => s.name == currentStopName);
      if (currentStopIdx == -1) currentStopIdx = 0;

      final passedPath = Path();
      for (int i = 0; i <= currentStopIdx; i++) {
        final offset = convertCoords(stops[i].latitude, stops[i].longitude);
        if (i == 0) {
          passedPath.moveTo(offset.dx, offset.dy);
        } else {
          passedPath.lineTo(offset.dx, offset.dy);
        }
      }
      passedPath.lineTo(busOffset.dx, busOffset.dy);
      canvas.drawPath(passedPath, passedPaint);
    }

    // 5. Draw Stops Pins
    for (int i = 0; i < stops.length; i++) {
      final stop = stops[i];
      final offset = convertCoords(stop.latitude, stop.longitude);

      int currentStopIdx = stops.indexWhere((s) => s.name == currentStopName);
      if (currentStopIdx == -1) currentStopIdx = 0;

      Color stopColor = Colors.grey[400]!;
      double radius = 7.0;

      if (isOnline) {
        if (stop.name == currentStopName) {
          stopColor = Colors.green[600]!;
          radius = 9.0;
        } else if (stop.name == nextStopName) {
          stopColor = Colors.orange[800]!;
          radius = 9.0;
        } else if (i < currentStopIdx) {
          stopColor = Colors.green[600]!;
          radius = 7.0;
        }
      } else {
        stopColor = Colors.grey[400]!;
      }

      // Draw pin drop shape
      final shadowPaint = Paint()..color = Colors.black.withOpacity(0.15);
      canvas.drawCircle(offset + const Offset(0, 2), radius, shadowPaint);

      final borderPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawCircle(offset, radius + 2, borderPaint);

      final stopPaint = Paint()
        ..color = stopColor
        ..style = PaintingStyle.fill;
      canvas.drawCircle(offset, radius, stopPaint);

      // Label texts
      _drawText(canvas, stop.name, offset + Offset(0, radius + 8), 9.0, const Color(0xFF1E293B), hasBg: true);
    }

    // 6. Draw Bus Marker
    final busOffset = convertCoords(currentLat, currentLng);
    if (isOnline) {
      // Pulse animation
      final double maxPulseRadius = 24.0;
      final double pulseRadius = 10.0 + (maxPulseRadius - 10.0) * pulseValue;
      final double opacity = 1.0 - pulseValue;

      final pulsePaint = Paint()
        ..color = const Color(0xFF1565C0).withOpacity(opacity * 0.4)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(busOffset, pulseRadius, pulsePaint);

      // Shadow
      canvas.drawCircle(busOffset + const Offset(0, 3), 13.0, Paint()..color = Colors.black.withOpacity(0.2));

      // Border and fill
      canvas.drawCircle(busOffset, 13.0, Paint()..color = Colors.white);
      canvas.drawCircle(busOffset, 11.0, Paint()..color = const Color(0xFF1565C0));

      // Draw bus icon text inside marker
      _drawText(canvas, '🚌', busOffset, 12.0, Colors.white);
    } else {
      // Offline bus at the first stop
      final startOffset = convertCoords(stops.first.latitude, stops.first.longitude);
      canvas.drawCircle(startOffset, 12.0, Paint()..color = Colors.white);
      canvas.drawCircle(startOffset, 10.0, Paint()..color = Colors.grey[500]!);
      _drawText(canvas, '🚌', startOffset, 11.0, Colors.white);
    }
  }

  void _drawBackgroundLayers(Canvas canvas, Size size, Offset Function(double, double) convertCoords) {
    // 1. Noyyal River
    final riverPaint = Paint()
      ..color = const Color(0xFFBAE6FD) // Light blue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14.0
      ..strokeCap = StrokeCap.round;

    final riverPath = Path();
    final r1 = convertCoords(10.9500, 76.8800);
    final r2 = convertCoords(10.9680, 76.9400);
    final r3 = convertCoords(10.9580, 77.0300);
    final r4 = convertCoords(10.9700, 77.1200);
    riverPath.moveTo(r1.dx, r1.dy);
    riverPath.cubicTo(r2.dx, r2.dy, r3.dx, r3.dy, r4.dx, r4.dy);
    canvas.drawPath(riverPath, riverPaint);

    _drawText(canvas, "Noyyal River", convertCoords(10.9650, 76.9800), 8.0, const Color(0xFF0369A1), italic: true);

    // Kurichi Lake
    final kurichiLakeRect = Rect.fromPoints(
      convertCoords(10.9520, 76.9580),
      convertCoords(10.9380, 76.9690),
    );
    canvas.drawOval(kurichiLakeRect, Paint()..color = const Color(0xFFBAE6FD));
    _drawText(canvas, "Kurichi Lake", kurichiLakeRect.center, 8.0, const Color(0xFF0369A1));

    // 2. Parks
    final parkPaint = Paint()..color = const Color(0xFFDCFCE7); // Light green

    final vocParkRect = Rect.fromPoints(
      convertCoords(11.0180, 76.9680),
      convertCoords(11.0100, 76.9760),
    );
    canvas.drawRRect(RRect.fromRectAndRadius(vocParkRect, const Radius.circular(6)), parkPaint);
    _drawText(canvas, "VOC Park", vocParkRect.center, 8.0, const Color(0xFF166534));

    final eachanariParkRect = Rect.fromPoints(
      convertCoords(10.9320, 76.9780),
      convertCoords(10.9250, 76.9850),
    );
    canvas.drawRRect(RRect.fromRectAndRadius(eachanariParkRect, const Radius.circular(6)), parkPaint);
    _drawText(canvas, "Eachanari Park", eachanariParkRect.center, 7.5, const Color(0xFF166534));

    // 3. Grid Roads / Streets
    final roadBorderPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0;

    final roadPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;

    void drawRoad(double lat1, double lng1, double lat2, double lng2, String label) {
      final p1 = convertCoords(lat1, lng1);
      final p2 = convertCoords(lat2, lng2);
      canvas.drawLine(p1, p2, roadBorderPaint);
      canvas.drawLine(p1, p2, roadPaint);
      
      final center = Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2);
      _drawText(canvas, label, center + const Offset(0, -6), 7.0, const Color(0xFF64748B));
    }

    // NH 209
    drawRoad(10.6400, 77.0120, 11.1200, 77.0120, "Pollachi Main Rd (NH 209)");
    // NH 47
    drawRoad(11.0120, 76.9400, 11.0800, 77.1200, "Avinashi Rd (NH 47)");
    // Trichy Road
    drawRoad(10.9850, 76.9550, 11.0020, 77.1100, "Trichy Rd");
    // L&T Bypass
    drawRoad(10.9150, 76.9750, 11.1000, 77.0950, "L&T Bypass Rd");
    // RS Puram main street
    drawRoad(11.0120, 76.9350, 11.0120, 76.9600, "DB Road");
  }

  void _drawText(Canvas canvas, String text, Offset position, double size, Color color, {bool italic = false, bool hasBg = false}) {
    final textSpan = TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.bold,
        fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      ),
    );
    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    )..layout();

    final drawOffset = Offset(position.dx - textPainter.width / 2, position.dy - textPainter.height / 2);
    
    if (hasBg) {
      final rect = Rect.fromLTWH(
        drawOffset.dx - 4,
        drawOffset.dy - 2,
        textPainter.width + 8,
        textPainter.height + 4,
      );
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(4)), Paint()..color = Colors.white.withOpacity(0.8));
    }
    
    textPainter.paint(canvas, drawOffset);
  }

  @override
  bool shouldRepaint(FallbackMapPainter oldDelegate) {
    return oldDelegate.currentLat != currentLat ||
        oldDelegate.currentLng != currentLng ||
        oldDelegate.pulseValue != pulseValue ||
        oldDelegate.isOnline != isOnline ||
        oldDelegate.currentStopName != currentStopName ||
        oldDelegate.nextStopName != nextStopName ||
        oldDelegate.zoomScale != zoomScale;
  }
}
