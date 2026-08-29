/// Dashboard Screen — Role selection screen after login.
/// Displays three role cards: Student/User, Bus Driver, Administrator.
/// Each card navigates to its respective role dashboard.

import 'package:flutter/material.dart';
import 'student_dashboard.dart';
import 'driver_dashboard.dart';
import 'admin_dashboard.dart';
import '../widgets/dashboard_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Select Your Role'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: colorScheme.surface,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            children: [
              // ── Welcome Header ────────────────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.directions_bus_rounded,
                      size: 40,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Welcome to TransitFlow',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Choose your role to continue',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── Role Cards ────────────────────────────────────────────
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final cards = _buildRoleCards(context);
                    // Use grid layout on larger screens
                    if (constraints.maxWidth > 600) {
                      return GridView.count(
                        crossAxisCount: 3,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        childAspectRatio: 0.85,
                        children: cards,
                      );
                    }

                    // Use vertical list on smaller screens
                    return ListView.separated(
                      itemCount: cards.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 16),
                      itemBuilder: (context, index) => cards[index],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildRoleCards(BuildContext context) {
    return [
      // ── Student/User Card ─────────────────────────────────────────
      RoleCard(
        title: 'Student / User',
        subtitle: 'Track buses, check schedules & availability',
        icon: Icons.school_rounded,
        color: Colors.blue,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const StudentDashboard()),
          );
        },
      ),

      // ── Bus Driver Card ───────────────────────────────────────────
      RoleCard(
        title: 'Bus Driver',
        subtitle: 'Manage trips, location, delays & fuel',
        icon: Icons.drive_eta_rounded,
        color: Colors.green,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DriverDashboard()),
          );
        },
      ),

      // ── Administrator Card ────────────────────────────────────────
      RoleCard(
        title: 'Administrator',
        subtitle: 'Full system control & analytics',
        icon: Icons.admin_panel_settings_rounded,
        color: Colors.deepOrange,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AdminDashboard()),
          );
        },
      ),
    ];
  }
}
