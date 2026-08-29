/// Profile Screen — displays and allows editing of the user's profile.
/// [role] parameter customizes displayed fields (Student / Driver / Admin).

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  /// 'Student', 'Driver', or 'Administrator'
  final String role;

  const ProfileScreen({super.key, required this.role});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isEditing = false;

  // controllers initialized empty, populated from Firestore
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _idController = TextEditingController();
  String? _docId;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  void _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.email != null) {
      final String collection = widget.role == 'Driver'
          ? 'drivers'
          : widget.role == 'Administrator'
              ? 'admins'
              : 'students';

      final query = await FirebaseFirestore.instance
          .collection(collection)
          .where('email', isEqualTo: user.email!.trim())
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        final doc = query.docs.first;
        _docId = doc.id;
        final data = doc.data();
        if (mounted) {
          setState(() {
            _nameController.text = data['name'] ?? '';
            _emailController.text = data['email'] ?? user.email!;
            _phoneController.text = data['phone'] ?? '';
            _idController.text = data['id'] ?? 'USR-000';
          });
        }
      }
    }
  }

  void _saveProfile() async {
    if (_docId != null) {
      final String collection = widget.role == 'Driver'
          ? 'drivers'
          : widget.role == 'Administrator'
              ? 'admins'
              : 'students';

      await FirebaseFirestore.instance.collection(collection).doc(_docId).update({
        'name': _nameController.text,
        'phone': _phoneController.text,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved successfully')),
      );
    }
  }

  Color get _roleColor {
    switch (widget.role) {
      case 'Driver':
        return Colors.green;
      case 'Administrator':
        return Colors.deepOrange;
      default:
        return Colors.blue;
    }
  }

  IconData get _roleIcon {
    switch (widget.role) {
      case 'Driver':
        return Icons.drive_eta_rounded;
      case 'Administrator':
        return Icons.admin_panel_settings_rounded;
      default:
        return Icons.school_rounded;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _idController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        centerTitle: true,
        backgroundColor: _roleColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(_isEditing ? Icons.save_rounded : Icons.edit_rounded),
            onPressed: () {
              if (_isEditing) {
                _saveProfile();
              }
              setState(() => _isEditing = !_isEditing);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // ── Avatar Section ──────────────────────────────────────
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 54,
                    backgroundColor: _roleColor.withOpacity(0.15),
                    child: Icon(_roleIcon, size: 56, color: _roleColor),
                  ),
                  if (_isEditing)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: _roleColor,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt_rounded,
                            color: Colors.white, size: 18),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Role badge
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: _roleColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                widget.role,
                style: TextStyle(
                  color: _roleColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 28),

            // ── Profile Fields ──────────────────────────────────────
            _profileCard(context, colorScheme),

            const SizedBox(height: 24),

            // ── Change Password ─────────────────────────────────────
            _changePasswordSection(context, colorScheme),

            const SizedBox(height: 24),

            // ── Danger Zone ─────────────────────────────────────────
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.red.withOpacity(0.3))),
              child: ListTile(
                leading: const Icon(Icons.logout_rounded, color: Colors.red),
                title: const Text('Logout',
                    style: TextStyle(color: Colors.red)),
                trailing: const Icon(Icons.chevron_right_rounded,
                    color: Colors.red),
                onTap: () => _confirmLogout(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Logout', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text(
          'Are you sure you want to log out from your profile?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogContext); // Close dialog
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

  Widget _profileCard(BuildContext context, ColorScheme colorScheme) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Personal Information',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: _roleColor,
                    )),
            const SizedBox(height: 16),
            _buildField('Full Name', Icons.person_rounded, _nameController),
            const SizedBox(height: 12),
            _buildField('Email', Icons.email_outlined, _emailController,
                type: TextInputType.emailAddress),
            const SizedBox(height: 12),
            _buildField(
                'Phone Number', Icons.phone_rounded, _phoneController,
                type: TextInputType.phone),
            const SizedBox(height: 12),
            _buildField(
              widget.role == 'Driver'
                  ? 'Driver ID'
                  : widget.role == 'Administrator'
                      ? 'Admin ID'
                      : 'Student ID',
              Icons.badge_rounded,
              _idController,
              readOnly: true, // ID is always read-only
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(
    String label,
    IconData icon,
    TextEditingController controller, {
    TextInputType type = TextInputType.text,
    bool readOnly = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return TextField(
      controller: controller,
      enabled: _isEditing && !readOnly,
      keyboardType: type,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: _roleColor),
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withOpacity(0.3),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide:
              BorderSide(color: colorScheme.outline.withOpacity(0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: _roleColor, width: 2),
        ),
      ),
    );
  }

  Widget _changePasswordSection(
      BuildContext context, ColorScheme colorScheme) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: Icon(Icons.lock_reset_rounded, color: _roleColor),
        title: const Text('Change Password'),
        subtitle: const Text('Update your account password'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Change Password'),
            content:
                const Text('Password change form — coming soon with backend.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
