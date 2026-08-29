import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import '../models/user_model.dart';
import '../repositories/user_repository.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  String _searchQuery = '';
  StreamSubscription? _usersSub;

  final List<Map<String, dynamic>> _firestoreStudents = [];
  final List<Map<String, dynamic>> _firestoreDrivers = [];
  final List<Map<String, dynamic>> _firestoreAdmins = [];

  // Unified list of users loaded dynamically from Firestore
  final List<Map<String, dynamic>> _users = [];
  final UserRepository _userRepository = UserRepository();
  bool _isLoading = false;

  void _syncUsers() {
    if (!mounted) return;
    setState(() {
      _users.clear();
      _users.addAll(_firestoreStudents);
      _users.addAll(_firestoreDrivers);
      _users.addAll(_firestoreAdmins);
    });
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    _usersSub = _userRepository.streamUsers().listen((usersList) {
      _firestoreStudents.clear();
      _firestoreDrivers.clear();
      _firestoreAdmins.clear();

      for (var user in usersList) {
        final data = user.toFirestore();
        data['docId'] = user.uid;
        data['collection'] = 'users';
        data['id'] = user.uid.length > 8 ? user.uid.substring(0, 8) : user.uid; // compatibility display ID
        
        if (user.role.toLowerCase() == 'driver') {
          _firestoreDrivers.add(data);
        } else if (user.role.toLowerCase() == 'admin' || user.role.toLowerCase() == 'administrator') {
          _firestoreAdmins.add(data);
        } else {
          _firestoreStudents.add(data);
        }
      }
      _syncUsers();
    });
  }

  @override
  void dispose() {
    _usersSub?.cancel();
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _getFilteredUsers(String role) {
    List<Map<String, dynamic>> roleUsers = _users
        .where((u) => u['role'] == role)
        .toList();
    if (_searchQuery.isEmpty) return roleUsers;
    return roleUsers.where((u) {
      final q = _searchQuery.toLowerCase();
      return (u['name'] as String).toLowerCase().contains(q) ||
          (u['email'] as String).toLowerCase().contains(q) ||
          (u['id'] as String).toLowerCase().contains(q);
    }).toList();
  }

  void _toggleUserStatus(int originalIndex) async {
    final user = _users[originalIndex];
    final docId = user['docId'] ?? user['uid'];
    if (docId != null && user['role']?.toString().toLowerCase() != 'admin' && user['role']?.toString().toLowerCase() != 'administrator') {
      final currentIsActive = user['status'] == 'Active';
      final newStatus = currentIsActive ? 'Inactive' : 'Active';

      setState(() => _isLoading = true);

      try {
        final updatedUser = UserModel(
          uid: docId,
          name: user['name'] as String? ?? '',
          email: user['email'] as String? ?? '',
          phone: user['phone'] as String? ?? '',
          role: user['role'] as String? ?? 'Student',
          status: newStatus,
        );

        await _userRepository.updateUser(updatedUser);

        // Respective collection sync
        final role = user['role']?.toString().toLowerCase();
        final collection = role == 'driver' ? 'drivers' : 'students';
        await FirebaseFirestore.instance.collection(collection).doc(docId).update({
          'isActive': !currentIsActive,
          'status': newStatus,
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('User ${user['name']} status updated to $newStatus'),
            backgroundColor: Colors.green,
          ),
        );
      } on FirebaseException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.message}'),
            backgroundColor: Colors.red,
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  void _resetPassword(String email) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Reset Password'),
        content: Text(
          'Are you sure you want to send a password reset link to $email?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Password reset email sent to $email',
                    ),
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Failed to send reset link: ${e.toString()}'),
                    backgroundColor: Colors.red[800],
                  ),
                );
              }
            },
            child: const Text('Reset Password'),
          ),
        ],
      ),
    );
  }

  void _showEditUserDialog(int originalIndex, Map<String, dynamic> user) {
    final nameCtrl = TextEditingController(text: user['name']);
    final emailCtrl = TextEditingController(text: user['email']);
    final phoneCtrl = TextEditingController(text: user['phone']);
    String role = user['role'];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Edit User Details',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: Icon(Icons.email),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone',
                    prefixIcon: Icon(Icons.phone),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: role,
                  decoration: const InputDecoration(
                    labelText: 'System Role',
                    prefixIcon: Icon(Icons.security),
                  ),
                  items: ['Student', 'Driver', 'Admin']
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (val) => setDialogState(() => role = val!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final uName = nameCtrl.text.trim();
                final uEmail = emailCtrl.text.trim().toLowerCase();
                final uPhone = phoneCtrl.text.trim();

                if (uName.isEmpty || uEmail.isEmpty || uPhone.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('All fields are required.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                if (!uEmail.contains('@')) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Invalid email format.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                if (uPhone.replaceAll(' ', '').length < 8) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Invalid phone number format.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                final docId = user['docId'] ?? user['uid'];
                if (docId != null) {
                  Navigator.pop(context);
                  setState(() => _isLoading = true);

                  try {
                    final updatedUser = UserModel(
                      uid: docId,
                      name: uName,
                      email: uEmail,
                      phone: uPhone,
                      role: role,
                      status: user['status'] as String? ?? 'Active',
                    );

                    await _userRepository.updateUser(updatedUser);

                    final oldRole = user['role']?.toString().toLowerCase();
                    final newRole = role.toLowerCase();
                    final oldColl = oldRole == 'driver' ? 'drivers' : oldRole == 'admin' ? 'admins' : 'students';
                    final newColl = newRole == 'driver' ? 'drivers' : newRole == 'admin' ? 'admins' : 'students';

                    if (oldColl != newColl) {
                      await FirebaseFirestore.instance.collection(oldColl).doc(docId).delete();
                    }

                    await FirebaseFirestore.instance.collection(newColl).doc(docId).set({
                      'uid': docId,
                      'id': user['id'] ?? (newRole == 'driver' ? 'DRV-$docId' : 'STU-$docId'),
                      'name': uName,
                      'email': uEmail,
                      'phone': uPhone,
                      'role': role,
                      'isActive': user['status'] == 'Active',
                      'status': user['status'] as String? ?? 'Active',
                      if (newRole == 'driver') ...{
                        'license': user['license'] ?? 'Unassigned',
                        'bus': user['bus'] ?? 'Unassigned',
                        'route': user['route'] ?? 'Unassigned',
                        'experience': user['experience'] ?? 'Unassigned',
                      }
                    }, SetOptions(merge: true));

                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('User profile details updated successfully'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  } on FirebaseException catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error: ${e.message}'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  } catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error: ${e.toString()}'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  } finally {
                    if (mounted) {
                      setState(() => _isLoading = false);
                    }
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddUserDialog() {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String role = 'Student';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Register New User',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: Icon(Icons.email),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number',
                    prefixIcon: Icon(Icons.phone),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: role,
                  decoration: const InputDecoration(
                    labelText: 'System Role',
                    prefixIcon: Icon(Icons.security),
                  ),
                  items: ['Student', 'Driver', 'Admin']
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (val) => setDialogState(() => role = val!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final uName = nameCtrl.text.trim();
                final uEmail = emailCtrl.text.trim().toLowerCase();
                final uPhone = phoneCtrl.text.trim();

                if (uName.isEmpty || uEmail.isEmpty || uPhone.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('All fields are required.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                if (!uEmail.contains('@')) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Invalid email format.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                if (uPhone.replaceAll(' ', '').length < 8) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Invalid phone number format.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                Navigator.pop(context);
                setState(() => _isLoading = true);

                try {
                  final docRef = FirebaseFirestore.instance.collection('users').doc();
                  final uid = docRef.id;

                  final newUser = UserModel(
                    uid: uid,
                    name: uName,
                    email: uEmail,
                    phone: uPhone,
                    role: role,
                    status: 'Active',
                    createdAt: DateTime.now(),
                  );

                  await _userRepository.addUser(newUser);

                  final collection = role == 'Driver' ? 'drivers' : role == 'Admin' ? 'admins' : 'students';
                  await FirebaseFirestore.instance.collection(collection).doc(uid).set({
                    'uid': uid,
                    'id': role == 'Driver' ? 'DRV-${100 + _users.length}' : role == 'Admin' ? 'ADM-${100 + _users.length}' : 'STU-${100 + _users.length}',
                    'name': uName,
                    'email': uEmail,
                    'phone': uPhone,
                    'isActive': true,
                    'status': 'Active',
                    if (role == 'Student') 'route': 'Unassigned',
                    if (role == 'Driver') ...{
                      'bus': 'Unassigned',
                      'route': 'Unassigned',
                      'experience': 'Unassigned',
                      'license': 'Unassigned',
                    }
                  });

                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('User $uName registered successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } on FirebaseException catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: ${e.message}'),
                      backgroundColor: Colors.red,
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: ${e.toString()}'),
                      backgroundColor: Colors.red,
                    ),
                  );
                } finally {
                  if (mounted) {
                    setState(() => _isLoading = false);
                  }
                }
              },
              child: const Text('Register'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('User Management'),
        centerTitle: true,
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Students'),
            Tab(text: 'Drivers'),
            Tab(text: 'Admins'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddUserDialog,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text(
          'Add User',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // Search Bar
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: SearchBar(
                    controller: _searchController,
                    hintText: 'Search users by name, email, ID...',
                    leading: const Icon(Icons.search, color: Color(0xFF1E3A8A)),
                    trailing: [
                      if (_searchQuery.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        ),
                    ],
                    onChanged: (val) => setState(() => _searchQuery = val),
                    elevation: const WidgetStatePropertyAll(1),
                    padding: const WidgetStatePropertyAll(
                      EdgeInsets.symmetric(horizontal: 16),
                    ),
                  ),
                ),

                // Tab Views
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildUserListTab('Student'),
                      _buildUserListTab('Driver'),
                      _buildUserListTab('Admin'),
                    ],
                  ),
                ),
              ],
            ),
            if (_isLoading)
              Container(
                color: Colors.black26,
                child: const Center(
                  child: CircularProgressIndicator(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserListTab(String role) {
    final filteredUsers = _getFilteredUsers(role);

    if (filteredUsers.isEmpty) {
      return const Center(
        child: Text('No users found', style: TextStyle(color: Colors.grey)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      itemCount: filteredUsers.length,
      itemBuilder: (context, index) {
        final user = filteredUsers[index];
        final originalIndex = _users.indexOf(user);
        final bool isActive = user['status'] == 'Active';

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: const Color(0xFF1E3A8A).withOpacity(0.1),
                      child: Text(
                        user['name'][0],
                        style: const TextStyle(
                          color: Color(0xFF1E3A8A),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user['name'] as String,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            'ID: ${user['id']} • Role: ${user['role']}',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isActive
                            ? Colors.green.withOpacity(0.12)
                            : Colors.red.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        user['status'] as String,
                        style: TextStyle(
                          color: isActive ? Colors.green : Colors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),

                // Email & Phone
                Row(
                  children: [
                    const Icon(
                      Icons.email_outlined,
                      size: 16,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      user['email'] as String,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.phone_android_rounded,
                      size: 16,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      user['phone'] as String,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 20),
                // Management Actions Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.lock_reset_rounded),
                      color: const Color(0xFF1E3A8A),
                      tooltip: 'Reset Password',
                      onPressed: () => _resetPassword(user['name'] as String),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      color: const Color(0xFF1E3A8A),
                      tooltip: 'Edit User Profile',
                      onPressed: () => _showEditUserDialog(originalIndex, user),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: Icon(
                        isActive
                            ? Icons.block_flipped
                            : Icons.check_circle_outline_rounded,
                      ),
                      color: isActive ? Colors.red[800] : Colors.green[800],
                      tooltip: isActive ? 'Deactivate User' : 'Activate User',
                      onPressed: () => _toggleUserStatus(originalIndex),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
