import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DriverProfileScreen extends StatefulWidget {
  const DriverProfileScreen({super.key});

  @override
  State<DriverProfileScreen> createState() => _DriverProfileScreenState();
}

class _DriverProfileScreenState extends State<DriverProfileScreen> {
  bool _isEditing = false;
  final _formKey = GlobalKey<FormState>();

  // Profile fields state
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _licenseController;
  late TextEditingController _expiryController;
  late TextEditingController _experienceController;

  String _driverId = 'Loading...';
  String _assignedBus = 'Loading...';
  String _assignedRoute = 'Loading...';
  String? _docId;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _emailController = TextEditingController();
    _licenseController = TextEditingController();
    _expiryController = TextEditingController();
    _experienceController = TextEditingController();
    _loadDriverProfile();
  }

  StreamSubscription? _profileSub;
  StreamSubscription? _emailFallbackSub;

  void _loadDriverProfile() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _profileSub = FirebaseFirestore.instance
          .collection('drivers')
          .doc(user.uid)
          .snapshots()
          .listen((docSnapshot) {
        if (docSnapshot.exists) {
          _updateProfileData(docSnapshot);
        } else if (user.email != null) {
          _emailFallbackSub?.cancel();
          _emailFallbackSub = FirebaseFirestore.instance
              .collection('drivers')
              .where('email', isEqualTo: user.email!.trim())
              .limit(1)
              .snapshots()
              .listen((querySnapshot) {
            if (querySnapshot.docs.isNotEmpty) {
              _updateProfileData(querySnapshot.docs.first);
            }
          });
        }
      });
    }
  }

  void _updateProfileData(DocumentSnapshot doc) {
    _docId = doc.id;
    final data = doc.data() as Map<String, dynamic>? ?? {};
    if (mounted && !_isEditing) {
      setState(() {
        _driverId = data['id']?.toString() ?? data['driverId']?.toString() ?? 'DRV-000';
        _assignedBus = data['assignedBus']?.toString() ?? data['bus']?.toString() ?? 'Unassigned';
        _assignedRoute = data['assignedRoute']?.toString() ?? data['route']?.toString() ?? 'Unassigned';
        _nameController.text = data['name']?.toString() ?? '';
        _phoneController.text = data['phone']?.toString() ?? '';
        _emailController.text = data['email']?.toString() ?? '';
        _licenseController.text = data['license']?.toString() ?? data['licenseNumber']?.toString() ?? '';
        _expiryController.text = data['expiry']?.toString() ?? '12 Jan 2035';
        _experienceController.text = data['experience']?.toString() ?? '';
      });
    }
  }

  @override
  void dispose() {
    _profileSub?.cancel();
    _emailFallbackSub?.cancel();
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _licenseController.dispose();
    _expiryController.dispose();
    _experienceController.dispose();
    super.dispose();
  }

  void _saveProfile() async {
    if (_formKey.currentState!.validate()) {
      if (_docId != null) {
        await FirebaseFirestore.instance.collection('drivers').doc(_docId).update({
          'name': _nameController.text,
          'phone': _phoneController.text,
          'license': _licenseController.text,
          'expiry': _expiryController.text,
          'experience': _experienceController.text,
        });
      }
      setState(() {
        _isEditing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Driver Profile'),
        centerTitle: true,
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(_isEditing ? Icons.save_rounded : Icons.edit_rounded),
            onPressed: () {
              if (_isEditing) {
                _saveProfile();
              } else {
                setState(() {
                  _isEditing = true;
                });
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Avatar Photo Placeholder & Role Badge
                Center(
                  child: Column(
                    children: [
                      Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          CircleAvatar(
                            radius: 54,
                            backgroundColor: const Color(
                              0xFF1565C0,
                            ).withOpacity(0.12),
                            child: const Icon(
                              Icons.drive_eta_rounded,
                              size: 56,
                              color: Color(0xFF1565C0),
                            ),
                          ),
                          if (_isEditing)
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Color(0xFF1565C0),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.camera_alt,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _nameController.text,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1565C0).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'ID: $_driverId',
                          style: const TextStyle(
                            color: Color(0xFF1565C0),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Employment Details Card (Read-Only)
                Card(
                  color: const Color(0xFFF5F9FD),
                  shape: RoundedRectangleBorder(
                    side: BorderSide(
                      color: const Color(0xFF1565C0).withOpacity(0.1),
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ASSIGNMENT DETAILS',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                          ),
                        ),
                        const Divider(height: 16),
                        _buildReadOnlyRow(
                          Icons.directions_bus_rounded,
                          'Bus Number',
                          _assignedBus,
                        ),
                        const SizedBox(height: 12),
                        _buildReadOnlyRow(Icons.route, 'Route', _assignedRoute),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Editable Fields Info Card
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'CONTACT & LICENSE INFORMATION',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                          ),
                        ),
                        const Divider(height: 16),

                        // Name Field (Editable)
                        _buildTextField(
                          'Full Name',
                          _nameController,
                          Icons.person_outline,
                          enabled: _isEditing,
                        ),
                        const SizedBox(height: 16),

                        // Phone Field (Editable)
                        _buildTextField(
                          'Phone Number',
                          _phoneController,
                          Icons.phone_android_rounded,
                          enabled: _isEditing,
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 16),

                        // Email Field (Editable)
                        _buildTextField(
                          'Email ID',
                          _emailController,
                          Icons.email_outlined,
                          enabled: _isEditing,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 16),

                        // License Number (Editable)
                        _buildTextField(
                          'Driving License',
                          _licenseController,
                          Icons.badge_outlined,
                          enabled: _isEditing,
                        ),
                        const SizedBox(height: 16),

                        // Expiry Date (Editable)
                        _buildTextField(
                          'License Expiry',
                          _expiryController,
                          Icons.date_range_rounded,
                          enabled: _isEditing,
                        ),
                        const SizedBox(height: 16),

                        // Experience (Editable)
                        _buildTextField(
                          'Years of Experience',
                          _experienceController,
                          Icons.work_outline_rounded,
                          enabled: _isEditing,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Save button if editing
                if (_isEditing)
                  ElevatedButton(
                    onPressed: _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1565C0),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Save Profile Details',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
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

  Widget _buildReadOnlyRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF1565C0), size: 20),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller,
    IconData icon, {
    bool enabled = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      style: TextStyle(
        color: enabled ? Colors.black87 : Colors.grey[700],
        fontWeight: enabled ? FontWeight.w500 : FontWeight.normal,
      ),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF1565C0), size: 20),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
      ),
      validator: (val) =>
          val == null || val.trim().isEmpty ? '$label is required' : null,
    );
  }
}
