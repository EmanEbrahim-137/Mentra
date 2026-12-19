import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:maintera/data/models/permission.dart';
import 'package:maintera/data/models/role_model.dart';
import 'package:maintera/data/models/user_model.dart';
import 'package:maintera/shared/services/notification_service.dart';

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
  static const Set<AppPermission> _managementPermissions = {
    AppPermission.createMaintenanceRequest,
    AppPermission.viewOwnRequests,
    AppPermission.viewAllRequests,
    AppPermission.assignWorkOrders,
    AppPermission.completeWorkOrders,
    AppPermission.manageFacility,
    AppPermission.manageUserPermissions,
    AppPermission.exportAnalytics,
  };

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
    'supervisor': _managementPermissions,
    'facility_manager': _managementPermissions,
    'super_admin': _managementPermissions,
  };

  static String normalizeRoleId(String roleId) {
    final lower = roleId.trim().toLowerCase();
    if (lower == 'manager' || lower == 'supervisor' || lower == 'super_admin') {
      return 'facility_manager';
    }
    return lower;
  }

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
      if (data?['isActive'] == false) {
        await _auth.signOut();
        return const AuthResult.failure(
          'This account has been deactivated. Contact your Facility Manager.',
        );
      }

      final savedRoleId = (data?['roleId'] as String?) ?? role.id;
      if (normalizeRoleId(savedRoleId) != normalizeRoleId(role.id)) {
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

      final department =
          (data?['department'] as String?) ?? 'Northstar HQ · ${role.title}';
      _currentUser = UserModel(
        id: user.uid,
        name: (data?['name'] as String?) ?? (user.displayName ?? 'User'),
        email: user.email ?? email.trim(),
        department: department,
        role: role,
        specialty: savedSpecialty,
        token: user.uid,
      );
      authNotifier.value = _currentUser;
      NotificationService.instance.onLogin(_currentUser!);
      await _persistAuth(_currentUser!);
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
      // Prevent self-registration as Facility Manager
      if (normalizeRoleId(role.id) == 'facility_manager') {
        // Check if this user was pre-provisioned by an existing manager
        final preProvisioned = await _findUserByEmail(email.trim());
        if (preProvisioned == null) {
          return const AuthResult.failure(
            'Facility Manager accounts require approval from an existing manager. Contact your organization administrator.',
          );
        }
        
        // Check if the pre-provisioned account has the manager role
        final preProvisionedRoleId = preProvisioned.data()['roleId'] as String?;
        if (normalizeRoleId(preProvisionedRoleId ?? '') != 'facility_manager') {
          return const AuthResult.failure(
            'This account is not authorized for the Facility Manager role. Contact your organization administrator.',
          );
        }
      }

      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user!;
      final cleanName = name.trim().isNotEmpty
          ? name.trim()
          : _deriveNameFromEmail(email);

      final userEmail = user.email ?? email.trim();
      final preProvisioned = await _findUserByEmail(userEmail);
      if (preProvisioned != null &&
          preProvisioned.data()['isActive'] == false) {
        await user.delete();
        return const AuthResult.failure(
          'This account has been deactivated. Contact your Facility Manager.',
        );
      }
      final inheritedDepartment =
          (preProvisioned?.data()['department'] as String?) ??
          'Northstar HQ · ${role.title}';
      final inheritedSpecialty =
          specialty ?? (preProvisioned?.data()['specialty'] as String?);

      await user.updateDisplayName(cleanName);
      await _db.collection('users').doc(user.uid).set({
        'name': cleanName,
        'email': userEmail,
        if (inheritedSpecialty != null) 'specialty': inheritedSpecialty,
        'department': inheritedDepartment,
        'roleId': normalizeRoleId(role.id),
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (preProvisioned != null && preProvisioned.id != user.uid) {
        await preProvisioned.reference.delete();
      }

      _currentUser = UserModel(
        id: user.uid,
        name: cleanName,
        email: userEmail,
        department: inheritedDepartment,
        role: role,
        specialty: inheritedSpecialty,
        token: user.uid,
      );
      authNotifier.value = _currentUser;
      NotificationService.instance.onLogin(_currentUser!);
      await _persistAuth(_currentUser!);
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
      await GoogleSignIn.instance.signOut();
      final account = await GoogleSignIn.instance.authenticate();
      final credential = GoogleAuthProvider.credential(
        idToken: account.authentication.idToken,
      );
      final cred = await _auth.signInWithCredential(credential);
      final user = cred.user!;

      final ref = _db.collection('users').doc(user.uid);
      final doc = await ref.get();
      final data = doc.data();
      if (data?['isActive'] == false) {
        await signOut();
        return const AuthResult.failure(
          'This account has been deactivated. Contact your Facility Manager.',
        );
      }

      if (data == null) {
        final preProvisioned = await _findUserByEmail(user.email ?? '');
        if (preProvisioned != null &&
            preProvisioned.data()['isActive'] == false) {
          await signOut();
          return const AuthResult.failure(
            'This account has been deactivated. Contact your Facility Manager.',
          );
        }
        final inheritedDepartment =
            (preProvisioned?.data()['department'] as String?) ??
            'Northstar HQ · ${role.title}';
        final inheritedSpecialty =
            specialty ?? (preProvisioned?.data()['specialty'] as String?);
        await ref.set({
          'name': user.displayName ?? _deriveNameFromEmail(user.email ?? ''),
          'email': user.email ?? '',
          if (inheritedSpecialty != null) 'specialty': inheritedSpecialty,
          'department': inheritedDepartment,
          'roleId': normalizeRoleId(role.id),
          'isActive': true,
          'createdAt': FieldValue.serverTimestamp(),
        });
        if (preProvisioned != null && preProvisioned.id != user.uid) {
          await preProvisioned.reference.delete();
        }
      } else if (normalizeRoleId((data['roleId'] as String?) ?? '') !=
          normalizeRoleId(role.id)) {
        await signOut();
        return AuthResult.failure(
          'This account is registered as "${data['roleId']}", not "${role.id}". Please choose the correct role.',
        );
      } else if (data['specialty'] != null &&
          specialty != null &&
          data['specialty'] != specialty) {
        await signOut();
        return AuthResult.failure(
          'This account is registered for "${data['specialty']}", not "$specialty". Please choose the same specialty.',
        );
      }

      _currentUser = UserModel(
        id: user.uid,
        name: (data?['name'] as String?) ?? (user.displayName ?? 'User'),
        email: user.email ?? '',
        department:
            (data?['department'] as String?) ?? 'Northstar HQ · ${role.title}',
        role: role,
        specialty: data?['specialty'] as String?,
        token: user.uid,
      );
      authNotifier.value = _currentUser;
      NotificationService.instance.onLogin(_currentUser!);
      await _persistAuth(_currentUser!);
      return const AuthResult.success();
    } on GoogleSignInException catch (e) {
      debugPrint('[AuthManager] Google sign in error: $e');
      return _googleSignInError(e);
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_friendlyError(e));
    } catch (e) {
      debugPrint('[AuthManager] Google sign in error: $e');
      return const AuthResult.failure(
        'Google sign in did not finish. Please try again.',
      );
    }
  }

  AuthResult _googleSignInError(GoogleSignInException e) {
    switch (e.code) {
      case GoogleSignInExceptionCode.canceled:
        final description = e.description?.toLowerCase() ?? '';
        if (description.contains('reauth')) {
          return const AuthResult.failure(
            'Google needs this account re-authenticated. Please try again or sign in with email.',
          );
        }
        return const AuthResult.failure('Google sign-in was canceled.');
      case GoogleSignInExceptionCode.clientConfigurationError:
      case GoogleSignInExceptionCode.providerConfigurationError:
        return const AuthResult.failure(
          'Google sign-in is misconfigured. Check the Android SHA-1 and OAuth client settings.',
        );
      case GoogleSignInExceptionCode.uiUnavailable:
        return const AuthResult.failure(
          'Google sign-in is unavailable right now. Please try again.',
        );
      case GoogleSignInExceptionCode.userMismatch:
        return const AuthResult.failure(
          'Please choose the Google account for this role.',
        );
      case GoogleSignInExceptionCode.interrupted:
      case GoogleSignInExceptionCode.unknownError:
        final description = e.description?.trim() ?? '';
        return AuthResult.failure(
          description.isNotEmpty
              ? 'Google sign-in failed: $description'
              : 'Google sign-in did not finish. Please try again.',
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
    await _clearPersistedAuth();
  }

  // ===========================================================================
  // Persistence Methods
  // ===========================================================================

  static const String _keyUserId = 'auth_user_id';
  static const String _keyRoleId = 'auth_role_id';
  static const String _keySpecialty = 'auth_specialty';

  Future<void> _persistAuth(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserId, user.id);
    await prefs.setString(_keyRoleId, user.role.id);
    if (user.role.id == 'technician' && user.specialty != null) {
      await prefs.setString(_keySpecialty, user.specialty!);
    } else {
      await prefs.remove(_keySpecialty);
    }
  }

  Future<void> _clearPersistedAuth() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUserId);
    await prefs.remove(_keyRoleId);
    await prefs.remove(_keySpecialty);
  }

  Future<Map<String, String>?> getPersistedAuth() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString(_keyUserId);
    final roleId = prefs.getString(_keyRoleId);
    final specialty = prefs.getString(_keySpecialty);
    if (userId == null || roleId == null) return null;
    return {
      'userId': userId,
      'roleId': roleId,
      if (specialty != null) 'specialty': specialty,
    };
  }

  Future<bool> restoreSession() async {
    final persisted = await getPersistedAuth();
    if (persisted == null) return false;

    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      final doc = await _db.collection('users').doc(user.uid).get();
      final data = doc.data();
      if (data == null) return false;

      if (data['isActive'] == false) {
        await signOut();
        return false;
      }

      final roleId = persisted['roleId']!;
      final specialty = persisted['specialty'];
      final role = RoleModel.fromId(roleId);

      _currentUser = UserModel(
        id: user.uid,
        name: (data['name'] as String?) ?? (user.displayName ?? 'User'),
        email: user.email ?? '',
        department: (data['department'] as String?) ?? '',
        role: role,
        specialty: specialty,
        token: user.uid,
      );
      authNotifier.value = _currentUser;
      NotificationService.instance.onLogin(_currentUser!);
      return true;
    } catch (e) {
      debugPrint('[AuthManager] Failed to restore session: $e');
      await _clearPersistedAuth();
      return false;
    }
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
    return _rolePermissions[normalizeRoleId(_currentUser!.role.id)] ?? const {};
  }

  bool hasPermission(AppPermission permission) {
    if (_currentUser == null) return false;
    final permissions =
        _rolePermissions[normalizeRoleId(_currentUser!.role.id)];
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
    return normalizeRoleId(_currentUser!.role.id) == normalizeRoleId(roleId);
  }

  Future<QueryDocumentSnapshot<Map<String, dynamic>>?> _findUserByEmail(
    String email,
  ) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    final snap = await _db
        .collection('users')
        .where('email', isEqualTo: email.trim())
        .limit(1)
        .get();
    if (snap.docs.isNotEmpty) return snap.docs.first;
    final all = await _db.collection('users').get();
    for (final d in all.docs) {
      if ((d.data()['email'] as String? ?? '').trim().toLowerCase() ==
          normalized) {
        return d;
      }
    }
    return null;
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
