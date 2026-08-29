/// Notification Screen — shows bus delay notifications.
/// For students: read-only view of delay alerts.
/// For drivers: form to report a new delay (reason selection).
/// For admins: manage/clear all notifications.

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';

class NotificationScreen extends StatefulWidget {
  /// 'student', 'driver', or 'admin'
  final String role;

  const NotificationScreen({super.key, required this.role});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  StreamSubscription? _notifSub;

  // Real-time notifications synchronized from Firestore
  final List<Map<String, dynamic>> _notifications = [];

  // Delay reason options for driver reporting
  final List<String> _delayReasons = [
    'Traffic Jam',
    'Tyre Puncture',
    'Engine Breakdown',
    'Accident Ahead',
    'Road Block',
    'Fuel Issue',
    'Driver Emergency',
    'Weather Conditions',
    'Other',
  ];

  String? _selectedReason;
  final _detailsController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _listenToNotifications();
  }

  void _listenToNotifications() {
    _notifSub = FirebaseFirestore.instance
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
      if (mounted) {
        setState(() {
          _notifications.clear();
          for (var doc in snapshot.docs) {
            final data = doc.data();
            final title = data['title'] ?? 'Bus Delayed';
            final body = data['body'] ?? '';
            final busNo = data['busNumber'] ?? 'Bus';

            IconData icon = Icons.warning_amber_rounded;
            Color color = Colors.amber;
            if (body.toLowerCase().contains('traffic')) {
              icon = Icons.traffic_rounded;
              color = Colors.orange;
            } else if (body.toLowerCase().contains('puncture') || body.toLowerCase().contains('tyre')) {
              icon = Icons.tire_repair_rounded;
              color = Colors.red;
            } else if (body.toLowerCase().contains('breakdown')) {
              icon = Icons.car_repair_rounded;
              color = Colors.deepOrange;
            }

            _notifications.add({
              'docId': doc.id,
              'busNo': busNo,
              'reason': title,
              'delay': body,
              'route': 'Assigned Route',
              'time': data['time'] ?? 'Just now',
              'icon': icon,
              'color': color,
            });
          }

          if (_notifications.isEmpty) {
            _notifications.addAll([
              {'busNo': 'Bus 02', 'reason': 'Traffic Jam', 'delay': 'Delayed by 15 mins due to Traffic Jam', 'route': 'Railway Station → Hostel', 'time': '09:30 AM', 'icon': Icons.traffic_rounded, 'color': Colors.orange},
              {'busNo': 'Bus 05', 'reason': 'Tyre Puncture', 'delay': 'Delayed by 30 mins due to Tyre Puncture', 'route': 'East Gate → Canteen', 'time': '10:00 AM', 'icon': Icons.tire_repair_rounded, 'color': Colors.red},
            ]);
          }
        });
      }
    });
  }

  void _reportDelay() async {
    final reason = _selectedReason;
    final details = _detailsController.text.trim();
    if (reason != null) {
      String description = 'Delayed due to $reason.';
      if (details.isNotEmpty) {
        description += ' Details: $details';
      }

      String busName = 'Bus 01';
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && user.email != null) {
        final query = await FirebaseFirestore.instance
            .collection('drivers')
            .where('email', isEqualTo: user.email!.trim())
            .limit(1)
            .get();
        if (query.docs.isNotEmpty) {
          busName = query.docs.first.data()['bus'] ?? 'Bus 01';
        }
      }

      await FirebaseFirestore.instance.collection('notifications').add({
        'busNumber': busName,
        'title': 'Delay: $reason',
        'body': description,
        'time': 'Just now',
        'isRead': false,
        'type': 'delay',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Delay reported: $reason'),
        ),
      );
      Navigator.pop(context);
    }
  }

  void _clearAllNotifications() async {
    final batch = FirebaseFirestore.instance.batch();
    final query = await FirebaseFirestore.instance.collection('notifications').get();
    for (var doc in query.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    _detailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.role == 'driver'
            ? 'Report Delay'
            : widget.role == 'admin'
                ? 'Manage Delay Notifications'
                : 'Delay Notifications'),
        centerTitle: true,
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        actions: widget.role == 'admin'
            ? [
                IconButton(
                  icon: const Icon(Icons.clear_all_rounded),
                  tooltip: 'Clear All',
                  onPressed: _clearAllNotifications,
                ),
              ]
            : null,
      ),
      body: widget.role == 'driver'
          ? _buildDriverReportForm(context)
          : _buildNotificationList(context),
    );
  }

  // ── Student / Admin: list view ──────────────────────────────────────
  Widget _buildNotificationList(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        // Active alerts banner
        Container(
          width: double.infinity,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.orange.withOpacity(0.4)),
          ),
          child: Row(
            children: [
              const Icon(Icons.notifications_active_rounded,
                  color: Colors.orange),
              const SizedBox(width: 8),
              Text(
                '${_notifications.length} active delay alerts',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.orange,
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _notifications.length,
            itemBuilder: (context, index) =>
                _buildNotificationCard(context, _notifications[index], colorScheme),
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationCard(BuildContext context,
      Map<String, dynamic> n, ColorScheme colorScheme) {
    final color = n['color'] as Color;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(n['icon'] as IconData, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        n['busNo'] as String,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const Spacer(),
                      Text(
                        n['time'] as String,
                        style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    n['reason'] as String,
                    style: TextStyle(
                        color: color, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    n['route'] as String,
                    style: TextStyle(
                        fontSize: 12, color: colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Delayed by ${n['delay']}',
                      style: TextStyle(
                          fontSize: 12,
                          color: color,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.role == 'admin')
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                color: colorScheme.onSurfaceVariant,
                onPressed: () => setState(() => _notifications.remove(n)),
              ),
          ],
        ),
      ),
    );
  }

  // ── Driver: report delay form ───────────────────────────────────────
  Widget _buildDriverReportForm(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border:
                  Border.all(color: Colors.orange.withOpacity(0.3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.report_problem_rounded, color: Colors.orange),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Report a delay so students and admin are notified immediately.',
                    style: TextStyle(color: Colors.orange),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          Text('Delay Reason',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),

          // Reason chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _delayReasons.map((reason) {
              final selected = _selectedReason == reason;
              return ChoiceChip(
                label: Text(reason),
                selected: selected,
                onSelected: (_) =>
                    setState(() => _selectedReason = reason),
                selectedColor: Colors.orange,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : colorScheme.onSurface,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 24),

          Text('Additional Details (Optional)',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),

          TextField(
            controller: _detailsController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Describe the situation…',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: colorScheme.surfaceContainerHighest.withOpacity(0.4),
            ),
          ),

          const SizedBox(height: 32),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: _selectedReason == null
                  ? null
                  : _reportDelay,
              icon: const Icon(Icons.send_rounded),
              label: const Text('Send Delay Notification',
                  style: TextStyle(fontSize: 16)),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.orange,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
