import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Logs in and returns the resolved role: 'Student', 'Driver', or 'Administrator'.
  /// Throws an exception on failure.
  Future<String> login(String email, String password) async {
    UserCredential? userCredential;
    try {
      userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'invalid-credential' || e.code == 'wrong-password') {
        // Check if the user is pre-registered in Firestore by Admin
        final role = await _checkPreRegisteredUser(email);
        if (role != null) {
          try {
            // Pre-registered! Create the Auth account dynamically using the typed password
            userCredential = await _auth.createUserWithEmailAndPassword(
              email: email,
              password: password,
            );
            // Update the user's document with the new uid
            await _updatePreRegisteredUserUid(role, email, userCredential.user!.uid);
          } catch (e2) {
            // If createUser fails (e.g. password weak), rethrow original
            rethrow;
          }
        } else {
          rethrow;
        }
      } else {
        rethrow;
      }
    }

    // Resolve the user's role from Firestore
    final uid = userCredential.user!.uid;
    final role = await getUserRole(uid);
    if (role == null) {
      throw Exception('User role not configured in database.');
    }
    return role;
  }

  /// Registers a new user in FirebaseAuth and updates Firestore database.
  Future<String> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    final UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final uid = userCredential.user!.uid;

    final String collection = role == 'Driver' 
        ? 'drivers' 
        : role == 'Administrator' 
            ? 'admins' 
            : 'students';

    final Map<String, dynamic> userData = {
      'uid': uid,
      'name': name,
      'email': email.trim().toLowerCase(),
      'phone': '',
    };

    if (role == 'Student') {
      userData.addAll({
        'id': 'STU-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
        'department': 'General',
        'year': '1st Year',
        'route': 'Unassigned',
        'isActive': true,
      });
    } else if (role == 'Driver') {
      userData.addAll({
        'id': 'DRV-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
        'license': 'Pending',
        'bus': 'Unassigned',
        'route': 'Unassigned',
        'experience': '0 Years',
      });
    } else if (role == 'Administrator') {
      userData.addAll({
        'id': 'ADM-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
      });
    }

    // Check if user is pre-registered by email
    final existingQuery = await _db.collection(collection)
        .where('email', isEqualTo: email.trim().toLowerCase())
        .limit(1)
        .get();

    final userDetails = {
      'uid': uid,
      'name': name,
      'email': email.trim().toLowerCase(),
      'phone': '',
      'role': role == 'Administrator' ? 'Admin' : role,
      'status': 'Active',
      'createdAt': FieldValue.serverTimestamp(),
    };
    await _db.collection('users').doc(uid).set(userDetails);

    if (existingQuery.docs.isNotEmpty) {
      final doc = existingQuery.docs.first;
      final data = Map<String, dynamic>.from(doc.data());
      data['uid'] = uid;
      await _db.collection(collection).doc(uid).set(data);
      await _db.collection(collection).doc(doc.id).delete();
    } else {
      await _db.collection(collection).doc(uid).set(userData);
    }

    return role;
  }

  /// Sign in with Google.
  Future<String> signInWithGoogle() async {
    await GoogleSignIn.instance.initialize();
    final googleUser = await GoogleSignIn.instance.authenticate();
    if (googleUser == null) {
      throw Exception('Google Sign-In canceled.');
    }
    
    final GoogleSignInAuthentication googleAuth = googleUser.authentication;
    final OAuthCredential credential = GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
    );

    final UserCredential userCredential = await _auth.signInWithCredential(credential);
    final uid = userCredential.user!.uid;

    String? role = await getUserRole(uid);
    if (role == null) {
      final email = userCredential.user!.email;
      if (email != null) {
        role = await _checkPreRegisteredUser(email);
        if (role != null) {
          await _updatePreRegisteredUserUid(role, email, uid);
        } else {
          role = 'Student';
          await _db.collection('users').doc(uid).set({
            'uid': uid,
            'name': googleUser.displayName ?? 'Google Student',
            'email': email,
            'phone': '',
            'role': 'Student',
            'status': 'Active',
            'createdAt': FieldValue.serverTimestamp(),
          });
          await _db.collection('students').doc(uid).set({
            'uid': uid,
            'id': 'STU-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
            'name': googleUser.displayName ?? 'Google Student',
            'email': email,
            'phone': '',
            'department': 'General',
            'year': '1st Year',
            'route': 'Unassigned',
            'isActive': true,
          });
        }
      } else {
        throw Exception('No email associated with Google Account.');
      }
    }
    return role;
  }

  Future<String?> _checkPreRegisteredUser(String email) async {
    final queryEmail = email.trim().toLowerCase();

    // Check users collection first
    final userQuery = await _db.collection('users').where('email', isEqualTo: queryEmail).limit(1).get();
    if (userQuery.docs.isNotEmpty) {
      final role = userQuery.docs.first.data()['role']?.toString();
      if (role == 'Admin') return 'Administrator';
      return role;
    }

    // Check admins
    final adminQuery = await _db.collection('admins').where('email', isEqualTo: queryEmail).limit(1).get();
    if (adminQuery.docs.isNotEmpty) return 'Administrator';

    // Check drivers
    final driverQuery = await _db.collection('drivers').where('email', isEqualTo: queryEmail).limit(1).get();
    if (driverQuery.docs.isNotEmpty) return 'Driver';

    // Check students
    final studentQuery = await _db.collection('students').where('email', isEqualTo: queryEmail).limit(1).get();
    if (studentQuery.docs.isNotEmpty) return 'Student';

    return null;
  }

  /// Helper to update a pre-registered user's Firestore document with their new UID
  Future<void> _updatePreRegisteredUserUid(String role, String email, String uid) async {
    final queryEmail = email.trim().toLowerCase();
    
    // Update users collection
    final userQuery = await _db.collection('users').where('email', isEqualTo: queryEmail).limit(1).get();
    if (userQuery.docs.isNotEmpty) {
      final doc = userQuery.docs.first;
      final data = Map<String, dynamic>.from(doc.data());
      data['uid'] = uid;
      await _db.collection('users').doc(uid).set(data);
      await _db.collection('users').doc(doc.id).delete();
    }

    final collection = role == 'Driver' 
        ? 'drivers' 
        : role == 'Administrator' 
            ? 'admins' 
            : 'students';
            
    final query = await _db.collection(collection).where('email', isEqualTo: queryEmail).limit(1).get();
    if (query.docs.isNotEmpty) {
      final doc = query.docs.first;
      final data = Map<String, dynamic>.from(doc.data());
      data['uid'] = uid;
      // Copy data to the document with UID as the key, and remove the auto-id document
      await _db.collection(collection).doc(uid).set(data);
      await _db.collection(collection).doc(doc.id).delete();
    }
  }

  Future<String?> getUserRole(String uid) async {
    // Check users collection first
    final userDoc = await _db.collection('users').doc(uid).get();
    if (userDoc.exists) {
      final role = userDoc.data()?['role']?.toString();
      if (role == 'Admin') return 'Administrator';
      return role;
    }

    // Check admins
    final adminDoc = await _db.collection('admins').doc(uid).get();
    if (adminDoc.exists) return 'Administrator';

    // Check drivers
    final driverDoc = await _db.collection('drivers').doc(uid).get();
    if (driverDoc.exists) return 'Driver';

    // Check students
    final studentDoc = await _db.collection('students').doc(uid).get();
    if (studentDoc.exists) return 'Student';

    // Fallback: If UID-based document does not exist, check by email
    final currentUser = _auth.currentUser;
    if (currentUser != null && currentUser.email != null) {
      final queryEmail = currentUser.email!.trim().toLowerCase();

      // Check users collection by email
      final userQ = await _db.collection('users').where('email', isEqualTo: queryEmail).limit(1).get();
      if (userQ.docs.isNotEmpty) {
        final doc = userQ.docs.first;
        final data = Map<String, dynamic>.from(doc.data());
        final role = data['role']?.toString();
        data['uid'] = uid;
        await _db.collection('users').doc(uid).set(data);
        if (doc.id != uid) {
          await _db.collection('users').doc(doc.id).delete();
        }
        if (role == 'Admin') return 'Administrator';
        return role;
      }

      // Check admins by email
      final adminQ = await _db.collection('admins').where('email', isEqualTo: queryEmail).limit(1).get();
      if (adminQ.docs.isNotEmpty) {
        final doc = adminQ.docs.first;
        final data = Map<String, dynamic>.from(doc.data());
        data['uid'] = uid;
        await _db.collection('admins').doc(uid).set(data);
        if (doc.id != uid) {
          await _db.collection('admins').doc(doc.id).delete();
        }
        return 'Administrator';
      }

      // Check drivers by email
      final driverQ = await _db.collection('drivers').where('email', isEqualTo: queryEmail).limit(1).get();
      if (driverQ.docs.isNotEmpty) {
        final doc = driverQ.docs.first;
        final data = Map<String, dynamic>.from(doc.data());
        data['uid'] = uid;
        await _db.collection('drivers').doc(uid).set(data);
        if (doc.id != uid) {
          await _db.collection('drivers').doc(doc.id).delete();
        }
        return 'Driver';
      }

      // Check students by email
      final studentQ = await _db.collection('students').where('email', isEqualTo: queryEmail).limit(1).get();
      if (studentQ.docs.isNotEmpty) {
        final doc = studentQ.docs.first;
        final data = Map<String, dynamic>.from(doc.data());
        data['uid'] = uid;
        await _db.collection('students').doc(uid).set(data);
        if (doc.id != uid) {
          await _db.collection('students').doc(doc.id).delete();
        }
        return 'Student';
      }
    }

    return null;
  }

  Future<void> logout() async {
  try {
    print("AUTH LOGOUT START");

    if (_auth.currentUser != null) {
      await _auth.signOut();
      print("Firebase SignOut Success");
    }

    try {
      await GoogleSignIn.instance.signOut();
      print("Google SignOut Success");
    } catch (_) {
      print("Google user not signed in");
    }

    print("AUTH LOGOUT FINISHED");
  } catch (e) {
    print("LOGOUT ERROR:");
    print(e);
  }
}   // <-- THIS closing brace is required

bool get isLoggedIn => _auth.currentUser != null;

User? get currentUser => _auth.currentUser;
}