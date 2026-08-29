/// Trip History Screen — drivers can review their past trips.

import 'package:flutter/material.dart';

class TripHistoryScreen extends StatelessWidget {
  const TripHistoryScreen({super.key});

  // Dummy trip history data
  static const List<Map<String, String>> _trips = [
    {
      'date': '22 Jul 2026',
      'bus': 'Bus 01',
      'route': 'Main Gate → Block A',
      'start': '07:00 AM',
      'end': '07:20 AM',
      'distance': '8.4 km',
      'passengers': '28',
      'status': 'Completed',
    },
    {
      'date': '21 Jul 2026',
      'bus': 'Bus 01',
      'route': 'Block A → Main Gate',
      'start': '01:00 PM',
      'end': '01:22 PM',
      'distance': '8.4 km',
      'passengers': '35',
      'status': 'Completed',
    },
    {
      'date': '21 Jul 2026',
      'bus': 'Bus 01',
      'route': 'Main Gate → Block A',
      'start': '07:00 AM',
      'end': '07:35 AM',
      'distance': '8.4 km',
      'passengers': '40',
      'status': 'Delayed',
    },
    {
      'date': '20 Jul 2026',
      'bus': 'Bus 01',
      'route': 'City Tour',
      'start': '09:00 AM',
      'end': '11:30 AM',
      'distance': '42 km',
      'passengers': '38',
      'status': 'Completed',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip History'),
        centerTitle: true,
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // ── Summary Banner ──────────────────────────────────────
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Colors.teal, Color(0xFF004D40)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _stat('${_trips.length}', 'Total Trips'),
                _stat(
                    '${_trips.where((t) => t['status'] == 'Completed').length}',
                    'Completed'),
                _stat(
                    '${_trips.where((t) => t['status'] == 'Delayed').length}',
                    'Delayed'),
              ],
            ),
          ),

          // ── Trip List ───────────────────────────────────────────
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _trips.length,
              itemBuilder: (context, index) =>
                  _buildTripCard(context, _trips[index], colorScheme),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTripCard(BuildContext context, Map<String, String> trip,
      ColorScheme colorScheme) {
    final isDelayed = trip['status'] == 'Delayed';
    final statusColor = isDelayed ? Colors.orange : Colors.green;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(trip['date']!,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(trip['status']!,
                      style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.route_rounded,
                    size: 14, color: Colors.teal),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(trip['route']!,
                      style: const TextStyle(fontSize: 13)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _tripDetail(Icons.play_circle_outline_rounded,
                    trip['start']!, colorScheme),
                _tripDetail(Icons.stop_circle_outlined,
                    trip['end']!, colorScheme),
                _tripDetail(Icons.speed_rounded,
                    trip['distance']!, colorScheme),
                _tripDetail(Icons.people_rounded,
                    '${trip['passengers']} pax', colorScheme),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tripDetail(
      IconData icon, String value, ColorScheme colorScheme) {
    return Row(
      children: [
        Icon(icon, size: 14, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(value,
            style: TextStyle(
                fontSize: 11, color: colorScheme.onSurfaceVariant)),
      ],
    );
  }

  Widget _stat(String value, String label) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20)),
        const SizedBox(height: 4),
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }
}
