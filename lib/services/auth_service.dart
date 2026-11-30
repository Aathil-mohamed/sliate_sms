import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/admin_model.dart';
import '../core/constants.dart';
import '../firebase_options.dart';
import 'firestore_service.dart';

/// Authentication + role service.
/// After every login, fetches the admin's Firestore profile to determine
/// whether they are a Super Admin or a Department Admin.
class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? _user;
  AdminModel? _adminProfile;
  bool _isLoadingProfile = false;

  AuthService() {
    _auth.authStateChanges().listen((User? user) async {
      _user = user;
      if (user != null) {
        await _fetchAdminProfile(user.uid);
      } else {
        _adminProfile = null;
      }
      notifyListeners();
    });
  }

  // ── Getters ──────────────────────────────────────────────────────────────

  User? get currentUser => _user;
  AdminModel? get adminProfile => _adminProfile;
  Stream<User?> get userStream => _auth.authStateChanges();
  bool get isLoadingProfile => _isLoadingProfile;

  bool get isSuperAdmin => _adminProfile?.isSuperAdmin ?? false;
  bool get isDeptAdmin => !isSuperAdmin;
  String? get currentDepartment => _adminProfile?.department;
  String get adminRole => _adminProfile?.role ?? AdminRole.deptAdmin.value;
  String get adminName {
    final name = _adminProfile?.name;
    if (name != null && name.isNotEmpty) {
      return name;
    }
    // Fallback to email prefix (never expose personal hardcoded names)
    return _user?.email?.split('@').first ?? 'Admin';
  }

  // ── Profile loading ───────────────────────────────────────────────────────

  Future<void> _fetchAdminProfile(String uid) async {
    _isLoadingProfile = true;
    try {
      final doc = await _firestore.collection('admins').doc(uid).get();
      if (doc.exists) {
        _adminProfile = AdminModel.fromMap(doc.id, doc.data()!);
      } else {
        // No admin profile found — should not normally happen.
        // If it does, mark as dept admin with no department (safest fallback).
        debugPrint('AuthService: WARNING — no admin profile found for uid $uid');
        _adminProfile = AdminModel(
          id: uid,
          name: _user?.email?.split('@').first ?? 'Admin',
          email: _user?.email ?? '',
          role: AdminRole.deptAdmin.value,
          department: null, // No department assigned — do NOT default to HNDIT
          createdAt: DateTime.now(),
        );
      }
    } catch (e) {
      debugPrint('AuthService: error fetching admin profile: $e');
      _adminProfile = AdminModel(
        id: uid,
        name: _user?.email?.split('@').first ?? 'Admin',
        email: _user?.email ?? '',
        role: AdminRole.deptAdmin.value,
        department: null, // No department assigned — do NOT default to HNDIT
        createdAt: DateTime.now(),
      );
    } finally {
      _isLoadingProfile = false;
    }
  }

  // ── Auth actions ──────────────────────────────────────────────────────────

  Future<User?> loginWithEmail(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return cred.user;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' ||
          e.code == 'wrong-password' ||
          e.code == 'invalid-credential') {
        throw Exception('Invalid email or password. Please verify your credentials.');
      } else if (e.code == 'invalid-email') {
        throw Exception('Please enter a valid email address.');
      } else if (e.code == 'user-disabled') {
        throw Exception('This account has been disabled. Please contact Super Admin.');
      } else if (e.code == 'network-request-failed') {
        throw Exception('Network error. Please check your internet connection.');
      } else if (e.code == 'too-many-requests') {
        throw Exception('Too many failed attempts. Please wait a moment before trying again.');
      }
      throw Exception(e.message ?? 'Authentication failed.');
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    _adminProfile = null;
    notifyListeners();
  }

  /// Creates a new Firebase Auth user with email + password,
  /// using a temporary secondary Firebase app instance to avoid signing out the current Super Admin.
  /// The Firestore profile is written BEFORE the temp app is cleaned up,
  /// ensuring the correct role and department are saved.
  Future<void> createAdminAccount({
    required String name,
    required String email,
    required String password,
    required String role,
    String? department,
  }) async {
    FirebaseApp? tempApp;
    try {
      // 1. Initialize temporary secondary app
      tempApp = await Firebase.initializeApp(
        name: 'TempRegisterApp',
        options: DefaultFirebaseOptions.currentPlatform,
      );

      // 2. Create the user using the secondary app's FirebaseAuth
      final tempAuth = FirebaseAuth.instanceFor(app: tempApp);
      final cred = await tempAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final newUid = cred.user!.uid;

      // 3. Sign out from the temp auth immediately so it doesn't affect the
      //    main app's auth state listener.
      await tempAuth.signOut();

      // 4. Save admin profile to Firestore using the primary Firestore instance
      //    (still authenticated as the logged-in Super Admin).
      //    department is null for superAdmin — that is correct and intentional.
      final fs = FirestoreService();
      final admin = AdminModel(
        id: newUid,
        name: name.trim(),
        email: email.trim(),
        role: role,
        department: role == AdminRole.superAdmin.value ? null : department,
        createdAt: DateTime.now(),
      );
      await fs.createAdminProfile(admin);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        throw Exception('An account with this email already exists.');
      } else if (e.code == 'weak-password') {
        throw Exception('Password must be at least 6 characters.');
      }
      throw Exception(e.message);
    } finally {
      // 5. Delete the temporary app to free memory
      if (tempApp != null) {
        await tempApp.delete();
      }
    }
  }
}
