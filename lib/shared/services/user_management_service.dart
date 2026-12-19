import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:maintera/firebase_options.dart';
import '../../data/models/request_model.dart';

class ManagedUserModel {
  final String id;
  final String name;
  final String email;
  final String roleId;
  final String department;
  final String? specialty;
  final bool isActive;
  final DateTime? createdAt;
  final int activeTaskCount;

  const ManagedUserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.roleId,
    required this.department,
    this.specialty,
    this.isActive = true,
    this.createdAt,
    this.activeTaskCount = 0,
  });

  factory ManagedUserModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    int activeTaskCount = 0,
  }) {
    final data = doc.data() ?? const {};
    final ts = data['createdAt'];
    return ManagedUserModel(
      id: doc.id,
      name: (data['name'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      roleId: ((data['roleId'] as String?) ?? 'employee').toLowerCase(),
      department: (data['department'] as String?) ?? 'General',
      specialty: data['specialty'] as String?,
      isActive: data['isActive'] != false,
      createdAt: ts is Timestamp ? ts.toDate() : null,
      activeTaskCount: activeTaskCount,
    );
  }
}

class UserManagementService {
  CollectionReference<Map<String, dynamic>> get _users =>
      FirebaseFirestore.instance.collection('users');

  Future<List<ManagedUserModel>> getManagedUsers() async {
    final results = await Future.wait([
      _users.get(),
      FirebaseFirestore.instance.collection('requests').get(),
    ]);
    final userSnap = results[0];
    final reqSnap = results[1];
    final requests = reqSnap.docs.map(RequestModel.fromFirestore).toList();

    final list = <ManagedUserModel>[];
    for (final doc in userSnap.docs) {
      final data = doc.data();
      final roleId = ((data['roleId'] as String?) ?? 'employee').toLowerCase();
      if (roleId != 'employee' && roleId != 'technician') continue;

      final email = ((data['email'] as String?) ?? '').trim().toLowerCase();
      final activeCount = requests.where((r) {
        final isDone =
            r.status == RequestStatus.completed ||
            r.status == RequestStatus.rejected;
        if (isDone) return false;

        if (roleId == 'technician') {
          final byId = r.assignedTechnicianId == doc.id;
          final byEmail =
              email.isNotEmpty &&
              (r.assignedTechnicianEmail ?? '').trim().toLowerCase() == email;
          return byId || byEmail;
        } else {
          return email.isNotEmpty &&
              (r.createdByEmail ?? '').trim().toLowerCase() == email;
        }
      }).length;

      list.add(
        ManagedUserModel.fromFirestore(doc, activeTaskCount: activeCount),
      );
    }

    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  Future<List<ManagedUserModel>> getTechnicians() async {
    final all = await getManagedUsers();
    return all
        .where((u) => u.roleId == 'technician' && u.isActive)
        .toList();
  }

  Future<void> addUser({
    required String name,
    required String email,
    required String roleId,
    required String department,
    String? specialty,
    String? temporaryPassword,
  }) async {
    final cleanEmail = email.trim();
    final existing = await _users
        .where('email', isEqualTo: cleanEmail)
        .limit(1)
        .get();
    if (existing.docs.isNotEmpty) {
      throw Exception('A user with this email already exists.');
    }

    String docId = _users.doc().id;

    // If a temporary password is provided, create the Firebase Auth account via
    // a secondary app instance so the signed-in Facility Manager stays active.
    if (temporaryPassword != null && temporaryPassword.trim().length >= 6) {
      final secondaryName =
          'user_creator_${DateTime.now().millisecondsSinceEpoch}';
      final secondaryApp = await Firebase.initializeApp(
        name: secondaryName,
        options: DefaultFirebaseOptions.currentPlatform,
      );
      try {
        final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
        final cred = await secondaryAuth.createUserWithEmailAndPassword(
          email: cleanEmail,
          password: temporaryPassword.trim(),
        );
        if (cred.user != null) {
          await cred.user!.updateDisplayName(name.trim());
          docId = cred.user!.uid;
        }
        await secondaryAuth.signOut();
      } finally {
        await secondaryApp.delete();
      }
    }

    await _users.doc(docId).set({
      'name': name.trim(),
      'email': cleanEmail,
      'roleId': roleId,
      'department': department.trim(),
      if (specialty != null && specialty.trim().isNotEmpty)
        'specialty': specialty.trim(),
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setUserActive(String userId, bool isActive) async {
    await _users.doc(userId).update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
