import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/delay_model.dart';
import '../repositories/delay_repository.dart';

class DriverDelayUpdateScreen extends StatefulWidget {
  const DriverDelayUpdateScreen({super.key});

  @override
  State<DriverDelayUpdateScreen> createState() => _DriverDelayUpdateScreenState();
}

class _DriverDelayUpdateScreenState extends State<DriverDelayUpdateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _remarksController = TextEditingController();

  String _driverName = 'Rajesh Kumar';
  String _assignedBus = 'Bus 01';
  String _routeName = 'Main Gate → College Block A';
  bool _isLoadingDriver = true;
  String? _busDocId;
  String? _routeDocId;
  String? _driverDocId;
  final DelayRepository _delayRepository = DelayRepository();

  final List<int> _durations = [5, 10, 15, 20, 30, 45, 60];
  int? _selectedDuration;
  String? _selectedReason;

  final List<String> _reasons = [
    'Traffic congestion',
    'Heavy weather / Rain',
    'Road blockage / construction',
    'Vehicle breakdown',
    'Tyre puncture',
    'Fueling halt',
    'Other reason',
  ];

  @override
  void initState() {
    super.initState();
    _loadDriverInfo();
  }

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _loadDriverInfo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance.collection('drivers').doc(user.uid).get();
        if (doc.exists && mounted) {
          final data = doc.data() ?? {};
          final driverName = data['name'] as String? ?? data['driverName'] as String? ?? 'Rajesh Kumar';
          final assignedBus = data['assignedBus'] as String? ?? data['busNumber'] as String? ?? data['bus'] as String? ?? 'Bus 01';
          final routeName = data['route'] as String? ?? data['routeName'] as String? ?? 'Main Gate → College Block A';

          // Resolve busId and routeId
          final busQuery = await FirebaseFirestore.instance
              .collection('buses')
              .where('busNumber', isEqualTo: assignedBus)
              .limit(1)
              .get();
          final busId = busQuery.docs.isNotEmpty ? busQuery.docs.first.id : 'unknown';

          final routeQuery = await FirebaseFirestore.instance
              .collection('routes')
              .where('routeName', isEqualTo: routeName)
              .limit(1)
              .get();
          final routeId = routeQuery.docs.isNotEmpty ? routeQuery.docs.first.id : 'unknown';

          setState(() {
            _driverName = driverName;
            _assignedBus = assignedBus;
            _routeName = routeName;
            _busDocId = busId;
            _routeDocId = routeId;
            _driverDocId = user.uid;
            _isLoadingDriver = false;
          });
        } else if (mounted) {
          setState(() => _isLoadingDriver = false);
        }
      } catch (_) {
        if (mounted) {
          setState(() => _isLoadingDriver = false);
        }
      }
    }
  }

  Future<void> _submitDelay() async {
    if (!_formKey.currentState!.validate() || _selectedDuration == null || _selectedReason == null) {
      return;
    }

    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final reasonText = _remarksController.text.trim().isNotEmpty
        ? '$_selectedReason (${_remarksController.text.trim()})'
        : _selectedReason!;

    try {
      // Prevent duplicate active delays using delay_reports collection
      final duplicates = await FirebaseFirestore.instance
          .collection('delay_reports')
          .where('busNumber', isEqualTo: _assignedBus)
          .where('status', isEqualTo: 'Active')
          .limit(1)
          .get();

      if (duplicates.docs.isNotEmpty) {
        scaffoldMessenger.showSnackBar(
          const SnackBar(
            content: Text('An active delay notification already exists for this bus.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final newDelay = DelayModel(
        delayId: '',
        busId: _busDocId ?? 'unknown',
        busNumber: _assignedBus,
        driverId: _driverDocId ?? user.uid,
        driverName: _driverName,
        routeId: _routeDocId ?? 'unknown',
        routeName: _routeName,
        delayMinutes: _selectedDuration!,
        reason: reasonText,
        status: 'Active',
        reportedAt: DateTime.now(),
        reportedBy: 'Driver',
      );

      await _delayRepository.add(newDelay);

      // Also create a notification document for global updates list compatibility
      await FirebaseFirestore.instance.collection('notifications').add({
        'title': 'Bus $_assignedBus Delayed',
        'body': 'Delayed by $_selectedDuration mins due to $reasonText.',
        'time': 'Just now',
        'isRead': false,
        'type': 'delay',
        'createdAt': FieldValue.serverTimestamp(),
      });

      scaffoldMessenger.showSnackBar(
        const SnackBar(
          content: Text('Delay reported successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      setState(() {
        _selectedDuration = null;
        _selectedReason = null;
        _remarksController.clear();
      });
    } on FirebaseException catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Firebase Error: ${e.message}'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Failed to submit. Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _resolveDelay(String notificationId) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    try {
      final doc = await FirebaseFirestore.instance.collection('delay_reports').doc(notificationId).get();
      if (doc.exists) {
        final delay = DelayModel.fromFirestore(doc);
        final updated = delay.copyWith(status: 'Cleared');
        await _delayRepository.update(updated);

        scaffoldMessenger.showSnackBar(
          const SnackBar(
            content: Text('Delay resolved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        // Fallback for delay_notifications direct resolution if needed
        await FirebaseFirestore.instance
            .collection('delay_notifications')
            .doc(notificationId)
            .update({'status': 'Resolved'});
        scaffoldMessenger.showSnackBar(
          const SnackBar(
            content: Text('Delay resolved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } on FirebaseException catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Firebase Error: ${e.message}'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (_) {
      scaffoldMessenger.showSnackBar(
        const SnackBar(
          content: Text('Failed to resolve delay. Try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingDriver) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Update Delay Status'),
        centerTitle: true,
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('delay_reports')
              .where('busNumber', isEqualTo: _assignedBus)
              .where('status', isEqualTo: 'Active')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text('Error loading delay details: ${snapshot.error}'));
            }

            final activeDelays = snapshot.data?.docs ?? [];
            final bool hasActiveDelay = activeDelays.isNotEmpty;

            if (hasActiveDelay) {
              final doc = activeDelays.first;
              final delayData = doc.data() as Map<String, dynamic>;
              final delayId = doc.id;
              final etaTime = delayData['reportedAt'] is Timestamp
                  ? (delayData['reportedAt'] as Timestamp)
                      .toDate()
                      .add(Duration(minutes: (delayData['delayMinutes'] as num).toInt()))
                  : null;
              final formattedEta = etaTime != null
                  ? '${etaTime.hour.toString().padLeft(2, '0')}:${etaTime.minute.toString().padLeft(2, '0')}'
                  : 'N/A';

              return Padding(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(color: Colors.orange[200]!),
                    ),
                    color: Colors.orange[50],
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.warning_amber_rounded, color: Colors.orange[800], size: 36),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  'Active Service Delay',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    color: Colors.orange[900],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 32),
                          _buildDetailLabelVal('Delayed Bus', _assignedBus),
                          const SizedBox(height: 10),
                          _buildDetailLabelVal('Duration', '${delayData['delayMinutes']} minutes'),
                          const SizedBox(height: 10),
                          _buildDetailLabelVal('Reason', delayData['reason']),
                          const SizedBox(height: 10),
                          _buildDetailLabelVal('Expected ETA', formattedEta),
                          const SizedBox(height: 30),
                          ElevatedButton.icon(
                            onPressed: () => _resolveDelay(delayId),
                            icon: const Icon(Icons.check_circle_rounded),
                            label: const Text(
                              'Resolve Delay (Resume Route)',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green[700],
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Banner Card
                    Card(
                      color: const Color(0xFFFFF9C4),
                      shape: RoundedRectangleBorder(
                        side: const BorderSide(color: Colors.amber, width: 0.5),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline_rounded, color: Colors.amberAccent, size: 36),
                            SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Service Status: On Time',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Submit a delay below if you encounter traffic, breakdowns, or road work.',
                                    style: TextStyle(fontSize: 12, color: Colors.black54),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Delay Form Card
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: Colors.grey[200]!),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Select Delay Duration',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<int>(
                              value: _selectedDuration,
                              decoration: InputDecoration(
                                hintText: 'Select Duration',
                                prefixIcon: const Icon(Icons.timer_outlined, color: Color(0xFF1565C0)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              items: _durations
                                  .map((d) => DropdownMenuItem(value: d, child: Text('$d mins')))
                                  .toList(),
                              onChanged: (val) => setState(() => _selectedDuration = val),
                              validator: (val) => val == null ? 'Select delay duration' : null,
                            ),
                            const SizedBox(height: 20),

                            const Text(
                              'Reason for Delay',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              value: _selectedReason,
                              decoration: InputDecoration(
                                hintText: 'Select Reason',
                                prefixIcon: const Icon(Icons.error_outline_rounded, color: Color(0xFF1565C0)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              items: _reasons
                                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                                  .toList(),
                              onChanged: (val) => setState(() => _selectedReason = val),
                              validator: (val) => val == null ? 'Select delay reason' : null,
                            ),
                            const SizedBox(height: 20),

                            const Text(
                              'Additional Remarks (Optional)',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _remarksController,
                              maxLines: 3,
                              decoration: InputDecoration(
                                hintText: 'Provide additional details...',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                contentPadding: const EdgeInsets.all(16),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),

                    // Submit Button
                    ElevatedButton.icon(
                      onPressed: _submitDelay,
                      icon: const Icon(Icons.send_rounded),
                      label: const Text(
                        'Submit Delay Update',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1565C0),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDetailLabelVal(String label, String val) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
        Text(val, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
      ],
    );
  }
}
