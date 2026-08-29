import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';

class DriverFuelEntryScreen extends StatefulWidget {
  const DriverFuelEntryScreen({super.key});

  @override
  State<DriverFuelEntryScreen> createState() => _DriverFuelEntryScreenState();
}

class _DriverFuelEntryScreenState extends State<DriverFuelEntryScreen> {
  final _formKey = GlobalKey<FormState>();

  final _odometerController = TextEditingController();
  final _litresController = TextEditingController();
  final _costController = TextEditingController();
  final _stationController = TextEditingController();
  final _dateController = TextEditingController();

  StreamSubscription? _logsSub;
  String _busNumber = 'Bus 01';
  String _driverName = 'Rajesh Kumar';

  // Real-time fuel entries synchronized from Firestore
  final List<Map<String, dynamic>> _todayEntries = [];

  @override
  void initState() {
    super.initState();
    // Default today's date formatted dynamically
    final now = DateTime.now();
    final List<String> months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    _dateController.text =
        '${now.day.toString().padLeft(2, '0')} ${months[now.month - 1]} ${now.year}';
    _loadDriverAndLogs();
  }

  void _loadDriverAndLogs() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.email != null) {
      final query = await FirebaseFirestore.instance
          .collection('drivers')
          .where('email', isEqualTo: user.email!.trim())
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        final driverData = query.docs.first.data();
        _busNumber = driverData['bus'] ?? 'Bus 01';
        _driverName = driverData['name'] ?? 'Driver';
      }

      // Sync realtime logs for this bus from fuel_entries
      _logsSub = FirebaseFirestore.instance
          .collection('fuel_entries')
          .where('busNumber', isEqualTo: _busNumber)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .listen((snapshot) {
        if (mounted) {
          setState(() {
            _todayEntries.clear();
            for (var doc in snapshot.docs) {
              final data = doc.data();
              _todayEntries.add({
                'odometer': '${data['odometerReading'] ?? data['odometer'] ?? "0"} km',
                'litres': '${data['fuelLitres'] ?? data['litres'] ?? "0"} L',
                'cost': '₹${data['fuelCost'] ?? data['cost'] ?? "0"}',
                'station': data['station'] ?? 'HP Petrol Pump',
                'date': data['date'] ?? 'Today',
              });
            }
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _logsSub?.cancel();
    _odometerController.dispose();
    _litresController.dispose();
    _costController.dispose();
    _stationController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _odometerController.clear();
    _litresController.clear();
    _costController.clear();
    _stationController.clear();
    final now = DateTime.now();
    final List<String> months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    _dateController.text =
        '${now.day.toString().padLeft(2, '0')} ${months[now.month - 1]} ${now.year}';
    setState(() {});
  }

  void _saveEntry() async {
    if (_formKey.currentState!.validate()) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final busQuery = await FirebaseFirestore.instance
          .collection('buses')
          .where('busNumber', isEqualTo: _busNumber)
          .limit(1)
          .get();
      final busId = busQuery.docs.isNotEmpty ? busQuery.docs.first.id : 'unknown';

      final odoVal = double.tryParse(_odometerController.text) ?? 0.0;
      final litresVal = double.tryParse(_litresController.text) ?? 0.0;
      final costVal = double.tryParse(_costController.text) ?? 0.0;

      final stationText = _stationController.text.trim().isEmpty
          ? 'HP Petrol Pump'
          : _stationController.text.trim();

      final newLog = {
        'busNumber': _busNumber,
        'driverName': _driverName,
        'odometer': _odometerController.text,
        'litres': _litresController.text,
        'cost': _costController.text,
        'station': stationText,
        'date': _dateController.text,
        'createdAt': FieldValue.serverTimestamp(),
      };

      // Double-write to fuelLogs
      await FirebaseFirestore.instance.collection('fuelLogs').add(newLog);

      // Double-write to fuel_entries
      await FirebaseFirestore.instance.collection('fuel_entries').add({
        'busId': busId,
        'busNumber': _busNumber,
        'driverId': user.uid,
        'driverName': _driverName,
        'fuelLitres': litresVal,
        'fuelCost': costVal,
        'odometerReading': odoVal,
        'station': stationText,
        'date': _dateController.text,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fuel entry saved successfully'),
          backgroundColor: Colors.green,
        ),
      );

      _resetForm();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Fuel Entry'),
        centerTitle: true,
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Form Card
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Log Fuel Fill-Up',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1565C0),
                          ),
                        ),
                        const Divider(height: 20),

                        // Odometer & Date
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Odometer (km)',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextFormField(
                                    controller: _odometerController,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      hintText: 'e.g. 12540',
                                      prefixIcon: const Icon(
                                        Icons.speed,
                                        color: Color(0xFF1565C0),
                                        size: 20,
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 12,
                                          ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    validator: (val) {
                                      if (val == null || val.isEmpty) return 'Required';
                                      final numVal = double.tryParse(val);
                                      if (numVal == null) return 'Must be a number';
                                      if (numVal <= 0) return 'Must be greater than 0';
                                      return null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Date',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextFormField(
                                    controller: _dateController,
                                    decoration: InputDecoration(
                                      hintText: 'dd mmm yyyy',
                                      prefixIcon: const Icon(
                                        Icons.calendar_today,
                                        color: Color(0xFF1565C0),
                                        size: 18,
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 12,
                                          ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    validator: (val) =>
                                        val == null || val.isEmpty
                                        ? 'Required'
                                        : null,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Litres & Cost
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Fuel Filled (Ltrs)',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextFormField(
                                    controller: _litresController,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      hintText: 'e.g. 45',
                                      prefixIcon: const Icon(
                                        Icons.opacity,
                                        color: Color(0xFF1565C0),
                                        size: 20,
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 12,
                                          ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    validator: (val) {
                                      if (val == null || val.isEmpty) return 'Required';
                                      final numVal = double.tryParse(val);
                                      if (numVal == null) return 'Must be a number';
                                      if (numVal <= 0) return 'Must be greater than 0';
                                      return null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Fuel Cost (₹)',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextFormField(
                                    controller: _costController,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      hintText: 'e.g. 3150',
                                      prefixIcon: const Icon(
                                        Icons.currency_rupee,
                                        color: Color(0xFF1565C0),
                                        size: 20,
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 12,
                                          ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    validator: (val) {
                                      if (val == null || val.isEmpty) return 'Required';
                                      final numVal = double.tryParse(val);
                                      if (numVal == null) return 'Must be a number';
                                      if (numVal <= 0) return 'Must be greater than 0';
                                      return null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Fuel Station
                        const Text(
                          'Fuel Station',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _stationController,
                          decoration: InputDecoration(
                            hintText: 'e.g. HP Petrol Pump, Main Road',
                            prefixIcon: const Icon(
                              Icons.local_gas_station_rounded,
                              color: Color(0xFF1565C0),
                              size: 20,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Form Actions
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _resetForm,
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: const Text(
                                  'Reset',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _saveEntry,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF1565C0),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: const Text(
                                  'Save Entry',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Today's Entries Title
              Text(
                "Today's Fuel Entries",
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              // Entries List
              _todayEntries.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20.0),
                        child: Text(
                          'No fuel entries logged today',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _todayEntries.length,
                      itemBuilder: (context, index) {
                        final item = _todayEntries[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1565C0).withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.local_gas_station_rounded,
                                color: Color(0xFF1565C0),
                              ),
                            ),
                            title: Text(
                              item['station']!,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              'Odo: ${item['odometer']} | ${item['date']}',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 13,
                              ),
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  item['cost']!,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: Colors.green,
                                  ),
                                ),
                                Text(
                                  item['litres']!,
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
