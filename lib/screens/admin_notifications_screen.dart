import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';

class AdminNotificationsScreen extends StatefulWidget {
  const AdminNotificationsScreen({super.key});

  @override
  State<AdminNotificationsScreen> createState() =>
      _AdminNotificationsScreenState();
}

class _AdminNotificationsScreenState extends State<AdminNotificationsScreen> {
  StreamSubscription? _notifSub;

  // Real-time admin notifications synchronized from Firestore
  final List<Map<String, dynamic>> _notifications = [];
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
            final title = data['title'] ?? 'Alert';
            final body = data['body'] ?? '';
            
            IconData icon = Icons.warning_amber_rounded;
            Color color = Colors.orange;
            if (title.contains('Delay') || body.toLowerCase().contains('delayed')) {
              icon = Icons.warning_amber_rounded;
              color = Colors.orange;
            } else if (title.contains('Fuel') || body.toLowerCase().contains('fuel')) {
              icon = Icons.local_gas_station_rounded;
              color = Colors.brown;
            } else if (title.contains('Location') || body.toLowerCase().contains('location')) {
              icon = Icons.my_location_rounded;
              color = Colors.blue;
            }

            _notifications.add({
              'docId': doc.id,
              'title': title,
              'body': body,
              'time': data['time'] ?? 'Just now',
              'icon': icon,
              'color': color,
              'isRead': data['isRead'] ?? false,
            });
          }

          if (_notifications.isEmpty) {
            _notifications.addAll([
              {
                'docId': 'fallback_1',
                'title': 'Bus Delayed',
                'body': 'Bus 05 reported a 15-minute delay due to heavy traffic.',
                'time': '5 mins ago',
                'icon': Icons.warning_amber_rounded,
                'color': Colors.orange,
                'isRead': false,
              },
              {
                'docId': 'fallback_2',
                'title': 'Bus Started',
                'body': 'Bus 01 started its morning trip from Main Gate.',
                'time': '12 mins ago',
                'icon': Icons.play_circle_fill_rounded,
                'color': Colors.green,
                'isRead': false,
              },
            ]);
          }
        });
      }
    });
  }

  int get _unreadCount => _notifications.where((n) => !n['isRead']).length;

  void _markAsRead(int index) async {
    final docId = _notifications[index]['docId'];
    if (docId != null && !docId.toString().startsWith('fallback_')) {
      await FirebaseFirestore.instance.collection('notifications').doc(docId).update({
        'isRead': true,
      });
    }
  }

  void _markAllAsRead() async {
    final batch = FirebaseFirestore.instance.batch();
    final query = await FirebaseFirestore.instance.collection('notifications').where('isRead', isEqualTo: false).get();
    for (var doc in query.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All notifications marked as read')),
    );
  }

  void _deleteNotification(int index) async {
    final docId = _notifications[index]['docId'];
    final title = _notifications[index]['title'];
    if (docId != null && !docId.toString().startsWith('fallback_')) {
      await FirebaseFirestore.instance.collection('notifications').doc(docId).delete();
    }
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Deleted notification: $title')));
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Notifications'),
        centerTitle: true,
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
        actions: [
          if (_unreadCount > 0)
            IconButton(
              icon: const Icon(Icons.mark_chat_read_rounded),
              tooltip: 'Mark all as read',
              onPressed: _markAllAsRead,
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Status bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: const Color(0xFFF5F9FD),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: Color(0xFF1E3A8A),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'You have $_unreadCount unread notification${_unreadCount == 1 ? '' : 's'}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E3A8A),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            // Notification list items
            Expanded(
              child: _notifications.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.notifications_off_outlined,
                            size: 48,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'All caught up!',
                            style: TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(12.0),
                      itemCount: _notifications.length,
                      itemBuilder: (context, index) {
                        final n = _notifications[index];
                        final isRead = n['isRead'] as bool;
                        final color = n['color'] as Color;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          color: isRead
                              ? Colors.white
                              : const Color(0xFFF5F9FD),
                          shape: RoundedRectangleBorder(
                            side: BorderSide(
                              color: isRead
                                  ? Colors.grey[200]!
                                  : const Color(0xFF1E3A8A).withOpacity(0.15),
                              width: 1,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: InkWell(
                            onTap: () {
                              if (!isRead) _markAsRead(index);
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.all(14.0),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Alert icon
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: color.withOpacity(0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      n['icon'] as IconData,
                                      color: color,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 14),

                                  // Details body
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                n['title'] as String,
                                                style: TextStyle(
                                                  fontWeight: isRead
                                                      ? FontWeight.bold
                                                      : FontWeight.w800,
                                                  fontSize: 14,
                                                  color: Colors.black87,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            if (!isRead) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                width: 6,
                                                height: 6,
                                                decoration: const BoxDecoration(
                                                  color: Color(0xFF1E3A8A),
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          n['body'] as String,
                                          style: TextStyle(
                                            color: Colors.grey[800],
                                            fontSize: 12.5,
                                            height: 1.3,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          n['time'] as String,
                                          style: const TextStyle(
                                            color: Colors.grey,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),

                                  // Delete / Read button
                                  Column(
                                    children: [
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: Colors.grey,
                                          size: 20,
                                        ),
                                        onPressed: () =>
                                            _deleteNotification(index),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
