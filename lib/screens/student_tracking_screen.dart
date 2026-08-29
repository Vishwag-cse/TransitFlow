import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../services/demo_tracking_service.dart';
import '../widgets/fallback_map_view.dart';

class StudentTrackingScreen extends StatefulWidget {
  const StudentTrackingScreen({super.key});

  @override
  State<StudentTrackingScreen> createState() => _StudentTrackingScreenState();
}

class _StudentTrackingScreenState extends State<StudentTrackingScreen> {
  String? _selectedBusId;
  Position? _studentPosition;
  StreamSubscription<Position>? _studentPositionSub;
  bool _gpsEnabled = true;
  bool _permissionDenied = false;

  GoogleMapController? _mapController;
  LatLng? _lastAnimatedPosition;
  bool _showFallbackMap = true;

  bool _isGoogleMapsSupported() {
    if (kIsWeb) return true;
    try {
      return Platform.isAndroid || Platform.isIOS;
    } catch (e) {
      return false;
    }
  }

  @override
  void initState() {
    super.initState();
    // Default to fallback vector map for demonstration reliability
    _showFallbackMap = true;
    _initStudentLocation();
  }

  @override
  void dispose() {
    _studentPositionSub?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  /// Initializes student location tracking to calculate distance & ETA.
  Future<void> _initStudentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => _gpsEnabled = false);
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() => _permissionDenied = true);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() => _permissionDenied = true);
        return;
      }

      // Fetch initial position
      final initialPosition = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium),
      );
      if (mounted) {
        setState(() {
          _studentPosition = initialPosition;
          _gpsEnabled = true;
          _permissionDenied = false;
        });
      }

      // Listen to updates
      _studentPositionSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          distanceFilter: 10,
        ),
      ).listen(
        (position) {
          if (mounted) {
            setState(() => _studentPosition = position);
          }
        },
        onError: (_) {
          if (mounted) {
            setState(() => _gpsEnabled = false);
          }
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() => _gpsEnabled = false);
      }
    }
  }

  /// Calculates the distance between the student and the bus in kilometers.
  double? _calculateDistance(double busLat, double busLng) {
    if (_studentPosition == null) return null;
    final meters = Geolocator.distanceBetween(
      _studentPosition!.latitude,
      _studentPosition!.longitude,
      busLat,
      busLng,
    );
    return meters / 1000.0;
  }

  /// Formats the last updated timestamp relative to current time.
  String _formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return 'N/A';
    final date = timestamp.toDate();
    final difference = DateTime.now().difference(date);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else {
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    }
  }

  void _animateCameraToBus(LatLng busLatLng) {
    if (_mapController != null && (_lastAnimatedPosition == null || _lastAnimatedPosition != busLatLng)) {
      _lastAnimatedPosition = busLatLng;
      _mapController!.animateCamera(
        CameraUpdate.newLatLng(busLatLng),
      );
    }
  }

  Widget _buildGoogleMap(Map<String, dynamic> bus) {
    final double? lat = bus['currentLatitude'];
    final double? lng = bus['currentLongitude'];

    if (lat == null || lng == null || (lat == 0.0 && lng == 0.0)) {
      return Container(
        color: Colors.grey[100],
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.location_off_rounded, color: Colors.grey[400], size: 48),
              const SizedBox(height: 12),
              const Text(
                'No location available',
                style: TextStyle(
                  color: Colors.black54,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final latLng = LatLng(lat, lng);
    
    // Smooth camera centering post frame build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _animateCameraToBus(latLng);
    });

    final stops = DemoTrackingService.instance.getStopsListForRoute(bus['busNumber'] ?? bus['routeName'] ?? '');

    final Set<Marker> mapMarkers = {
      Marker(
        markerId: MarkerId(bus['busId']),
        position: latLng,
        infoWindow: InfoWindow(
          title: 'Bus ${bus['busNumber']}',
          snippet: 'Speed: ${(bus['speed'] * 3.6).toStringAsFixed(1)} km/h',
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
      ),
    };

    for (var stop in stops) {
      double hue = BitmapDescriptor.hueOrange;
      if (stop.name == bus['currentStop']) {
        hue = BitmapDescriptor.hueGreen;
      }
      mapMarkers.add(
        Marker(
          markerId: MarkerId('stop_${stop.name}'),
          position: LatLng(stop.latitude, stop.longitude),
          infoWindow: InfoWindow(title: stop.name),
          icon: BitmapDescriptor.defaultMarkerWithHue(hue),
        ),
      );
    }

    return GoogleMap(
      initialCameraPosition: CameraPosition(
        target: latLng,
        zoom: 13.0,
      ),
      markers: mapMarkers,
      polylines: {
        Polyline(
          polylineId: const PolylineId('route_line'),
          points: stops.map((s) => LatLng(s.latitude, s.longitude)).toList(),
          color: Colors.blue[700]!,
          width: 5,
        ),
      },
      onMapCreated: (GoogleMapController controller) {
        _mapController = controller;
        _mapController!.animateCamera(CameraUpdate.newLatLng(latLng));
      },
      myLocationEnabled: _gpsEnabled && !_permissionDenied,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: true,
      mapToolbarEnabled: false,
    );
  }

  void _showMapsDiagnosticsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.map_rounded, color: Colors.blue),
            SizedBox(width: 8),
            Text('Google Maps Diagnostics'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'If your Google Map shows a blank screen with the Google logo, it means the Google Maps Android SDK has failed authorization.',
                style: TextStyle(fontSize: 13, color: Colors.black87),
              ),
              const SizedBox(height: 12),
              const Text(
                'LOGCAT ERROR PROOF:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.red),
              ),
              const Card(
                color: Color(0xFFFEEBEE),
                child: Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Text(
                    'E/Google Android Maps SDK: Authorization failure. Ensure that the "Maps SDK for Android" is enabled.',
                    style: TextStyle(fontFamily: 'monospace', fontSize: 10, color: Colors.red),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'REQUIRED CONFIGURATION TO SET:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.blue),
              ),
              const SizedBox(height: 6),
              _buildDiagField('API Key', 'AIzaSyB8g0XW56WqOgJ0SX4LMBNUlZg6ajnhUKs'),
              _buildDiagField('Package Name', 'com.example.innovative4'),
              _buildDiagField('SHA-1 Fingerprint', 'BC:2C:8C:41:5F:AD:3F:F9:23:C8:32:BB:2B:8D:82:A1:E9:1A:EC:E2'),
              const SizedBox(height: 12),
              const Text(
                'STEPS TO RESOLVE IN GOOGLE CLOUD:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.black87),
              ),
              const SizedBox(height: 4),
              const Text(
                '1. Go to console.cloud.google.com -> API Library.\n'
                '2. Search and click "Maps SDK for Android", then click Enable.\n'
                '3. Go to Credentials, click the API key AIzaSyB... to edit it.\n'
                '4. Under Application restrictions, select Android apps.\n'
                '5. Click "Add an item" and enter the Package Name and SHA-1 Fingerprint shown above.\n'
                '6. Save changes and wait a few minutes for changes to propagate.',
                style: TextStyle(fontSize: 11, height: 1.4),
              ),
            ],
          ),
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

  Widget _buildDiagField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: Colors.black54)),
          SelectableText(
            value,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 10, color: Colors.black87, backgroundColor: Color(0xFFF1F5F9)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Live Bus Tracking'),
        centerTitle: true,
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: DemoTrackingService.instance.streamBusesWithDetails(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildErrorState('Failed to load buses from database.');
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final List<Map<String, dynamic>> activeBuses = snapshot.data ?? [];
          if (activeBuses.isEmpty) {
            return _buildEmptyState('No active buses configured in the system.');
          }

          // Auto-select first bus if none selected
          if (_selectedBusId == null && activeBuses.isNotEmpty) {
            _selectedBusId = activeBuses.first['busId'];
          }

          // Find selected bus
          final selectedBus = activeBuses.firstWhere(
            (b) => b['busId'] == _selectedBusId,
            orElse: () => activeBuses.isNotEmpty ? activeBuses.first : {},
          );

          return Column(
            children: [
              // GPS status info banner if permissions are missing/GPS disabled
              if (!_gpsEnabled)
                _buildStatusBanner(
                  'GPS is disabled. Turn on location services for distance calculations.',
                  Colors.orange[800]!,
                )
              else if (_permissionDenied)
                _buildStatusBanner(
                  'Location permissions are denied. Allow permission to show distance to bus.',
                  Colors.red[800]!,
                ),

              if (selectedBus.isNotEmpty && selectedBus['isDemo'] == true)
                _buildStatusBanner(
                  'Demo Tracking Mode Active. GPS location is simulated.',
                  Colors.blue[800]!,
                ),

              // Bus selection horizontal list
              Container(
                height: 85,
                margin: const EdgeInsets.symmetric(vertical: 12),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: activeBuses.length,
                  itemBuilder: (context, index) {
                    final bus = activeBuses[index];
                    final isSelected = bus['busId'] == _selectedBusId;
                    final online = bus['isOnline'] == true;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedBusId = bus['busId'];
                          _lastAnimatedPosition = null; // force map camera recentering
                        });
                      },
                      child: Container(
                        width: 140,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.blue[50] : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected ? Colors.blue[600]! : Colors.grey[200]!,
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.02),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            )
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    bus['busNumber'],
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: isSelected ? Colors.blue[800] : Colors.black87,
                                    ),
                                  ),
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: online ? Colors.green : Colors.grey,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                online ? 'On Route' : 'Offline',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: online ? Colors.green[700] : Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Main telemetry tracking view
              Expanded(
                child: selectedBus.isEmpty
                    ? _buildEmptyState('No selected bus telemetry available.')
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            // Google Map widget
                            Container(
                              height: 280,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.grey[200]!),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: Stack(
                                  children: [
                                    if (_showFallbackMap)
                                      FallbackMapView(
                                        stops: DemoTrackingService.instance.getStopsListForRoute(selectedBus['busNumber'] ?? selectedBus['routeName'] ?? ''),
                                        currentLat: selectedBus['currentLatitude'] ?? 11.1075,
                                        currentLng: selectedBus['currentLongitude'] ?? 77.1005,
                                        busNumber: selectedBus['busNumber'] ?? 'Bus',
                                        currentStop: selectedBus['currentStop'] ?? 'N/A',
                                        nextStop: selectedBus['nextStop'] ?? 'N/A',
                                        isOnline: selectedBus['isOnline'] == true && selectedBus['currentLatitude'] != null,
                                      )
                                    else ...[
                                      _buildGoogleMap(selectedBus),
                                      Positioned(
                                        bottom: 10,
                                        left: 10,
                                        right: 10,
                                        child: Card(
                                          color: Colors.white.withOpacity(0.9),
                                          margin: EdgeInsets.zero,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                                            child: Row(
                                              children: [
                                                const Icon(Icons.info_outline, color: Colors.orange, size: 16),
                                                const SizedBox(width: 6),
                                                const Expanded(
                                                  child: Text(
                                                    'Map blank? Verify API restrictions.',
                                                    style: TextStyle(fontSize: 10, color: Colors.black87),
                                                  ),
                                                ),
                                                TextButton(
                                                  style: TextButton.styleFrom(
                                                    padding: EdgeInsets.zero,
                                                    minimumSize: Size.zero,
                                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                  ),
                                                  onPressed: () => _showMapsDiagnosticsDialog(context),
                                                  child: const Text(
                                                    'Diagnose',
                                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                    
                                    // Toggle Map Button if on a platform that supports Google Maps
                                    if (_isGoogleMapsSupported())
                                      Positioned(
                                        top: 10,
                                        right: 12,
                                        child: ElevatedButton.icon(
                                          onPressed: () {
                                            setState(() {
                                              _showFallbackMap = !_showFallbackMap;
                                              _lastAnimatedPosition = null;
                                            });
                                          },
                                          icon: Icon(
                                            _showFallbackMap ? Icons.map_rounded : Icons.palette_rounded,
                                            size: 14,
                                          ),
                                          label: Text(
                                            _showFallbackMap ? 'Show Google Map' : 'Show Fallback View',
                                            style: const TextStyle(fontSize: 9),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            backgroundColor: Colors.white.withOpacity(0.9),
                                            foregroundColor: Colors.blue[900],
                                            elevation: 2,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Scrollable details card info
                            Expanded(
                              child: SingleChildScrollView(
                                physics: const BouncingScrollPhysics(),
                                child: Column(
                                  children: [
                                    _buildLiveTelemetryCard(selectedBus),
                                    const SizedBox(height: 16),
                                    StreamBuilder<QuerySnapshot>(
                                      stream: FirebaseFirestore.instance
                                          .collection('delay_notifications')
                                          .where('busId', isEqualTo: selectedBus['busNumber'])
                                          .where('status', isEqualTo: 'Active')
                                          .snapshots(),
                                      builder: (context, delaySnapshot) {
                                        if (!delaySnapshot.hasData || delaySnapshot.data!.docs.isEmpty) {
                                          return const SizedBox.shrink();
                                        }
                                        final delayDoc = delaySnapshot.data!.docs.first;
                                        final delayData = delayDoc.data() as Map<String, dynamic>;
                                        final int mins = delayData['delayMinutes'] ?? 0;
                                        final String reason = delayData['reason'] ?? 'Unspecified';
                                        final etaTime = (delayData['expectedArrivalTime'] as Timestamp?)?.toDate();
                                        final formattedEta = etaTime != null
                                            ? '${etaTime.hour.toString().padLeft(2, '0')}:${etaTime.minute.toString().padLeft(2, '0')}'
                                            : 'N/A';

                                        Color delayColor;
                                        if (mins <= 15) {
                                          delayColor = Colors.yellow[800]!;
                                        } else if (mins <= 30) {
                                          delayColor = Colors.orange[800]!;
                                        } else {
                                          delayColor = Colors.red[800]!;
                                        }

                                        return Card(
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(20),
                                            side: BorderSide(color: delayColor.withOpacity(0.4)),
                                          ),
                                          color: delayColor.withOpacity(0.08),
                                          child: Padding(
                                            padding: const EdgeInsets.all(16),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Icon(Icons.warning_rounded, color: delayColor, size: 24),
                                                    const SizedBox(width: 8),
                                                    Text(
                                                      'Bus Delayed by $mins Mins',
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 15,
                                                        color: delayColor,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 8),
                                                Text(
                                                  'Reason: $reason',
                                                  style: const TextStyle(fontSize: 13, color: Colors.black87),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  'Expected Arrival Time: $formattedEta',
                                                  style: const TextStyle(fontSize: 13, color: Colors.black87, fontWeight: FontWeight.bold),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  'Last Updated: ${_formatTimestamp(delayData['createdAt'] as Timestamp?)}',
                                                  style: const TextStyle(fontSize: 11, color: Colors.black54),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 16),
                                    _buildRouteDetailsCard(selectedBus),
                                    const SizedBox(height: 24),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatusBanner(String message, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: color.withOpacity(0.12),
      child: Row(
        children: [
          Icon(Icons.info_rounded, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded, color: Colors.red, size: 48),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: Colors.black54, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.directions_bus_rounded, color: Colors.grey[400], size: 48),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: Colors.black54, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveTelemetryCard(Map<String, dynamic> bus) {
    final online = bus['isOnline'] == true;
    final double? lat = bus['currentLatitude'];
    final double? lng = bus['currentLongitude'];
    final double speed = bus['speed'];
    final Timestamp? lastUpdated = bus['lastUpdated'];

    double? distanceKm;
    String etaText = 'N/A';

    if (online && lat != null && lng != null) {
      distanceKm = _calculateDistance(lat, lng);

      if (distanceKm != null) {
        double speedKmh = speed * 3.6;
        if (speedKmh < 5.0) speedKmh = 30.0;
        final double etaMinutes = (distanceKm / speedKmh) * 60.0;
        etaText = '${etaMinutes.round()} mins';
      }
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bus ${bus['busNumber']}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      bus['routeName'],
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: online ? Colors.green[50] : Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    online ? 'ACTIVE' : 'OFFLINE',
                    style: TextStyle(
                      color: online ? Colors.green[800] : Colors.grey[600],
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 32),
            if (online && (lat == null || lng == null))
                              Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 24),
                                  child: Column(
                                    children: [
                                      const CircularProgressIndicator(),
                                      const SizedBox(height: 16),
                                      const Text(
                                        'Waiting for bus location...',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
            else if (!online)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Column(
                    children: [
                      Icon(Icons.gps_off_rounded, color: Colors.grey[400], size: 40),
                      const SizedBox(height: 8),
                      const Text(
                        'OFFLINE / No location available',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              _buildTelemetryRow(
                Icons.pin_drop_rounded,
                'Current Location',
                lat != null && lng != null ? '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}' : 'N/A',
              ),
              const SizedBox(height: 12),
              _buildTelemetryRow(
                Icons.flag_circle_rounded,
                'Current Stop',
                bus['currentStop'] ?? 'N/A',
              ),
              const SizedBox(height: 12),
              _buildTelemetryRow(
                Icons.next_plan_rounded,
                'Next Stop',
                bus['nextStop'] ?? 'N/A',
              ),
              const SizedBox(height: 12),
              _buildTelemetryRow(
                Icons.speed_rounded,
                'Current Speed',
                '${(speed * 3.6).toStringAsFixed(1)} km/h',
              ),
              const SizedBox(height: 12),
              _buildTelemetryRow(
                Icons.directions_rounded,
                'Distance Away',
                distanceKm != null ? '${distanceKm.toStringAsFixed(2)} km' : 'Calculating GPS...',
              ),
              const SizedBox(height: 12),
              _buildTelemetryRow(
                Icons.hourglass_bottom_rounded,
                'ETA',
                distanceKm != null ? etaText : 'Calculating GPS...',
              ),
              const SizedBox(height: 12),
              _buildTelemetryRow(
                Icons.update_rounded,
                'Last Updated',
                _formatTimestamp(lastUpdated),
              ),
            ]
          ],
        ),
      ),
    );
  }

  Widget _buildTelemetryRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.blue[700], size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(color: Colors.black54, fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      value,
                      textAlign: TextAlign.end,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteDetailsCard(Map<String, dynamic> bus) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Trip Information',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const Divider(height: 24),
            _buildTripDetailRow('Driver Name', bus['driverName']),
            const SizedBox(height: 10),
            _buildTripDetailRow('Current Stop', bus['currentStop'] ?? 'N/A'),
            const SizedBox(height: 10),
            _buildTripDetailRow('Next Stop', bus['nextStop'] ?? 'N/A'),
          ],
        ),
      ),
    );
  }

  Widget _buildTripDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.black54, fontSize: 14, fontWeight: FontWeight.w500),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
          ),
        ),
      ],
    );
  }

  String _parseNextStop(String routeName) {
    if (!routeName.contains('→')) return routeName;
    final parts = routeName.split('→');
    if (parts.length > 1) {
      return parts[1].trim();
    }
    return routeName;
  }
}
