import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'driver_update_location_screen.dart';
import '../services/demo_tracking_service.dart';
import 'driver_delay_update_screen.dart';
import 'driver_fuel_entry_screen.dart';
import 'driver_mileage_history_screen.dart';
import 'driver_profile_screen.dart';
import '../widgets/dashboard_card.dart';
import '../services/auth_service.dart';
import '../services/driver_location_service.dart';
import '../models/driver_location_model.dart';
import '../services/bus_tracking_service.dart';
import '../models/bus_location_model.dart';
import 'login_screen.dart';

class DriverDashboard extends StatefulWidget {
  const DriverDashboard({super.key});

  @override
  State<DriverDashboard> createState() => _DriverDashboardState();
}

class _DriverDashboardState extends State<DriverDashboard> {
  bool _tripActive = false; // Tracks whether a trip is in progress
  bool _isDemoMode = false; // Tracks whether the trip is running in local demo/fallback mode

  String _driverName = 'Rajesh Kumar';
  String _driverDisplayId = 'DRV-2024-007';
  String _assignedBus = 'Bus 01';
  String _shift = 'Morning Shift';
  String _routeName = 'Main Gate → College Block A';

  final DriverLocationService _driverLocationService = DriverLocationService();
  StreamSubscription<Position>? _positionSubscription;
  Timer? _locationTimer;
  Position? _latestPosition;

  StreamSubscription? _driverSub;

  @override
  void initState() {
    super.initState();
    _loadDriverInfo();
  }

  @override
  void dispose() {
    _driverSub?.cancel();
    _positionSubscription?.cancel();
    _locationTimer?.cancel();
    super.dispose();
  }

  void _loadDriverInfo() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _driverSub = FirebaseFirestore.instance
          .collection('drivers')
          .doc(user.uid)
          .snapshots()
          .listen((docSnapshot) {
        if (docSnapshot.exists && mounted) {
          final data = docSnapshot.data() ?? {};
          setState(() {
            _driverName = data['name'] as String? ?? data['driverName'] as String? ?? 'Rajesh Kumar';
            _driverDisplayId = data['id'] as String? ?? data['driverId'] as String? ?? user.uid;
            _assignedBus = data['assignedBus'] as String? ?? data['busNumber'] as String? ?? 'Bus 01';
            _routeName = data['route'] as String? ?? data['routeName'] as String? ?? 'Main Gate → College Block A';
          });
        }
      }, onError: (e) {
        debugPrint("Error listening to driver updates: $e");
      });
    }
  }

  Future<void> _updateAssignedBusLocation({
    double? latitude,
    double? longitude,
    double? speed,
    required String status,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      QuerySnapshot busQuery = await FirebaseFirestore.instance
          .collection('buses')
          .where('driverId', isEqualTo: user.uid)
          .limit(1)
          .get();

      if (busQuery.docs.isEmpty) {
        busQuery = await FirebaseFirestore.instance
            .collection('buses')
            .where('busNumber', isEqualTo: _assignedBus)
            .limit(1)
            .get();
      }

      if (busQuery.docs.isEmpty) {
        busQuery = await FirebaseFirestore.instance
            .collection('buses')
            .where('number', isEqualTo: _assignedBus)
            .limit(1)
            .get();
      }

      if (busQuery.docs.isNotEmpty) {
        final busDoc = busQuery.docs.first;
        final busData = busDoc.data() as Map<String, dynamic>;

        final Map<String, dynamic> updates = {
          'status': status,
          'lastUpdated': FieldValue.serverTimestamp(),
          'timestamp': FieldValue.serverTimestamp(),
          'driverId': user.uid,
          'routeId': busData['routeId'] ?? busData['route'] ?? _routeName,
        };

        if (latitude != null) {
          updates['currentLatitude'] = latitude;
          updates['latitude'] = latitude;
        }
        if (longitude != null) {
          updates['currentLongitude'] = longitude;
          updates['longitude'] = longitude;
        }
        if (speed != null) {
          updates['speed'] = speed;
        }

        await FirebaseFirestore.instance
            .collection('buses')
            .doc(busDoc.id)
            .update(updates);
      } else {
        debugPrint("No assigned bus document found to update.");
      }
    } catch (e) {
      debugPrint("Error updating assigned bus location: $e");
    }
  }

  void _startDemoFallback(String userUid, ScaffoldMessengerState scaffoldMessenger) {
    // Start local demo tracking for this bus
    DemoTrackingService.instance.startDemoTrip(_assignedBus, _routeName, _driverName);
    
    setState(() {
      _tripActive = true;
      _isDemoMode = true;
    });

    scaffoldMessenger.showSnackBar(
      const SnackBar(
        content: Text('Trip Started Successfully (Demo Tracking Mode)'),
        backgroundColor: Colors.orange,
      ),
    );
  }

  Future<void> _startTrip() async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      // 1. Check/request location permissions but handle unavailability gracefully for demo
      bool gpsAvailable = false;
      try {
        bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (serviceEnabled) {
          LocationPermission permission = await Geolocator.checkPermission();
          if (permission == LocationPermission.denied) {
            permission = await Geolocator.requestPermission();
          }
          if (permission != LocationPermission.denied && permission != LocationPermission.deniedForever) {
            gpsAvailable = true;
          }
        }
      } catch (e) {
        debugPrint("Geolocator service check failed, using fallback: $e");
      }

      // 2. Try getting initial location
      if (gpsAvailable) {
        try {
          _latestPosition = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
          ).timeout(const Duration(seconds: 3));
        } catch (e) {
          debugPrint("Error getting initial position: $e");
          try {
            _latestPosition = await Geolocator.getLastKnownPosition();
          } catch (_) {}
        }
      }

      // Fallback coordinate default if getCurrentPosition failed or returned null (e.g. on emulator/browser)
      _latestPosition ??= Position(
        latitude: 11.1075, // Sri Shakthi Institute area
        longitude: 77.1005,
        timestamp: DateTime.now(),
        accuracy: 0.0,
        altitude: 0.0,
        heading: 0.0,
        speed: 0.0,
        speedAccuracy: 0.0,
        altitudeAccuracy: 0.0,
        headingAccuracy: 0.0,
      );

      // Perform initial push to Firestore immediately
      try {
        await _updateAssignedBusLocation(
          latitude: _latestPosition!.latitude,
          longitude: _latestPosition!.longitude,
          speed: _latestPosition!.speed,
          status: 'On Route',
        );

        final initialModel = DriverLocationModel(
          driverId: user.uid,
          busId: _assignedBus,
          latitude: _latestPosition!.latitude,
          longitude: _latestPosition!.longitude,
          speed: _latestPosition!.speed,
          heading: _latestPosition!.heading,
          accuracy: _latestPosition!.accuracy,
          isOnline: true,
        );
        await _driverLocationService.updateDriverLocation(initialModel);

        final initialBusLocation = BusLocationModel(
          busId: _assignedBus.toLowerCase().replaceAll(' ', '_'),
          driverId: user.uid,
          latitude: _latestPosition!.latitude,
          longitude: _latestPosition!.longitude,
          speed: _latestPosition!.speed,
          heading: _latestPosition!.heading,
          accuracy: _latestPosition!.accuracy,
          routeId: _routeName,
          status: 'On Route',
          isTracking: true,
          timestamp: DateTime.now(),
        );
        await BusTrackingService().updateBusLocation(initialBusLocation);

        _positionSubscription = Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 2,
          ),
        ).listen(
          (Position position) {
            _latestPosition = position;
          },
          onError: (e) {
            debugPrint("Geolocator stream error: $e");
          },
        );

        // Start a periodic timer to update Firestore every 3 seconds
        _locationTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
          double currentLat = 11.1075;
          double currentLng = 77.1005;
          double currentSpeed = 0.0;

          if (_latestPosition != null) {
            currentLat = _latestPosition!.latitude;
            currentLng = _latestPosition!.longitude;
            currentSpeed = _latestPosition!.speed;
          }

          await _updateAssignedBusLocation(
            latitude: currentLat,
            longitude: currentLng,
            speed: currentSpeed,
            status: 'On Route',
          );

          final model = DriverLocationModel(
            driverId: user.uid,
            busId: _assignedBus,
            latitude: currentLat,
            longitude: currentLng,
            speed: currentSpeed,
            heading: _latestPosition?.heading ?? 0.0,
            accuracy: _latestPosition?.accuracy ?? 0.0,
            isOnline: true,
          );
          try {
            await _driverLocationService.updateDriverLocation(model);
          } catch (e) {
            debugPrint("Failed periodic update: $e");
          }

          final busLocation = BusLocationModel(
            busId: _assignedBus.toLowerCase().replaceAll(' ', '_'),
            driverId: user.uid,
            latitude: currentLat,
            longitude: currentLng,
            speed: currentSpeed,
            heading: _latestPosition?.heading ?? 0.0,
            accuracy: _latestPosition?.accuracy ?? 0.0,
            routeId: _routeName,
            status: 'On Route',
            isTracking: true,
            timestamp: DateTime.now(),
          );
          try {
            await BusTrackingService().updateBusLocation(busLocation);
          } catch (e) {
            debugPrint("Failed bus location update: $e");
          }
        });

        setState(() {
          _tripActive = true;
          _isDemoMode = false;
        });
        
        scaffoldMessenger.showSnackBar(
          const SnackBar(
            content: Text('Trip Started Successfully'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (firestoreErr) {
        debugPrint("Firestore update failed, falling back to local demo: $firestoreErr");
        _startDemoFallback(user.uid, scaffoldMessenger);
      }
    } catch (e) {
      debugPrint("Geolocator or setup failed, falling back to local demo: $e");
      _startDemoFallback(user.uid, scaffoldMessenger);
    }
  }

  Future<void> _stopTrip() async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      if (!_isDemoMode) {
        // 1. Cancel location stream and periodic timer
        await _positionSubscription?.cancel();
        _positionSubscription = null;
        _locationTimer?.cancel();
        _locationTimer = null;

        // 2. Set bus status to 'Idle' in buses collection
        await _updateAssignedBusLocation(status: 'Idle');

        // 3. Push final offline state with updated final timestamp
        await _driverLocationService.setDriverOffline(user.uid);

        // 4. Update bus_locations to set isTracking = false
        final busLocation = BusLocationModel(
          busId: _assignedBus.toLowerCase().replaceAll(' ', '_'),
          driverId: user.uid,
          latitude: _latestPosition?.latitude ?? 11.1075,
          longitude: _latestPosition?.longitude ?? 77.1005,
          speed: 0.0,
          heading: 0.0,
          accuracy: 0.0,
          routeId: _routeName,
          status: 'Offline',
          isTracking: false,
          timestamp: DateTime.now(),
        );
        try {
          await BusTrackingService().updateBusLocation(busLocation);
        } catch (e) {
          debugPrint("Failed to write offline state to bus_locations: $e");
        }
      } else {
        // Stop local demo
        DemoTrackingService.instance.stopDemoTrip(_assignedBus);
      }

      setState(() {
        _tripActive = false;
        _isDemoMode = false;
      });
      
      scaffoldMessenger.showSnackBar(
        const SnackBar(
          content: Text('Tracking Stopped'),
          backgroundColor: Colors.orange,
        ),
      );
    } catch (e) {
      // Graceful fallback stop
      DemoTrackingService.instance.stopDemoTrip(_assignedBus);
      setState(() {
        _tripActive = false;
        _isDemoMode = false;
      });
      scaffoldMessenger.showSnackBar(
        const SnackBar(
          content: Text('Tracking Stopped (Demo Mode)'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return FutureBuilder<String?>(
      future: AuthService().getUserRole(user.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final role = snapshot.data;
        if (role != 'Driver') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );
          });
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        // Independent Driver Module feature grid items
        final List<Map<String, dynamic>> features = [
      {
        'title': 'Update Bus Location',
        'icon': Icons.my_location_rounded,
        'color': const Color(0xFF1565C0),
        'screen': const DriverUpdateLocationScreen(),
      },

      {
        'title': 'Update Delay Status',
        'icon': Icons.report_problem_rounded,
        'color': const Color(0xFF1565C0),
        'screen': const DriverDelayUpdateScreen(),
      },
      {
        'title': 'Fuel Entry',
        'icon': Icons.local_gas_station_rounded,
        'color': const Color(0xFF1565C0),
        'screen': const DriverFuelEntryScreen(),
      },
      {
        'title': 'Mileage History',
        'icon': Icons.history_rounded,
        'color': const Color(0xFF1565C0),
        'screen': const DriverMileageHistoryScreen(),
      },
      {
        'title': 'Driver Profile',
        'icon': Icons.person_rounded,
        'color': const Color(0xFF1565C0),
        'screen': const DriverProfileScreen(),
      },
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Driver Dashboard'),
        centerTitle: true,
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Logout',
            onPressed: () => _confirmLogout(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Driver Banner display info (Step 1) ──────────────────
              _buildDriverBanner(context),
              const SizedBox(height: 16),

              // ── Trip Control Buttons ────────────────────────────────
              _buildTripControls(context),
              const SizedBox(height: 20),

              Text(
                'Driver Tools',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              // ── Feature Grid ────────────────────────────────────────
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.1,
                  ),
                  itemCount: features.length,
                  itemBuilder: (context, index) {
                    final item = features[index];
                    return FeatureCard(
                      title: item['title'] as String,
                      icon: item['icon'] as IconData,
                      color: item['color'] as Color,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => item['screen'] as Widget,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
      },
    );
  }

  Widget _buildTripControls(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: _tripActive ? null : _startTrip,
            icon: const Icon(Icons.play_circle_rounded),
            label: const Text('Start Trip'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1565C0),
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
          child: OutlinedButton.icon(
            onPressed: _tripActive ? _stopTrip : null,
            icon: const Icon(Icons.stop_circle_rounded, color: Colors.red),
            label: const Text('Stop Trip', style: TextStyle(color: Colors.red)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.red),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDriverBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1565C0), Color(0xFF0D47A1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.drive_eta_rounded,
                size: 36,
                color: Colors.white,
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome, $_driverName',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Driver ID: $_driverDisplayId',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.85),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: 24, color: Colors.white24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildDriverInfoCol('Assigned Bus', _assignedBus),
              _buildDriverInfoCol('Shift', _shift),
              _buildDriverInfoCol('Status', _tripActive ? (_isDemoMode ? 'On Route (Demo)' : 'On Route') : 'Idle'),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Route: $_routeName',
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDriverInfoCol(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 10),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Logout', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogContext); // Close dialog
              await AuthService().logout();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}
