import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'admin_manage_buses_screen.dart';
import 'manage_drivers_screen.dart';
import 'manage_students_screen.dart';
import 'manage_routes_screen.dart';
import 'analytics_screen.dart';
import 'admin_notifications_screen.dart';
import 'user_management_screen.dart';
import 'settings_screen.dart';
import 'admin_delays_screen.dart';
import '../widgets/dashboard_card.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

import 'package:firebase_auth/firebase_auth.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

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
        if (role != 'Administrator') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );
          });
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        // 8 Required Admin Feature Cards with modern color-coding
        final List<Map<String, dynamic>> features = [
      {
        'title': 'Manage Buses',
        'icon': Icons.directions_bus_filled_rounded,
        'color': const Color(0xFF1E3A8A), // Navy Blue
        'screen': const AdminManageBusesScreen(),
      },
      {
        'title': 'Manage Drivers',
        'icon': Icons.drive_eta_rounded,
        'color': const Color(0xFF0F766E), // Teal
        'screen': const ManageDriversScreen(),
      },
      {
        'title': 'Manage Students',
        'icon': Icons.school_rounded,
        'color': const Color(0xFF6D28D9), // Purple
        'screen': const ManageStudentsScreen(),
      },
      {
        'title': 'Manage Routes',
        'icon': Icons.route_rounded,
        'color': const Color(0xFF0369A1), // Sky Blue
        'screen': const ManageRoutesScreen(),
      },
      {
        'title': 'Analytics Dashboard',
        'icon': Icons.bar_chart_rounded,
        'color': const Color(0xFFB45309), // Amber
        'screen': const AnalyticsScreen(),
      },
      {
        'title': 'Notifications',
        'icon': Icons.notifications_active_rounded,
        'color': const Color(0xFFBE123C), // Rose Red
        'screen': const AdminNotificationsScreen(),
      },
      {
        'title': 'User Management',
        'icon': Icons.manage_accounts_rounded,
        'color': const Color(0xFF4D7C0F), // Lime Green
        'screen': const UserManagementScreen(),
      },
      {
        'title': 'Active Delays',
        'icon': Icons.report_problem_rounded,
        'color': const Color(0xFFC2410C),
        'screen': const AdminDelaysScreen(),
      },
      {
        'title': 'Settings',
        'icon': Icons.settings_rounded,
        'color': const Color(0xFF475569), // Slate Grey
        'screen': const SettingsScreen(),
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Modern off-white / light slate background
      appBar: AppBar(
        title: const Text(
          'Admin Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF1E3A8A),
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome Banner
              _buildAdminBanner(context),
              const SizedBox(height: 24),

              // KPI Summary Block
              Text(
                'System Summary',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1E3A8A),
                    ),
              ),
              const SizedBox(height: 12),
              _buildSummaryCounters(context),
              const SizedBox(height: 28),

              Text(
                'Admin Tools',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1E3A8A),
                    ),
              ),
              const SizedBox(height: 12),

              // Feature cards grid (8 items)
              _buildFeatureGrid(context, features),
            ],
          ),
        ),
      ),
    );
      },
    );
  }

  Widget _buildAdminBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E3A8A), Color(0xFF0F172A)], // Rich deep gradient
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A8A).withOpacity(0.15),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.admin_panel_settings_rounded,
              size: 36,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, Admin Officer',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'System ID: ADM-2024-99 • Campus Portal',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCounters(BuildContext context) {
    return StreamBuilder<DashboardStats>(
      stream: _streamDashboardStats(),
      builder: (context, snapshot) {
        final stats = snapshot.data ?? DashboardStats(
          totalBuses: 0,
          totalDrivers: 0,
          totalRoutes: 0,
          totalUsers: 0,
          activeBuses: 0,
          delayedBuses: 0,
        );
        return _buildStatsSection(stats);
      },
    );
  }

  Widget _buildStatsSection(DashboardStats stats) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        int crossAxisCount = 3;
        double mainAxisExtent = 95;

        if (width > 900) {
          crossAxisCount = 6;
          mainAxisExtent = 95;
        } else if (width > 600) {
          crossAxisCount = 3;
          mainAxisExtent = 95;
        } else {
          // mobile screens
          crossAxisCount = 2;
          mainAxisExtent = 90;
        }

        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: crossAxisCount,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: mainAxisExtent,
          children: [
            _buildStatCell(context, 'Total Buses', stats.totalBuses.toString(), const Color(0xFF1E3A8A), Icons.directions_bus_rounded),
            _buildStatCell(context, 'Total Drivers', stats.totalDrivers.toString(), const Color(0xFF0F766E), Icons.drive_eta_rounded),
            _buildStatCell(context, 'Total Users', stats.totalUsers.toString(), const Color(0xFF6D28D9), Icons.school_rounded),
            _buildStatCell(context, 'Total Routes', stats.totalRoutes.toString(), const Color(0xFF0369A1), Icons.route_rounded),
            _buildStatCell(context, 'Active Buses', stats.activeBuses.toString(), const Color(0xFF4D7C0F), Icons.play_circle_filled_rounded),
            _buildStatCell(context, 'Delayed Buses', stats.delayedBuses.toString(), const Color(0xFFBE123C), Icons.warning_amber_rounded),
          ],
        );
      },
    );
  }

  Widget _buildStatCell(BuildContext context, String label, String value, Color color, IconData icon) {
    final double width = MediaQuery.of(context).size.width;
    final bool useVertical = width < 480;

    return Card(
      elevation: 0,
      color: color.withOpacity(0.05),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: color.withOpacity(0.12), width: 1.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 10.0),
        child: useVertical
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(icon, size: 20, color: color),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      value,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Expanded(
                    child: Center(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.black54,
                          fontWeight: FontWeight.w600,
                          height: 1.1,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 18, color: color),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            value,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: color,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.black54,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildFeatureGrid(BuildContext context, List<Map<String, dynamic>> features) {
    final double width = MediaQuery.of(context).size.width;
    int crossAxisCount = 2;
    double childAspectRatio = 1.15;

    if (width > 900) {
      crossAxisCount = 4;
      childAspectRatio = 1.35;
    } else if (width > 600) {
      crossAxisCount = 3;
      childAspectRatio = 1.25;
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: childAspectRatio,
      ),
      itemCount: features.length,
      itemBuilder: (context, index) {
        final item = features[index];
        return AdminFeatureCard(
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
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Logout', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text(
          'Are you sure you want to log out of the Admin portal?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1E3A8A),
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);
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

class DashboardStats {
  final int totalBuses;
  final int totalDrivers;
  final int totalRoutes;
  final int totalUsers;
  final int activeBuses;
  final int delayedBuses;

  DashboardStats({
    required this.totalBuses,
    required this.totalDrivers,
    required this.totalRoutes,
    required this.totalUsers,
    required this.activeBuses,
    required this.delayedBuses,
  });
}

Stream<DashboardStats> _streamDashboardStats() {
  final controller = StreamController<DashboardStats>();
  
  QuerySnapshot? busesSnap;
  QuerySnapshot? driversSnap;
  QuerySnapshot? routesSnap;
  QuerySnapshot? usersSnap;

  void emitLatest() {
    if (busesSnap != null && driversSnap != null && routesSnap != null && usersSnap != null) {
      final totalBuses = busesSnap!.docs.length;
      final totalDrivers = driversSnap!.docs.length;
      final totalRoutes = routesSnap!.docs.length;
      final totalUsers = usersSnap!.docs.length;

      int activeBuses = 0;
      int delayedBuses = 0;
      for (var doc in busesSnap!.docs) {
        final data = doc.data() as Map<String, dynamic>?;
        final status = data?['status']?.toString();
        if (status == 'On Route') {
          activeBuses++;
        } else if (status == 'Delayed') {
          delayedBuses++;
        }
      }

      controller.add(DashboardStats(
        totalBuses: totalBuses,
        totalDrivers: totalDrivers,
        totalRoutes: totalRoutes,
        totalUsers: totalUsers,
        activeBuses: activeBuses,
        delayedBuses: delayedBuses,
      ));
    }
  }

  final subBuses = FirebaseFirestore.instance.collection('buses').snapshots().listen((snap) {
    busesSnap = snap;
    emitLatest();
  });
  final subDrivers = FirebaseFirestore.instance.collection('drivers').snapshots().listen((snap) {
    driversSnap = snap;
    emitLatest();
  });
  final subRoutes = FirebaseFirestore.instance.collection('routes').snapshots().listen((snap) {
    routesSnap = snap;
    emitLatest();
  });
  final subUsers = FirebaseFirestore.instance.collection('users').snapshots().listen((snap) {
    usersSnap = snap;
    emitLatest();
  });

  controller.onCancel = () {
    subBuses.cancel();
    subDrivers.cancel();
    subRoutes.cancel();
    subUsers.cancel();
  };

  return controller.stream;
}

class AdminFeatureCard extends StatefulWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const AdminFeatureCard({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  State<AdminFeatureCard> createState() => _AdminFeatureCardState();
}

class _AdminFeatureCardState extends State<AdminFeatureCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        transform: _isHovered ? (Matrix4.identity()..scale(1.04)) : Matrix4.identity(),
        child: Card(
          elevation: _isHovered ? 6 : 2,
          shadowColor: widget.color.withOpacity(0.15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: widget.color.withOpacity(_isHovered ? 0.3 : 0.08),
              width: 1.5,
            ),
          ),
          color: Colors.white,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: widget.color.withOpacity(0.08),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          widget.icon,
                          size: 24,
                          color: widget.color,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
