import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:maintera/data/models/permission.dart';
import 'package:maintera/data/models/request_model.dart';
import 'package:maintera/features/auth/services/auth_manager.dart';
import 'package:maintera/shared/services/notification_service.dart';


abstract class RequestService {
  Future<List<RequestModel>> getRecentRequests();
  Future<List<RequestModel>> getAllRequests();
  Future<Map<String, int>> getRequestMetrics();
  Future<void> addRequest(RequestModel request);
  Future<void> updateStatus(String requestId, RequestStatus status);
}

/// Firestore-backed requests. Creating a request or changing its status
/// triggers the Cloud Functions that send push notifications.
class RequestServiceImpl implements RequestService {
  CollectionReference<Map<String, dynamic>> get _collection =>
      FirebaseFirestore.instance.collection('requests');

  String get _actorLabel {
    final u = AuthManager.instance.currentUser;
    if (u == null) return 'Facility Manager';
    return u.name.trim().isNotEmpty ? u.name : u.email;
  }

  @override
  Future<List<RequestModel>> getRecentRequests() async {
    final all = await getAllRequests();
    return List.unmodifiable(all.take(3));
  }

  @override
  Future<List<RequestModel>> getAllRequests() async {
    final auth = AuthManager.instance;
    final user = auth.currentUser;
    Query<Map<String, dynamic>> query = _collection;

    // For technicians, filter at the Firestore level - only load assigned requests
    if (user != null &&
        AuthManager.normalizeRoleId(user.role.id) == 'technician') {
      query = query.where('assignedTechnicianId', isEqualTo: user.id);
    } else if (user != null &&
        !auth.hasPermission(AppPermission.viewAllRequests)) {
      // For employees without viewAllRequests permission, only load their own requests
      query = query.where('createdByEmail', isEqualTo: user.email);
    }

    final snap = await query.get();
    final now = DateTime.now();
    var requests = snap.docs.map(RequestModel.fromFirestore).toList()
      ..sort((a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now));

    return List.unmodifiable(requests);
  }

  Future<RequestModel?> getRequestById(String requestId) async {
    final doc = await _collection.doc(requestId).get();
    if (!doc.exists) return null;
    return RequestModel.fromFirestore(doc);
  }

  @override
  Future<void> addRequest(RequestModel request) async {
    final timeline = request.timeline.isNotEmpty
        ? request.timeline
        : [
            RequestTimelineEntry(
              status: request.status,
              label: 'Request submitted',
              actor: request.effectiveEmployeeName,
              timestamp: request.createdAt ?? DateTime.now(),
            ),
          ];
    await _collection
        .doc(request.id)
        .set(request.copyWith(timeline: timeline).toFirestore());
    await FirebaseFirestore.instance.collection('notifications').add({
      'title': 'New request ${request.code}'.trim(),
      'body': '${request.title} · ${request.effectiveEquipmentLocation}',
      'type': 'new_request',
      'requestId': request.id,
      'audiences': [NotificationService.roleTopic('facility_manager')],
      'readBy': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> updateStatus(String requestId, RequestStatus status) async {
    if (status != RequestStatus.inProgress) {
      throw StateError(
        'Use the workflow-specific request methods for this status change.',
      );
    }

    final ref = _collection.doc(requestId);
    final snap = await ref.get();
    if (!snap.exists) throw StateError('Request not found.');
    final data = snap.data();
    final existing = RequestModel.fromFirestore(snap);
    if (existing.status == status) return;
    if (existing.status != RequestStatus.assigned) {
      throw StateError('Only assigned tasks can be started.');
    }

    final nextTimeline = _appendTimeline(
      existing,
      status: status,
      label: RequestModel.labelForStatus(status),
    );
    await ref.update({
      'status': status.name,
      'resolvedAt': null,
      'updatedBy': AuthManager.instance.currentUser?.email,
      'timeline': nextTimeline.map((e) => e.toMap()).toList(),
    });
    await _notifyRequester(requestId, status, data);
  }

  Future<void> approveRequest(RequestModel request) async {
    if (request.status != RequestStatus.newRequest) {
      throw StateError('Only new requests can be approved.');
    }
    final ref = _collection.doc(request.id);
    final nextTimeline = _appendTimeline(
      request,
      status: RequestStatus.approved,
      label: 'Approved',
    );
    await ref.update({
      'status': RequestStatus.approved.name,
      'updatedBy': AuthManager.instance.currentUser?.email,
      'timeline': nextTimeline.map((e) => e.toMap()).toList(),
    });
    final snap = await ref.get();
    await _notifyRequester(request.id, RequestStatus.approved, snap.data());
  }

  Future<void> rejectRequest(RequestModel request, String reason) async {
    if (request.status != RequestStatus.newRequest) {
      throw StateError('Only new requests can be rejected.');
    }
    final cleanReason = reason.trim();
    final ref = _collection.doc(request.id);
    final nextTimeline = _appendTimeline(
      request,
      status: RequestStatus.rejected,
      label: 'Rejected',
      note: cleanReason,
    );
    await ref.update({
      'status': RequestStatus.rejected.name,
      'rejectionReason': cleanReason,
      'updatedBy': AuthManager.instance.currentUser?.email,
      'timeline': nextTimeline.map((e) => e.toMap()).toList(),
    });
    final snap = await ref.get();
    await _notifyRequester(
      request.id,
      RequestStatus.rejected,
      snap.data(),
      reason: cleanReason,
    );
  }

  Future<void> assignTechnician(
    RequestModel request, {
    required String technicianId,
    required String technicianName,
    required String technicianEmail,
  }) async {
    if (request.status != RequestStatus.approved) {
      throw StateError('Only approved requests can be assigned.');
    }
    final ref = _collection.doc(request.id);
    final nextTimeline = _appendTimeline(
      request,
      status: RequestStatus.assigned,
      label: 'Assigned',
      note: 'Assigned to $technicianName',
    );
    await ref.update({
      'status': RequestStatus.assigned.name,
      'assignedTechnicianId': technicianId,
      'assignedTechnicianName': technicianName,
      'assignedTechnicianEmail': technicianEmail,
      'assignedAt': FieldValue.serverTimestamp(),
      'updatedBy': AuthManager.instance.currentUser?.email,
      'timeline': nextTimeline.map((e) => e.toMap()).toList(),
    });
    final snap = await ref.get();
    await _notifyRequester(request.id, RequestStatus.assigned, snap.data());
    await _notifyUser(
      email: technicianEmail,
      requestId: request.id,
      title: 'New task assigned ${request.code}'.trim(),
      body: '${request.title} · ${request.effectiveEquipmentLocation}',
      type: 'task_assigned',
    );
  }

  Future<void> approveReview(RequestModel request) async {
    if (request.status != RequestStatus.awaitingReview) {
      throw StateError('Only work awaiting review can be approved.');
    }
    final ref = _collection.doc(request.id);
    final nextTimeline = _appendTimeline(
      request,
      status: RequestStatus.completed,
      label: 'Completed',
      note: 'Work review approved',
    );
    await ref.update({
      'status': RequestStatus.completed.name,
      'resolvedAt': FieldValue.serverTimestamp(),
      'reviewedAt': FieldValue.serverTimestamp(),
      'reviewedBy': _actorLabel,
      'updatedBy': AuthManager.instance.currentUser?.email,
      'timeline': nextTimeline.map((e) => e.toMap()).toList(),
    });

    if (request.equipmentId != null && request.equipmentId!.trim().isNotEmpty) {
      await FirebaseFirestore.instance
          .collection('equipment')
          .doc(request.equipmentId)
          .set({
            'lastServiced': FieldValue.serverTimestamp(),
            'status': 'operational',
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    }

    final snap = await ref.get();
    await _notifyRequester(request.id, RequestStatus.completed, snap.data());
    final techEmail = request.assignedTechnicianEmail;
    if (techEmail != null && techEmail.trim().isNotEmpty) {
      await _notifyUser(
        email: techEmail,
        requestId: request.id,
        title: 'Task completed ${request.code}'.trim(),
        body: 'Work review approved',
        type: 'request_completed',
      );
    }
  }

  Future<void> returnForRework(RequestModel request, String reason) async {
    if (request.status != RequestStatus.awaitingReview) {
      throw StateError('Only work awaiting review can be returned.');
    }
    final cleanReason = reason.trim();
    final ref = _collection.doc(request.id);
    final nextTimeline = _appendTimeline(
      request,
      status: RequestStatus.inProgress,
      label: 'Returned for rework',
      note: cleanReason,
    );
    await ref.update({
      'status': RequestStatus.inProgress.name,
      'reworkReason': cleanReason,
      'reviewedAt': FieldValue.serverTimestamp(),
      'reviewedBy': _actorLabel,
      'updatedBy': AuthManager.instance.currentUser?.email,
      'timeline': nextTimeline.map((e) => e.toMap()).toList(),
    });

    final techEmail = request.assignedTechnicianEmail;
    if (techEmail != null && techEmail.trim().isNotEmpty) {
      await _notifyUser(
        email: techEmail,
        requestId: request.id,
        title: 'Task returned for rework ${request.code}'.trim(),
        body: cleanReason,
        type: 'rework_requested',
      );
    }
  }

  Future<void> submitReview(
    RequestModel request, {
    required String inspectionResults,
    required String workDone,
    List<SparePartUsage> spareParts = const [],
    String? technicianNotes,
  }) async {
    if (request.status != RequestStatus.inProgress &&
        request.status != RequestStatus.awaitingReview) {
      throw StateError(
        'Only in-progress or awaiting-review tasks can be submitted.',
      );
    }

    final cleanInspection = inspectionResults.trim();
    final cleanWork = workDone.trim();
    final cleanNotes = (technicianNotes ?? '').trim();
    final parts = spareParts
        .where((p) => p.name.trim().isNotEmpty)
        .map((p) => SparePartUsage(name: p.name.trim(), quantity: p.quantity))
        .toList();

    final ref = _collection.doc(request.id);
    final nextTimeline = _appendTimeline(
      request,
      status: RequestStatus.awaitingReview,
      label: 'Submitted for review',
      note: 'Work submitted for manager approval',
    );
    await ref.update({
      'status': RequestStatus.awaitingReview.name,
      'inspectionResults': cleanInspection,
      'workDone': cleanWork,
      'spareParts': parts.map((p) => p.toMap()).toList(),
      'technicianNotes': cleanNotes.isEmpty ? null : cleanNotes,
      'reworkReason': null,
      'updatedBy': AuthManager.instance.currentUser?.email,
      'timeline': nextTimeline.map((e) => e.toMap()).toList(),
    });
    await FirebaseFirestore.instance.collection('notifications').add({
      'title': 'Work submitted for review ${request.code}'.trim(),
      'body': '${request.title} · ${request.effectiveEquipmentLocation}',
      'type': 'work_submitted',
      'requestId': request.id,
      'audiences': [NotificationService.roleTopic('facility_manager')],
      'readBy': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  List<RequestTimelineEntry> _appendTimeline(
    RequestModel? existing, {
    required RequestStatus status,
    required String label,
    String? note,
  }) {
    final base = existing != null
        ? List<RequestTimelineEntry>.from(existing.effectiveTimeline)
        : <RequestTimelineEntry>[];
    base.add(
      RequestTimelineEntry(
        status: status,
        label: label,
        note: note,
        actor: _actorLabel,
        timestamp: DateTime.now(),
      ),
    );
    return base;
  }

  Future<void> _notifyUser({
    required String email,
    required String requestId,
    required String title,
    required String body,
    required String type,
  }) async {
    if (email.trim().isEmpty) return;
    await FirebaseFirestore.instance.collection('notifications').add({
      'title': title,
      'body': body,
      'type': type,
      'requestId': requestId,
      'audiences': [NotificationService.userTopic(email)],
      'readBy': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// In-app notification for the person who opened the request.
  /// Push delivery is handled by functions/index.js.
  Future<void> _notifyRequester(
    String requestId,
    RequestStatus status,
    Map<String, dynamic>? data, {
    String? reason,
  }) async {
    final email = data?['createdByEmail'] as String?;
    if (email == null || email.trim().isEmpty) return;
    final message = _requesterMessage(
      status,
      code: data?['code'] as String? ?? '',
      title: data?['title'] as String? ?? 'your request',
      reason: reason,
    );
    if (message == null) return;

    await FirebaseFirestore.instance.collection('notifications').add({
      'title': message.title,
      'body': message.body,
      'type': message.type,
      'requestId': requestId,
      'audiences': [NotificationService.userTopic(email)],
      'readBy': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  _RequesterMessage? _requesterMessage(
    RequestStatus status, {
    required String code,
    required String title,
    String? reason,
  }) {
    final label = code.trim().isEmpty ? 'Request' : 'Request $code';
    switch (status) {
      case RequestStatus.approved:
        return _RequesterMessage(
          title: '$label approved',
          body: '"$title" was approved and is awaiting technician assignment.',
          type: 'request_approved',
        );
      case RequestStatus.assigned:
        return _RequesterMessage(
          title: '$label accepted',
          body: '"$title" was assigned to a technician.',
          type: 'request_accepted',
        );
      case RequestStatus.rejected:
        return _RequesterMessage(
          title: '$label rejected',
          body: reason != null && reason.isNotEmpty
              ? '"$title" was rejected: $reason'
              : '"$title" was rejected.',
          type: 'request_rejected',
        );
      case RequestStatus.completed:
        return _RequesterMessage(
          title: '$label completed',
          body: '"$title" has been completed.',
          type: 'request_completed',
        );
      case RequestStatus.newRequest:
      case RequestStatus.awaitingReview:
      case RequestStatus.inProgress:
        return null;
    }
  }

  @override
  Future<Map<String, int>> getRequestMetrics() async {
    final requests = await getAllRequests();
    final activeCount = requests
        .where(
          (r) =>
              r.status != RequestStatus.completed &&
              r.status != RequestStatus.rejected,
        )
        .length;
    final inProgressCount = requests
        .where((r) => r.status == RequestStatus.inProgress)
        .length;
    final completedCount = requests
        .where((r) => r.status == RequestStatus.completed)
        .length;

    return {
      'open': activeCount,
      'inProgress': inProgressCount,
      'resolved': completedCount,
    };
  }
}

class _RequesterMessage {
  final String title;
  final String body;
  final String type;

  const _RequesterMessage({
    required this.title,
    required this.body,
    required this.type,
  });
}
