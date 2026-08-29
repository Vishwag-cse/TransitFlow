/// Fuel Screen — used by drivers to log fuel entries.
/// Admin view (isAdmin: true) shows all fuel reports and totals.

import 'package:flutter/material.dart';

class FuelScreen extends StatefulWidget {
  final bool isAdmin;

  const FuelScreen({super.key, this.isAdmin = false});

  @override
  State<FuelScreen> createState() => _FuelScreenState();
}

class _FuelScreenState extends State<FuelScreen> {
  final _formKey = GlobalKey<FormState>();
  final _litresController = TextEditingController();
  final _costController = TextEditingController();
  final _odometreController = TextEditingController();
  String? _selectedBus;
  String? _selectedFuelType;

  final List<String> _buses = ['Bus 01', 'Bus 02', 'Bus 03', 'Bus 04', 'Bus 05'];
  final List<String> _fuelTypes = ['Diesel', 'Petrol', 'CNG', 'Electric'];

  // Dummy fuel log entries
  final List<Map<String, dynamic>> _fuelLogs = [
    {
      'bus': 'Bus 01',
      'driver': 'Rajesh Kumar',
      'litres': '45',
      'cost': '₹3,150',
      'fuelType': 'Diesel',
      'date': '22 Jul 2026',
      'odometer': '12,540 km',
    },
    {
      'bus': 'Bus 03',
      'driver': 'Arjun Das',
      'litres': '50',
      'cost': '₹3,500',
      'fuelType': 'Diesel',
      'date': '21 Jul 2026',
      'odometer': '9,820 km',
    },
    {
      'bus': 'Bus 02',
      'driver': 'Suresh Babu',
      'litres': '38',
      'cost': '₹2,660',
      'fuelType': 'Diesel',
      'date': '20 Jul 2026',
      'odometer': '15,110 km',
    },
  ];

  @override
  void dispose() {
    _litresController.dispose();
    _costController.dispose();
    _odometreController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isAdmin ? 'Fuel Reports' : 'Fuel Entry'),
        centerTitle: true,
        backgroundColor: Colors.brown,
        foregroundColor: Colors.white,
      ),
      body: widget.isAdmin
          ? _buildAdminReports(context)
          : _buildDriverFuelForm(context),
    );
  }

  // ── Driver: fuel entry form ─────────────────────────────────────────
  Widget _buildDriverFuelForm(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.brown.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.local_gas_station_rounded, color: Colors.brown),
                  SizedBox(width: 12),
                  Text(
                    'Log your fuel refill',
                    style: TextStyle(
                        color: Colors.brown, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Bus selector
            _buildLabel('Select Bus'),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _selectedBus,
              hint: const Text('Choose your bus'),
              items: _buses
                  .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                  .toList(),
              onChanged: (val) => setState(() => _selectedBus = val),
              validator: (val) => val == null ? 'Please select a bus' : null,
              decoration: _dropdownDecoration(colorScheme),
            ),
            const SizedBox(height: 16),

            // Fuel type
            _buildLabel('Fuel Type'),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _selectedFuelType,
              hint: const Text('Select fuel type'),
              items: _fuelTypes
                  .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                  .toList(),
              onChanged: (val) => setState(() => _selectedFuelType = val),
              validator: (val) =>
                  val == null ? 'Please select fuel type' : null,
              decoration: _dropdownDecoration(colorScheme),
            ),
            const SizedBox(height: 16),

            // Litres
            _buildLabel('Litres Filled'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _litresController,
              keyboardType: TextInputType.number,
              decoration: _inputDecoration(
                  colorScheme, 'e.g. 45', Icons.water_drop_rounded),
              validator: (val) =>
                  (val == null || val.isEmpty) ? 'Enter litres' : null,
            ),
            const SizedBox(height: 16),

            // Cost
            _buildLabel('Total Cost (₹)'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _costController,
              keyboardType: TextInputType.number,
              decoration: _inputDecoration(
                  colorScheme, 'e.g. 3150', Icons.currency_rupee_rounded),
              validator: (val) =>
                  (val == null || val.isEmpty) ? 'Enter cost' : null,
            ),
            const SizedBox(height: 16),

            // Odometer
            _buildLabel('Odometer Reading (km)'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _odometreController,
              keyboardType: TextInputType.number,
              decoration: _inputDecoration(
                  colorScheme, 'e.g. 12540', Icons.speed_rounded),
              validator: (val) =>
                  (val == null || val.isEmpty) ? 'Enter odometer reading' : null,
            ),
            const SizedBox(height: 32),

            // Submit button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                onPressed: _submitFuelEntry,
                icon: const Icon(Icons.save_rounded),
                label: const Text('Save Fuel Entry',
                    style: TextStyle(fontSize: 16)),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.brown,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Admin: fuel reports list ────────────────────────────────────────
  Widget _buildAdminReports(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final totalLitres = _fuelLogs.fold<double>(
        0, (sum, log) => sum + double.parse(log['litres'] as String));

    return Column(
      children: [
        // Summary banner
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Colors.brown, Color(0xFF3E2723)],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _statBlock('Total Logs', '${_fuelLogs.length}', Colors.white),
              _statBlock(
                  'Total Litres', '${totalLitres.toInt()} L', Colors.white),
              _statBlock('This Month', '₹9,310', Colors.white),
            ],
          ),
        ),

        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _fuelLogs.length,
            itemBuilder: (context, i) =>
                _buildLogCard(_fuelLogs[i], colorScheme),
          ),
        ),
      ],
    );
  }

  Widget _buildLogCard(Map<String, dynamic> log, ColorScheme colorScheme) {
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
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.brown.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.local_gas_station_rounded,
                      color: Colors.brown, size: 20),
                ),
                const SizedBox(width: 10),
                Text(log['bus'] as String,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const Spacer(),
                Text(log['date'] as String,
                    style: TextStyle(
                        fontSize: 12, color: colorScheme.onSurfaceVariant)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _logDetail(Icons.person_rounded, log['driver'] as String,
                    colorScheme),
                const SizedBox(width: 16),
                _logDetail(Icons.water_drop_rounded,
                    '${log['litres']} L', colorScheme),
                const SizedBox(width: 16),
                _logDetail(Icons.currency_rupee_rounded,
                    log['cost'] as String, colorScheme),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _logDetail(IconData icon, String text, ColorScheme colorScheme) {
    return Row(
      children: [
        Icon(icon, size: 14, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(text,
            style: TextStyle(
                fontSize: 12, color: colorScheme.onSurfaceVariant)),
      ],
    );
  }

  Widget _statBlock(String label, String value, Color color) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 18)),
        const SizedBox(height: 4),
        Text(label,
            style: TextStyle(color: color.withOpacity(0.8), fontSize: 12)),
      ],
    );
  }

  Widget _buildLabel(String text) => Text(text,
      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14));

  InputDecoration _inputDecoration(
      ColorScheme colorScheme, String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: colorScheme.primary),
      filled: true,
      fillColor: colorScheme.surfaceContainerHighest.withOpacity(0.4),
      border:
          OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }

  InputDecoration _dropdownDecoration(ColorScheme colorScheme) {
    return InputDecoration(
      filled: true,
      fillColor: colorScheme.surfaceContainerHighest.withOpacity(0.4),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }

  void _submitFuelEntry() {
    if (_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fuel entry saved successfully')),
      );
      Navigator.pop(context);
    }
  }
}
