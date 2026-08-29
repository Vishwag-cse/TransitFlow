import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

class DemoStop {
  final String name;
  final double latitude;
  final double longitude;

  const DemoStop({
    required this.name,
    required this.latitude,
    required this.longitude,
  });
}

class DemoRoute {
  final String routeName;
  final List<DemoStop> stops;

  const DemoRoute({
    required this.routeName,
    required this.stops,
  });
}

class LocalBusState {
  final String busNumber;
  final String routeName;
  final String driverName;
  bool isTripActive;
  double currentStopIndex;
  double speed;
  DateTime lastUpdated;

  LocalBusState({
    required this.busNumber,
    required this.routeName,
    required this.driverName,
    this.isTripActive = false,
    this.currentStopIndex = 0.0,
    this.speed = 0.0,
    required this.lastUpdated,
  });
}

class DemoTrackingService {
  // Singleton Pattern
  static final DemoTrackingService instance = DemoTrackingService._internal();
  DemoTrackingService._internal() {
    _initStates();
  }

  static const Map<String, DemoRoute> routes = {
    'Bus 07': DemoRoute(
      routeName: 'Pollachi → Mahalingapuram → Kinathukadavu → Eachanari → Sundarapuram → Ukkadam → Coimbatore → Sri Shakthi Institute of Engineering and Technology',
      stops: [
        DemoStop(name: 'Pollachi', latitude: 10.6620, longitude: 77.0065),
        DemoStop(name: 'Mahalingapuram', latitude: 10.6720, longitude: 77.0125),
        DemoStop(name: 'Kinathukadavu', latitude: 10.8148, longitude: 77.0195),
        DemoStop(name: 'Eachanari', latitude: 10.9392, longitude: 76.9734),
        DemoStop(name: 'Sundarapuram', latitude: 10.9632, longitude: 76.9744),
        DemoStop(name: 'Ukkadam', latitude: 10.9878, longitude: 76.9627),
        DemoStop(name: 'Coimbatore', latitude: 11.0183, longitude: 76.9644),
        DemoStop(name: 'Sri Shakthi Institute of Engineering and Technology', latitude: 11.1075, longitude: 77.1005),
      ],
    ),
    'Bus 24': DemoRoute(
      routeName: 'Gandhipuram → Peelamedu → Hope College → Singanallur → Ondipudur → Eachanari → Sri Shakthi Institute of Engineering and Technology',
      stops: [
        DemoStop(name: 'Gandhipuram', latitude: 11.0168, longitude: 76.9686),
        DemoStop(name: 'Peelamedu', latitude: 11.0292, longitude: 77.0286),
        DemoStop(name: 'Hope College', latitude: 11.0242, longitude: 77.0106),
        DemoStop(name: 'Singanallur', latitude: 10.9996, longitude: 77.0255),
        DemoStop(name: 'Ondipudur', latitude: 11.0002, longitude: 77.0512),
        DemoStop(name: 'Eachanari', latitude: 10.9392, longitude: 76.9734),
        DemoStop(name: 'Sri Shakthi Institute of Engineering and Technology', latitude: 11.1075, longitude: 77.1005),
      ],
    ),
    'Bus 03': DemoRoute(
      routeName: 'Mettupalayam → Karamadai → Periyanaickenpalayam → Narasimhanaickenpalayam → Thudiyalur → Kovilpalayam → Sri Shakthi Institute of Engineering and Technology',
      stops: [
        DemoStop(name: 'Mettupalayam', latitude: 11.3005, longitude: 76.9366),
        DemoStop(name: 'Karamadai', latitude: 11.2428, longitude: 76.9587),
        DemoStop(name: 'Periyanaickenpalayam', latitude: 11.1415, longitude: 76.9388),
        DemoStop(name: 'Narasimhanaickenpalayam', latitude: 11.1085, longitude: 76.9456),
        DemoStop(name: 'Thudiyalur', latitude: 11.0792, longitude: 76.9405),
        DemoStop(name: 'Kovilpalayam', latitude: 11.1278, longitude: 77.0375),
        DemoStop(name: 'Sri Shakthi Institute of Engineering and Technology', latitude: 11.1075, longitude: 77.1005),
      ],
    ),
    'Bus 01': DemoRoute(
      routeName: 'Annur → Kanjampalli → Kovilpalayam → Saravanampatti → Ganapathy → Peelamedu → Sri Shakthi Institute of Engineering and Technology',
      stops: [
        DemoStop(name: 'Annur', latitude: 11.2335, longitude: 77.0988),
        DemoStop(name: 'Kanjampalli', latitude: 11.1822, longitude: 77.0765),
        DemoStop(name: 'Kovilpalayam', latitude: 11.1278, longitude: 77.0375),
        DemoStop(name: 'Saravanampatti', latitude: 11.0788, longitude: 77.0005),
        DemoStop(name: 'Ganapathy', latitude: 11.0315, longitude: 76.9852),
        DemoStop(name: 'Peelamedu', latitude: 11.0292, longitude: 77.0286),
        DemoStop(name: 'Sri Shakthi Institute of Engineering and Technology', latitude: 11.1075, longitude: 77.1005),
      ],
    ),
    'Bus 04': DemoRoute(
      routeName: 'Pollachi → Negamam → Kinathukadavu → Madukkarai → Eachanari → Sundarapuram → Sri Shakthi Institute of Engineering and Technology',
      stops: [
        DemoStop(name: 'Pollachi', latitude: 10.6620, longitude: 77.0065),
        DemoStop(name: 'Negamam', latitude: 10.7412, longitude: 77.0864),
        DemoStop(name: 'Kinathukadavu', latitude: 10.8148, longitude: 77.0195),
        DemoStop(name: 'Madukkarai', latitude: 10.9044, longitude: 76.9612),
        DemoStop(name: 'Eachanari', latitude: 10.9392, longitude: 76.9734),
        DemoStop(name: 'Sundarapuram', latitude: 10.9632, longitude: 76.9744),
        DemoStop(name: 'Sri Shakthi Institute of Engineering and Technology', latitude: 11.1075, longitude: 77.1005),
      ],
    ),
    'Bus 05': DemoRoute(
      routeName: 'Sulur → Irugur → Singanallur → Ramanathapuram → Ukkadam → Eachanari → Sri Shakthi Institute of Engineering and Technology',
      stops: [
        DemoStop(name: 'Sulur', latitude: 11.0272, longitude: 77.1264),
        DemoStop(name: 'Irugur', latitude: 11.0205, longitude: 77.0652),
        DemoStop(name: 'Singanallur', latitude: 10.9996, longitude: 77.0255),
        DemoStop(name: 'Ramanathapuram', latitude: 10.9942, longitude: 76.9948),
        DemoStop(name: 'Ukkadam', latitude: 10.9878, longitude: 76.9627),
        DemoStop(name: 'Eachanari', latitude: 10.9392, longitude: 76.9734),
        DemoStop(name: 'Sri Shakthi Institute of Engineering and Technology', latitude: 11.1075, longitude: 77.1005),
      ],
    ),
  };

  final Map<String, LocalBusState> _states = {};
  Timer? _timer;
  final StreamController<List<Map<String, dynamic>>> _busesStreamController =
      StreamController<List<Map<String, dynamic>>>.broadcast();

  void _initStates() {
    _states['Bus 07'] = LocalBusState(
      busNumber: 'Bus 07',
      routeName: routes['Bus 07']!.routeName,
      driverName: 'Rajesh Kumar',
      lastUpdated: DateTime.now(),
    );
    _states['Bus 24'] = LocalBusState(
      busNumber: 'Bus 24',
      routeName: routes['Bus 24']!.routeName,
      driverName: 'Suresh Pillai',
      lastUpdated: DateTime.now(),
    );
    _states['Bus 01'] = LocalBusState(
      busNumber: 'Bus 01',
      routeName: routes['Bus 01']!.routeName,
      driverName: 'Ramesh Krishnan',
      lastUpdated: DateTime.now(),
    );
    _states['Bus 03'] = LocalBusState(
      busNumber: 'Bus 03',
      routeName: routes['Bus 03']!.routeName,
      driverName: 'Venkatesh Prasad',
      lastUpdated: DateTime.now(),
    );
    _states['Bus 04'] = LocalBusState(
      busNumber: 'Bus 04',
      routeName: routes['Bus 04']!.routeName,
      driverName: 'Murugan Swamy',
      lastUpdated: DateTime.now(),
    );
    _states['Bus 05'] = LocalBusState(
      busNumber: 'Bus 05',
      routeName: routes['Bus 05']!.routeName,
      driverName: 'Karthik Raja',
      lastUpdated: DateTime.now(),
    );
  }

  static String normalizeBusNumber(String busNo) {
    String clean = busNo.trim().replaceAll('_', ' ').toLowerCase();
    if (clean.contains('07') || clean.endsWith('7')) return 'Bus 07';
    if (clean.contains('24')) return 'Bus 24';
    if (clean.contains('01') || clean.endsWith('1')) return 'Bus 01';
    if (clean.contains('03') || clean.endsWith('3')) return 'Bus 03';
    if (clean.contains('04') || clean.endsWith('4')) return 'Bus 04';
    if (clean.contains('05') || clean.endsWith('5')) return 'Bus 05';
    
    // Try substring matching
    if (clean.contains('7')) return 'Bus 07';
    if (clean.contains('1')) return 'Bus 01';
    if (clean.contains('3')) return 'Bus 03';
    if (clean.contains('4')) return 'Bus 04';
    if (clean.contains('5')) return 'Bus 05';
    
    return 'Bus 01'; // Default fallback
  }

  bool isBusActiveLocally(String rawBusNo) {
    final busNumber = normalizeBusNumber(rawBusNo);
    return _states[busNumber]?.isTripActive ?? false;
  }

  void startDemoTrip(String rawBusNo, String routeName, String driverName) {
    final busNumber = normalizeBusNumber(rawBusNo);
    final state = _states[busNumber]!;
    state.isTripActive = true;
    state.currentStopIndex = 0.0;
    state.speed = 40.0;
    state.lastUpdated = DateTime.now();

    _startTimer();
    _notifyListeners();
  }

  void stopDemoTrip(String rawBusNo) {
    final busNumber = normalizeBusNumber(rawBusNo);
    final state = _states[busNumber]!;
    state.isTripActive = false;
    state.speed = 0.0;
    state.lastUpdated = DateTime.now();

    _notifyListeners();
  }

  void updateDemoStopIndex(String rawBusNo, int stopIndex) {
    final busNumber = normalizeBusNumber(rawBusNo);
    final state = _states[busNumber]!;
    final route = routes[busNumber]!;
    if (stopIndex >= 0 && stopIndex < route.stops.length) {
      state.currentStopIndex = stopIndex.toDouble();
      state.speed = stopIndex == route.stops.length - 1 ? 0.0 : 40.0;
      state.lastUpdated = DateTime.now();
      _notifyListeners();
    }
  }

  void updateDemoProgress(String rawBusNo, double indexProgress) {
    final busNumber = normalizeBusNumber(rawBusNo);
    final state = _states[busNumber]!;
    final route = routes[busNumber]!;
    if (indexProgress >= 0.0 && indexProgress <= route.stops.length - 1) {
      state.currentStopIndex = indexProgress;
      state.speed = indexProgress >= route.stops.length - 1 ? 0.0 : 42.0;
      state.lastUpdated = DateTime.now();
      _notifyListeners();
    }
  }

  Map<String, dynamic> getLocalBusData(String rawBusNo) {
    final busNumber = normalizeBusNumber(rawBusNo);
    final state = _states[busNumber]!;
    final route = routes[busNumber]!;

    int index1 = state.currentStopIndex.floor();
    int index2 = state.currentStopIndex.ceil();
    if (index1 >= route.stops.length) {
      index1 = route.stops.length - 1;
    }
    if (index2 >= route.stops.length) {
      index2 = route.stops.length - 1;
    }

    double fraction = state.currentStopIndex - index1;
    final stop1 = route.stops[index1];
    final stop2 = route.stops[index2];

    double latitude = stop1.latitude + (stop2.latitude - stop1.latitude) * fraction;
    double longitude = stop1.longitude + (stop2.longitude - stop1.longitude) * fraction;

    String currentStop = stop1.name;
    String nextStop = stop2.name;
    if (index1 == index2 && index1 == route.stops.length - 1) {
      nextStop = 'College'; // Stays at College, or Arrived
    }

    return {
      'busId': busNumber.toLowerCase().replaceAll(' ', '_'),
      'busNumber': busNumber,
      'driverName': state.driverName,
      'routeName': state.routeName,
      'isOnline': state.isTripActive,
      'status': state.isTripActive ? 'On Route' : 'Offline',
      'currentLatitude': latitude,
      'currentLongitude': longitude,
      'speed': state.speed,
      'lastUpdated': Timestamp.fromDate(state.lastUpdated),
      'currentStop': currentStop,
      'nextStop': nextStop,
      'isDemo': true,
    };
  }

  List<Map<String, dynamic>> getAllDemoBuses() {
    return _states.values.map((state) {
      return getLocalBusData(state.busNumber);
    }).toList();
  }

  List<DemoStop> getStopsListForRoute(String routeName) {
    // 1. Try normalizing as bus number first
    final normalized = normalizeBusNumber(routeName);
    if (routes.containsKey(normalized)) {
      return routes[normalized]!.stops;
    }

    // 2. Exact match routeName
    for (var route in routes.values) {
      if (route.routeName == routeName) {
        return route.stops;
      }
    }
    // 3. Try partial match
    for (var entry in routes.entries) {
      if (routeName.contains(entry.key) || entry.value.routeName.contains(routeName) || entry.key.contains(routeName)) {
        return entry.value.stops;
      }
    }

    // 4. Try matching standard names of routes
    String routeLower = routeName.toLowerCase();
    if (routeLower.contains('annur')) return routes['Bus 01']!.stops;
    if (routeLower.contains('mettupalayam') || routeLower.contains('mup')) return routes['Bus 03']!.stops;
    if (routeLower.contains('pollachi south') || (routeLower.contains('pollachi') && routeLower.contains('negamam'))) return routes['Bus 04']!.stops;
    if (routeLower.contains('sulur')) return routes['Bus 05']!.stops;
    if (routeLower.contains('pollachi')) return routes['Bus 07']!.stops;
    if (routeLower.contains('coimbatore') || routeLower.contains('cbe')) return routes['Bus 24']!.stops;

    return [];
  }

  void _startTimer() {
    if (_timer != null) return;
    _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
      bool activeAny = false;
      _states.forEach((key, state) {
        if (state.isTripActive) {
          activeAny = true;
          final route = routes[key];
          if (route != null) {
            double nextIndex = state.currentStopIndex + 0.05; // moves ~5% of stop gap per tick
            if (nextIndex >= route.stops.length - 1) {
              nextIndex = (route.stops.length - 1).toDouble();
              state.speed = 0.0;
            } else {
              state.speed = 35.0 + (timer.tick % 12);
            }
            state.currentStopIndex = nextIndex;
            state.lastUpdated = DateTime.now();
          }
        }
      });

      if (!activeAny) {
        _timer?.cancel();
        _timer = null;
      }
      _notifyListeners();
    });
  }

  void _notifyListeners() {
    if (_busesStreamController.hasListener) {
      _busesStreamController.add(getAllDemoBuses());
    }
  }

  Stream<List<Map<String, dynamic>>> streamBusesWithDetails() {
    final controller = StreamController<List<Map<String, dynamic>>>.broadcast();

    StreamSubscription? busesSub;
    StreamSubscription? driversSub;
    StreamSubscription? routesSub;
    StreamSubscription? busLocationsSub;

    List<QueryDocumentSnapshot> busesDocs = [];
    List<QueryDocumentSnapshot> driversDocs = [];
    List<QueryDocumentSnapshot> routesDocs = [];
    List<QueryDocumentSnapshot> busLocationsDocs = [];

    bool busesLoaded = false;

    Timer? timeoutTimer;
    bool timedOut = false;

    void emitMerged() {
      if (timedOut) return;

      final Map<String, String> driversMap = {};
      for (var doc in driversDocs) {
        final data = doc.data() as Map<String, dynamic>? ?? {};
        final name = data['name'] as String? ?? data['driverName'] as String? ?? 'Unknown Driver';
        driversMap[doc.id] = name;
      }

      final Map<String, String> routesMap = {};
      for (var doc in routesDocs) {
        final data = doc.data() as Map<String, dynamic>? ?? {};
        final name = data['routeName'] as String? ?? data['name'] as String? ?? 'Unassigned Route';
        routesMap[doc.id] = name;
      }

      // Map of bus locations by busId (normalized, e.g. "bus_07")
      final Map<String, Map<String, dynamic>> locationsMap = {};
      for (var doc in busLocationsDocs) {
        locationsMap[doc.id.toLowerCase()] = doc.data() as Map<String, dynamic>? ?? {};
      }

      final List<Map<String, dynamic>> list = [];
      for (var busDoc in busesDocs) {
        final busData = busDoc.data() as Map<String, dynamic>? ?? {};
        final busId = busDoc.id;
        final rawBusNo = busData['busNumber'] ?? busData['number'] ?? 'Bus';
        final busNumber = normalizeBusNumber(rawBusNo.toString());
        final String cleanBusId = busNumber.toLowerCase().replaceAll(' ', '_');

        if (isBusActiveLocally(busNumber)) {
          list.add(getLocalBusData(busNumber));
        } else {
          final String driverId = busData['driverId'] as String? ?? '';
          final String routeId = busData['routeId'] as String? ?? '';

          final String driverName = driversMap.containsKey(driverId)
              ? driversMap[driverId]!
              : (busData['driverName'] as String? ?? busData['driver'] as String? ?? 'Unknown Driver');

          final String routeName = routesMap.containsKey(routeId)
              ? routesMap[routeId]!
              : (busData['routeName'] as String? ?? busData['route'] as String? ?? 'Unassigned Route');

          // Look up live location from bus_locations collection
          final liveLoc = locationsMap[cleanBusId];
          final bool isTracking = liveLoc != null && (liveLoc['isTracking'] as bool? ?? false);

          final String status = isTracking ? 'On Route' : 'Offline';
          final bool isOnline = isTracking;

          double? currentLatitude;
          double? currentLongitude;
          double speed = 0.0;
          Timestamp? lastUpdated;
          String currentStop = 'N/A';
          String nextStop = 'N/A';

          if (isTracking) {
            currentLatitude = (liveLoc['latitude'] as num?)?.toDouble();
            currentLongitude = (liveLoc['longitude'] as num?)?.toDouble();
            speed = (liveLoc['speed'] as num?)?.toDouble() ?? 0.0;
            lastUpdated = liveLoc['timestamp'] as Timestamp?;

            if (currentLatitude != null && currentLongitude != null) {
              // Calculate nearest stop and next stop based on coordinates
              final stops = routes[busNumber]?.stops ?? [];
              if (stops.isNotEmpty) {
                int closestIdx = 0;
                double minDistance = double.infinity;
                for (int i = 0; i < stops.length; i++) {
                  final stop = stops[i];
                  final dist = Geolocator.distanceBetween(
                      currentLatitude, currentLongitude, stop.latitude, stop.longitude);
                  if (dist < minDistance) {
                    minDistance = dist;
                    closestIdx = i;
                  }
                }
                currentStop = stops[closestIdx].name;
                nextStop = closestIdx + 1 < stops.length
                    ? stops[closestIdx + 1].name
                    : 'Sri Shakthi Institute of Engineering and Technology';
              }
            }
          }

          list.add({
            'busId': busId,
            'busNumber': busNumber,
            'driverName': driverName,
            'routeName': routeName,
            'isOnline': isOnline,
            'status': status,
            'currentLatitude': currentLatitude,
            'currentLongitude': currentLongitude,
            'speed': speed,
            'lastUpdated': lastUpdated,
            'currentStop': currentStop,
            'nextStop': nextStop,
            'isDemo': false,
          });
        }
      }

      if (list.isEmpty) {
        controller.add(getAllDemoBuses());
      } else {
        // Overlay any locally active demo buses that aren't in Firestore list
        for (var localState in _states.values) {
          if (localState.isTripActive) {
            final idx = list.indexWhere((b) => b['busNumber'] == localState.busNumber);
            if (idx == -1) {
              list.add(getLocalBusData(localState.busNumber));
            }
          }
        }
        controller.add(list);
      }
    }

    void fallbackToDemo() {
      if (timedOut) return;
      timedOut = true;
      timeoutTimer?.cancel();
      busesSub?.cancel();
      driversSub?.cancel();
      routesSub?.cancel();
      busLocationsSub?.cancel();

      debugPrint("DemoTrackingService: Falling back to local demo streams.");
      controller.add(getAllDemoBuses());

      final localSub = _busesStreamController.stream.listen((localList) {
        controller.add(localList);
      });
      controller.onCancel = () {
        localSub.cancel();
      };
    }

    timeoutTimer = Timer(const Duration(seconds: 2), () {
      if (!busesLoaded) {
        fallbackToDemo();
      }
    });

    try {
      final db = FirebaseFirestore.instance;
      busesSub = db.collection('buses').snapshots().listen((snap) {
        busesDocs = snap.docs;
        busesLoaded = true;
        emitMerged();
      }, onError: (err) {
        debugPrint("Error listening to buses collection: $err");
        fallbackToDemo();
      });

      driversSub = db.collection('drivers').snapshots().listen((snap) {
        driversDocs = snap.docs;
        if (busesLoaded) emitMerged();
      }, onError: (err) {
        debugPrint("Error listening to drivers collection: $err");
      });

      routesSub = db.collection('routes').snapshots().listen((snap) {
        routesDocs = snap.docs;
        if (busesLoaded) emitMerged();
      }, onError: (err) {
        debugPrint("Error listening to routes collection: $err");
      });

      busLocationsSub = db.collection('bus_locations').snapshots().listen((snap) {
        busLocationsDocs = snap.docs;
        if (busesLoaded) emitMerged();
      }, onError: (err) {
        debugPrint("Error listening to bus_locations collection: $err");
      });

      final localChangesSub = _busesStreamController.stream.listen((_) {
        if (busesLoaded && !timedOut) {
          emitMerged();
        }
      });

      controller.onCancel = () {
        timeoutTimer?.cancel();
        busesSub?.cancel();
        driversSub?.cancel();
        routesSub?.cancel();
        busLocationsSub?.cancel();
        localChangesSub.cancel();
      };

    } catch (e) {
      debugPrint("Exception setting up Firestore streams: $e");
      fallbackToDemo();
    }

    return controller.stream;
  }
}
