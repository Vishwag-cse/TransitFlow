/// Student Dashboard — feature hub for Student/User role.
/// Provides access to: Track Bus, Bus List, Seat Availability,
/// Delay Notifications, Bus Timetable, Profile, and Logout.

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'student_tracking_screen.dart';
import 'bus_list_screen.dart';
import 'notification_screen.dart';
import 'profile_screen.dart';
import 'timetable_screen.dart';
import '../widgets/dashboard_card.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

class StudentDashboard extends StatelessWidget {
  const StudentDashboard({super.key});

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
        if (role != 'Student') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );
          });
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final colorScheme = Theme.of(context).colorScheme;

    // Feature definitions: label, icon, color, destination screen
    final List<Map<String, dynamic>> features = [
      {
        'title': 'Track Bus',
        'icon': Icons.directions_bus_rounded,
        'color': Colors.blue,
        'screen': const StudentTrackingScreen(),
      },
      {
        'title': 'Bus List',
        'icon': Icons.list_rounded,
        'color': Colors.teal,
        'screen': const BusListScreen(),
      },

      {
        'title': 'Delay Notifications',
        'icon': Icons.notifications_active_rounded,
        'color': Colors.orange,
        'screen': const NotificationScreen(role: 'student'),
      },
      {
        'title': 'Bus Timetable',
        'icon': Icons.schedule_rounded,
        'color': Colors.indigo,
        'screen': const TimetableScreen(),
      },
      {
        'title': 'Profile',
        'icon': Icons.person_rounded,
        'color': Colors.cyan,
        'screen': const ProfileScreen(role: 'Student'),
      },
    ];

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Student Dashboard'),
        centerTitle: true,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          // Logout button in app bar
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
              // ── Welcome Banner ──────────────────────────────────────
              _buildWelcomeBanner(context, colorScheme),
              const SizedBox(height: 16),

              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('students')
                    .where('email', isEqualTo: user.email?.trim())
                    .limit(1)
                    .snapshots(),
                builder: (context, studentSnapshot) {
                  if (!studentSnapshot.hasData || studentSnapshot.data!.docs.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  final studentData = studentSnapshot.data!.docs.first.data() as Map<String, dynamic>;
                  final String assignedRoute = studentData['route'] ?? 'Unassigned';

                  return StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('delay_notifications')
                        .where('routeId', isEqualTo: assignedRoute)
                        .where('status', isEqualTo: 'Active')
                        .snapshots(),
                    builder: (context, delaySnapshot) {
                      if (!delaySnapshot.hasData || delaySnapshot.data!.docs.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      final delayDoc = delaySnapshot.data!.docs.first;
                      final delayData = delayDoc.data() as Map<String, dynamic>;
                      final int mins = delayData['delayMinutes'] ?? 0;
                      final String reason = delayData['reason'] ?? 'Traffic';
                      final etaTime = (delayData['expectedArrivalTime'] as Timestamp?)?.toDate();
                      final formattedEta = etaTime != null
                          ? '${etaTime.hour.toString().padLeft(2, '0')}:${etaTime.minute.toString().padLeft(2, '0')}'
                          : 'N/A';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.red[50],
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.red[200]!),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.warning_amber_rounded, color: Colors.red[800], size: 28),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Active Delay Notification',
                                    style: TextStyle(
                                      color: Colors.red[900],
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Your assigned route is delayed by $mins minutes due to: $reason.',
                                    style: TextStyle(color: Colors.red[800], fontSize: 12),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Expected ETA: $formattedEta',
                                    style: TextStyle(color: Colors.red[950], fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 20),

              Text(
                'Quick Access',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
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

      // ── Bottom navigation shortcut to Track Bus ─────────────────────
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const StudentTrackingScreen(),
          ),
        ),
        icon: const Icon(Icons.directions_bus_rounded),
        label: const Text('Track Bus'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
    );
      },
    );
  }

  Widget _buildWelcomeBanner(
      BuildContext context, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.blue, Color(0xFF1565C0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.school_rounded, size: 40, color: Colors.white),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello, Student!',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const Text(
                'Track your bus in real time',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Shows a confirmation dialog before logging out.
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
              try {
                print("STEP 1");
                Navigator.pop(dialogContext);
                print("STEP 2");
                await AuthService().logout();
                print("STEP 3");
                if (context.mounted) {
                  print("STEP 4");
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                  print("STEP 5");
                }
              } catch (e) {
                print("LOGOUT ERROR:");
                print(e);
              }
            },
            child: const Text("Logout"),
          ),
        ],
      ),
    );
  }
}