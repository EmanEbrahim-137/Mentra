import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/permission.dart';
import '../models/role_model.dart';
import '../models/user_model.dart';
import 'notification_service.dart';

/// Result object returned by authentication operations.
class AuthResult {
  final bool isSuccess;
  final String? errorMessage;

  const AuthResult.success() : isSuccess = true, errorMessage = null;

  const AuthResult.failure(this.errorMessage) : isSuccess = false;
}

/// Singleton class responsible for Authentication (real Firebase Auth)
/// and Authorization (role stored in Firestore + RBAC table).
class AuthManager {
  static final AuthManager _instance = AuthManager._internal();
  factory AuthManager() => _instance;
  static AuthManager get instance => _instance;
  AuthManager._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  UserModel? _currentUser;

  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;

  final ValueNotifier<UserModel?> authNotifier = ValueNotifier<UserModel?>(
    null,
  );

  // ===========================================================================
  // Authorization Table: Role-Based Access Control (RBAC)
  // ===========================================================================
  static const Map<String, Set<AppPermission>> _rolePermissions = {
    'employee': {
      AppPermission.createMaintenanceRequest,
      AppPermission.viewOwnRequests,
    },
    'technician': {
      AppPermission.viewOwnRequests,
      AppPermission.viewAllRequests,
      AppPermission.completeWorkOrders,
    },
    'supervisor': {
      AppPermission.createMaintenanceRequest,
      AppPermission.viewOwnRequests,
      AppPermission.viewAllRequests,
      AppPermission.assignWorkOrders,
      AppPermission.completeWorkOrders,
      AppPermission.exportAnalytics,
    },
    'facility_manager': {
      AppPermission.createMaintenanceRequest,
      AppPermission.viewOwnRequests,
      AppPermission.viewAllRequests,
      AppPermission.assignWorkOrders,
      AppPermission.completeWorkOrders,
      AppPermission.manageFacility,
      AppPermission.exportAnalytics,
    },
    'super_admin': {
      AppPermission.createMaintenanceRequest,
      AppPermission.viewOwnRequests,
      AppPermission.viewAllRequests,
      AppPermission.assignWorkOrders,
      AppPermission.completeWorkOrders,
      AppPermission.manageFacility,
      AppPermission.manageUserPermissions,
      AppPermission.exportAnalytics,
    },
  };

  // ===========================================================================
  // Authentication Methods (Firebase)
  // ===========================================================================

  /// Sign in with Firebase Auth, then check the saved role in Firestore.
  Future<AuthResult> signInWithEmailPassword({
    required String email,
    required String password,
    required RoleModel role,
    String? specialty,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user!;

      final doc = await _db.collection('users').doc(user.uid).get();
      final data = doc.data();
      final savedRoleId = (data?['roleId'] as String?) ?? role.id;

      if (savedRoleId != role.id) {
        await _auth.signOut();
        return AuthResult.failure(
          'This account is registered as "$savedRoleId", not "${role.id}". Please choose the correct role.',
        );
      }

      final savedSpecialty = data?['specialty'] as String?;
      if (savedSpecialty != null &&
          specialty != null &&
          savedSpecialty != specialty) {
        await _auth.signOut();
        return AuthResult.failure(
          'This account is registered for "$savedSpecialty", not "$specialty". Please choose the same specialty.',
        );
      }

      _currentUser = UserModel(
        id: user.uid,
        name: (data?['name'] as String?) ?? (user.displayName ?? 'User'),
        email: user.email ?? email.trim(),
        department: 'Northstar HQ · ${role.title}',
        role: role,
        token: user.uid,
      );
      authNotifier.value = _currentUser;
      NotificationService.instance.onLogin(_currentUser!);
      return const AuthResult.success();
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_friendlyError(e));
    } catch (e) {
      debugPrint('[AuthManager] Sign in error: $e');
      return const AuthResult.failure(
        'Something went wrong. Please try again.',
      );
    }
  }

  /// Create a Firebase account and save name + role in Firestore.
  Future<AuthResult> signUpWithEmailPassword({
    required String name,
    String? specialty,
    required String email,
    required String password,
    required RoleModel role,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user!;
      final cleanName = name.trim().isNotEmpty
          ? name.trim()
          : _deriveNameFromEmail(email);

      await user.updateDisplayName(cleanName);
      await _db.collection('users').doc(user.uid).set({
        'name': cleanName,
        'email': user.email ?? email.trim(),
        if (specialty != null) 'specialty': specialty,
        'roleId': role.id,
        'createdAt': FieldValue.serverTimestamp(),
      });

      _currentUser = UserModel(
        id: user.uid,
        name: cleanName,
        email: user.email ?? email.trim(),
        department: 'Northstar HQ · ${role.title}',
        role: role,
        token: user.uid,
      );
      authNotifier.value = _currentUser;
      NotificationService.instance.onLogin(_currentUser!);
      return const AuthResult.success();
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_friendlyError(e));
    } catch (e) {
      debugPrint('[AuthManager] Sign up error: $e');
      return const AuthResult.failure(
        'Something went wrong. Please try again.',
      );
    }
  }

  bool _googleReady = false;

  /// Sign in with Google, then check or save the role in Firestore.
  Future<AuthResult> signInWithGoogle({
    required RoleModel role,
    String? specialty,
  }) async {
    try {
      if (!_googleReady) {
        await GoogleSignIn.instance.initialize(
          serverClientId:
              '297715998380-c5lmdnt0bkcagn157id5fq2g85akqe2a.apps.googleusercontent.com',
        );
        _googleReady = true;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final credential = GoogleAuthProvider.credential(
        idToken: account.authentication.idToken,
      );
      final cred = await _auth.signInWithCredential(credential);
      final user = cred.user!;

      final ref = _db.collection('users').doc(user.uid);
      final doc = await ref.get();
      final data = doc.data();

      if (data == null) {
        await ref.set({
          'name': user.displayName ?? _deriveNameFromEmail(user.email ?? ''),
          'email': user.email ?? '',
          if (specialty != null) 'specialty': specialty,
          'roleId': role.id,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else if (data['roleId'] != role.id) {
        await signOut();
        return AuthResult.failure(
          'This account is registered as "${data['roleId']}", not "${role.id}". Please choose the correct role.',
        );
      }else if (data['specialty'] !=null && specialty!=null && data['specialty'] != specialty) {
        await signOut();
        return AuthResult.failure(
          'This account is registered for "${data['specialty']}", not "$specialty". Please choose the same specialty.',
        );
      }

      _currentUser = UserModel(
        id: user.uid,
        name: (data?['name'] as String?) ?? (user.displayName ?? 'User'),
        email: user.email ?? '',
        department: 'Northstar HQ · ${role.title}',
        role: role,
        token: user.uid,
      );
      authNotifier.value = _currentUser;
      NotificationService.instance.onLogin(_currentUser!);
      return const AuthResult.success();
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_friendlyError(e));
    } catch (e) {
      debugPrint('[AuthManager] Google sign in error: $e');
      return const AuthResult.failure(
        'Google sign in did not finish. Please try again.',
      );
    }
  }

  /// Kept for compatibility. Firebase does not tell us this without signing in.
  bool isEmailRegistered(String email) => false;

  Future<void> signOut() async {
    await NotificationService.instance.onLogout();
    await _auth.signOut();
    _currentUser = null;
    authNotifier.value = null;
  }

  /// Send a real password reset email.
  Future<AuthResult> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return const AuthResult.success();
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_friendlyError(e));
    }
  }

  String _friendlyError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'The email format is not valid.';
      case 'user-not-found':
        return 'This email is not registered. Please create an account first.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account with this email already exists. Please sign in instead.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'network-request-failed':
        return 'No internet connection.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      default:
        return e.message ?? 'Authentication failed.';
    }
  }

  // ===========================================================================
  // Authorization Methods
  // ===========================================================================

  Set<AppPermission> get currentPermissions {
    if (_currentUser == null) return const {};
    return _rolePermissions[_currentUser!.role.id] ?? const {};
  }

  bool hasPermission(AppPermission permission) {
    if (_currentUser == null) return false;
    final permissions = _rolePermissions[_currentUser!.role.id];
    return permissions?.contains(permission) ?? false;
  }

  bool hasAllPermissions(List<AppPermission> permissions) {
    if (_currentUser == null) return false;
    return permissions.every(hasPermission);
  }

  bool hasAnyPermission(List<AppPermission> permissions) {
    if (_currentUser == null) return false;
    return permissions.any(hasPermission);
  }

  bool isRole(String roleId) {
    if (_currentUser == null) return false;
    return _currentUser!.role.id.toLowerCase() == roleId.toLowerCase();
  }

  static String _deriveNameFromEmail(String email) {
    if (email.contains('@')) {
      final local = email.split('@').first;
      if (local.isNotEmpty) {
        return local[0].toUpperCase() + local.substring(1);
      }
    }
    return 'User';
  }
}
