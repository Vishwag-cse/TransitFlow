import 'dart:async';
import '../services/analytics_service.dart';

class AnalyticsData {
  final int totalBuses;
  final int runningBuses;
  final int delayedBuses;
  final int inactiveBuses;
  final int totalDrivers;
  final int totalStudents;
  final int totalRoutes;
  final double fuelConsumed;
  final int tripsToday;
  final int studentsCarried;

  AnalyticsData({
    required this.totalBuses,
    required this.runningBuses,
    required this.delayedBuses,
    required this.inactiveBuses,
    required this.totalDrivers,
    required this.totalStudents,
    required this.totalRoutes,
    required this.fuelConsumed,
    required this.tripsToday,
    required this.studentsCarried,
  });
}

class AnalyticsRepository {
  final AnalyticsService _service = AnalyticsService();

  Stream<int> getTotalBuses() => _service.getTotalBuses();
  Stream<int> getRunningBuses() => _service.getRunningBuses();
  Stream<int> getDelayedBuses() => _service.getDelayedBuses();
  Stream<int> getInactiveBuses() => _service.getInactiveBuses();
  Stream<int> getTotalDrivers() => _service.getTotalDrivers();
  Stream<int> getTotalStudents() => _service.getTotalStudents();
  Stream<int> getTotalRoutes() => _service.getTotalRoutes();
  Stream<double> getFuelConsumed() => _service.getFuelConsumed();
  Stream<int> getTripsToday() => _service.getTripsToday();
  Stream<int> getStudentsCarried() => _service.getStudentsCarried();

  Stream<AnalyticsData> streamAnalytics() {
    late StreamController<AnalyticsData> controller;
    
    StreamSubscription? busesSub;
    StreamSubscription? runningSub;
    StreamSubscription? delayedSub;
    StreamSubscription? inactiveSub;
    StreamSubscription? driversSub;
    StreamSubscription? studentsSub;
    StreamSubscription? routesSub;
    StreamSubscription? fuelSub;
    StreamSubscription? tripsTodaySub;
    StreamSubscription? carriedSub;

    int? totalBuses;
    int? runningBuses;
    int? delayedBuses;
    int? inactiveBuses;
    int? totalDrivers;
    int? totalStudents;
    int? totalRoutes;
    double? fuelConsumed;
    int? tripsToday;
    int? studentsCarried;

    void emitLatest() {
      if (totalBuses != null &&
          runningBuses != null &&
          delayedBuses != null &&
          inactiveBuses != null &&
          totalDrivers != null &&
          totalStudents != null &&
          totalRoutes != null &&
          fuelConsumed != null &&
          tripsToday != null &&
          studentsCarried != null) {
        controller.add(AnalyticsData(
          totalBuses: totalBuses!,
          runningBuses: runningBuses!,
          delayedBuses: delayedBuses!,
          inactiveBuses: inactiveBuses!,
          totalDrivers: totalDrivers!,
          totalStudents: totalStudents!,
          totalRoutes: totalRoutes!,
          fuelConsumed: fuelConsumed!,
          tripsToday: tripsToday!,
          studentsCarried: studentsCarried!,
        ));
      }
    }

    controller = StreamController<AnalyticsData>(
      onListen: () {
        busesSub = getTotalBuses().listen((val) { totalBuses = val; emitLatest(); }, onError: controller.addError);
        runningSub = getRunningBuses().listen((val) { runningBuses = val; emitLatest(); }, onError: controller.addError);
        delayedSub = getDelayedBuses().listen((val) { delayedBuses = val; emitLatest(); }, onError: controller.addError);
        inactiveSub = getInactiveBuses().listen((val) { inactiveBuses = val; emitLatest(); }, onError: controller.addError);
        driversSub = getTotalDrivers().listen((val) { totalDrivers = val; emitLatest(); }, onError: controller.addError);
        studentsSub = getTotalStudents().listen((val) { totalStudents = val; emitLatest(); }, onError: controller.addError);
        routesSub = getTotalRoutes().listen((val) { totalRoutes = val; emitLatest(); }, onError: controller.addError);
        fuelSub = getFuelConsumed().listen((val) { fuelConsumed = val; emitLatest(); }, onError: controller.addError);
        tripsTodaySub = getTripsToday().listen((val) { tripsToday = val; emitLatest(); }, onError: controller.addError);
        carriedSub = getStudentsCarried().listen((val) { studentsCarried = val; emitLatest(); }, onError: controller.addError);
      },
      onCancel: () {
        busesSub?.cancel();
        runningSub?.cancel();
        delayedSub?.cancel();
        inactiveSub?.cancel();
        driversSub?.cancel();
        studentsSub?.cancel();
        routesSub?.cancel();
        fuelSub?.cancel();
        tripsTodaySub?.cancel();
        carriedSub?.cancel();
      },
    );

    return controller.stream;
  }
}
