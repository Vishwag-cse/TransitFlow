import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';

class ManageStudentsScreen extends StatefulWidget {
  const ManageStudentsScreen({super.key});

  @override
  State<ManageStudentsScreen> createState() => _ManageStudentsScreenState();
}

class _ManageStudentsScreenState extends State<ManageStudentsScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  StreamSubscription? _studentsSub;

  // Real-time student data synchronized from Firestore
  final List<Map<String, dynamic>> _students = [];

  @override
  void initState() {
    super.initState();
    _studentsSub = FirebaseFirestore.instance
        .collection('students')
        .snapshots()
        .listen((snapshot) {
      if (snapshot.docs.isEmpty) {
        // Seed initial students if database is empty
        final initial = [
          {'id': 'STU-2024-001', 'name': 'Vishwa Kumar', 'department': 'CSE', 'year': '3rd Year', 'phone': '+91 98765 43210', 'route': 'Main Gate → College Block A', 'email': 'vishwa@example.com', 'isActive': true},
          {'id': 'STU-2024-002', 'name': 'Priya R', 'department': 'ECE', 'year': '2nd Year', 'phone': '+91 98765 43211', 'route': 'Railway Station → Hostel', 'email': 'priya@example.com', 'isActive': true},
          {'id': 'STU-2024-003', 'name': 'Vivek M', 'department': 'MECH', 'year': '4th Year', 'phone': '+91 98765 43212', 'route': 'City Centre → Campus', 'email': 'vivek@example.com', 'isActive': true},
          {'id': 'STU-2024-004', 'name': 'Lakshmi N', 'department': 'CSE', 'year': '1st Year', 'phone': '+91 98765 43213', 'route': 'North Block → Library', 'email': 'lakshmi@example.com', 'isActive': true},
          {'id': 'STU-2024-005', 'name': 'Arun Sharma', 'department': 'EEE', 'year': '3rd Year', 'phone': '+91 98765 43214', 'route': 'East Gate → Canteen', 'email': 'arun@example.com', 'isActive': true},
        ];
        for (var s in initial) {
          FirebaseFirestore.instance.collection('students').add(s);
        }
      }
      if (mounted) {
        setState(() {
          _students.clear();
          for (var doc in snapshot.docs) {
            final data = doc.data();
            data['docId'] = doc.id;
            _students.add(data);
          }
        });
      }
    });
  }



  final List<String> _availableRoutes = [
    'Main Gate → College Block A',
    'Railway Station → Hostel',
    'City Centre → Campus',
    'North Block → Library',
    'East Gate → Canteen',
    'Unassigned',
  ];

  List<Map<String, dynamic>> get _filtered {
    if (_searchQuery.isEmpty) return _students;
    return _students.where((s) {
      final q = _searchQuery.toLowerCase();
      final name = s['name']?.toString().toLowerCase() ?? '';
      final id = s['id']?.toString().toLowerCase() ?? '';
      final dept = s['department']?.toString().toLowerCase() ?? '';
      return name.contains(q) || id.contains(q) || dept.contains(q);
    }).toList();
  }

  @override
  void dispose() {
    _studentsSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _showAddStudentDialog() {
    final nameCtrl = TextEditingController();
    final deptCtrl = TextEditingController();
    final yearCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String route = 'Unassigned';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Add New Student',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Student Name',
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: deptCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Department (e.g. CSE)',
                    prefixIcon: Icon(Icons.school),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: yearCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Year of Study (e.g. 3rd Year)',
                    prefixIcon: Icon(Icons.calendar_month),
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
                  value: route,
                  decoration: const InputDecoration(
                    labelText: 'Assign Route',
                    prefixIcon: Icon(Icons.route),
                  ),
                  items: _availableRoutes
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (val) => setDialogState(() => route = val!),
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
                if (nameCtrl.text.isNotEmpty && phoneCtrl.text.isNotEmpty) {
                  final newId = 'STU-2024-0${_students.length + 1}';
                  final email = nameCtrl.text.toLowerCase().replaceAll(' ', '') + '@example.com';
                  
                  final newStudent = {
                    'id': newId,
                    'name': nameCtrl.text,
                    'department': deptCtrl.text.isEmpty ? 'CSE' : deptCtrl.text,
                    'year': yearCtrl.text.isEmpty ? '1st Year' : yearCtrl.text,
                    'phone': phoneCtrl.text,
                    'route': route,
                    'email': email,
                    'isActive': true,
                  };
                  
                  await FirebaseFirestore.instance.collection('students').add(newStudent);

                  if (!mounted) return;
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Student ${nameCtrl.text} registered'),
                    ),
                  );
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditStudentDialog(int index, Map<String, dynamic> student) {
    final nameCtrl = TextEditingController(text: student['name']?.toString() ?? '');
    final deptCtrl = TextEditingController(text: student['department']?.toString() ?? '');
    final yearCtrl = TextEditingController(text: student['year']?.toString() ?? '');
    final phoneCtrl = TextEditingController(text: student['phone']?.toString() ?? '');
    String route = student['route']?.toString() ?? 'Unassigned';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Edit Student Details',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Student Name',
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: deptCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Department',
                    prefixIcon: Icon(Icons.school),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: yearCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Year of Study',
                    prefixIcon: Icon(Icons.calendar_month),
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
                  value: _availableRoutes.contains(route)
                      ? route
                      : 'Unassigned',
                  decoration: const InputDecoration(
                    labelText: 'Assign Route',
                    prefixIcon: Icon(Icons.route),
                  ),
                  items: _availableRoutes
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (val) => setDialogState(() => route = val!),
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
                final docId = student['docId'];
                if (docId != null) {
                  await FirebaseFirestore.instance.collection('students').doc(docId).update({
                    'name': nameCtrl.text,
                    'department': deptCtrl.text,
                    'year': yearCtrl.text,
                    'phone': phoneCtrl.text,
                    'route': route,
                  });
                }
                if (!mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Student details updated')),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _deleteStudent(int index, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Student'),
        content: Text('Are you sure you want to remove $name?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              final docId = _students[index]['docId'];
              if (docId != null) {
                await FirebaseFirestore.instance.collection('students').doc(docId).delete();
              }
              if (!mounted) return;
              Navigator.pop(context);
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text('$name removed')));
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Manage Students'),
        centerTitle: true,
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddStudentDialog,
        icon: const Icon(Icons.person_add_alt_rounded),
        label: const Text(
          'Add Student',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search field
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: SearchBar(
                controller: _searchController,
                hintText: 'Search by student name, ID, dept...',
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

            // Summary
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 4.0,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E3A8A).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Total Students: ${_students.length}',
                      style: const TextStyle(
                        color: Color(0xFF1E3A8A),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Students list
            Expanded(
              child: _filtered.isEmpty
                  ? const Center(
                      child: Text(
                        'No students found',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      itemCount: _filtered.length,
                      itemBuilder: (context, index) {
                        final student = _filtered[index];
                        final actualIndex = _students.indexOf(student);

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
                                // Header Row
                                Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: const Color(
                                        0xFF1E3A8A,
                                      ).withOpacity(0.12),
                                      child: const Icon(
                                        Icons.school_rounded,
                                        color: Color(0xFF1E3A8A),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            student['name']!,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'ID: ${student['id']!} • ${student['year']!} (${student['department']!})',
                                            style: const TextStyle(
                                              color: Colors.grey,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 20),

                                // Phone & Assigned Route
                                _infoRow(
                                  Icons.phone_android_rounded,
                                  'Phone',
                                  student['phone']!,
                                ),
                                const SizedBox(height: 6),
                                _infoRow(
                                  Icons.route_outlined,
                                  'Route Assigned',
                                  student['route']!,
                                ),
                                const Divider(height: 20),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined),
                                      color: const Color(0xFF1E3A8A),
                                      tooltip: 'Edit Student Details',
                                      onPressed: () => _showEditStudentDialog(
                                        actualIndex,
                                        student,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline_rounded),
                                      color: Colors.red[800],
                                      tooltip: 'Delete Student',
                                      onPressed: () => _deleteStudent(
                                        actualIndex,
                                        student['name']!,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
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

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
            fontWeight: FontWeight.w500,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.black87,
              fontWeight: FontWeight.bold,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
