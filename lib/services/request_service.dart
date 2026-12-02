import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/permission.dart';
import '../models/request_model.dart';
import 'auth_manager.dart';
import 'notification_service.dart';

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
    if (user != null && !auth.hasPermission(AppPermission.viewAllRequests)) {
      query = query.where('createdByEmail', isEqualTo: user.email);
    }
    final snap = await query.get();
    final now = DateTime.now();
    final requests = snap.docs.map(RequestModel.fromFirestore).toList()
      ..sort((a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now));
    return List.unmodifiable(requests);
  }

  @override
  Future<void> addRequest(RequestModel request) async {
    await _collection.doc(request.id).set(request.toFirestore());
  }

  @override
  Future<void> updateStatus(String requestId, RequestStatus status) async {
    final ref = _collection.doc(requestId);
    final snap = await ref.get();
    final data = snap.data();
    await ref.update({
      'status': status.name,
      'resolvedAt': status == RequestStatus.resolved
          ? FieldValue.serverTimestamp()
          : null,
      'updatedBy': AuthManager.instance.currentUser?.email,
    });
    await _notifyRequester(requestId, status, data);
  }

  /// In-app notification for the person who opened the request.
  /// Push delivery is handled by functions/index.js.
  Future<void> _notifyRequester(
    String requestId,
    RequestStatus status,
    Map<String, dynamic>? data,
  ) async {
    final email = data?['createdByEmail'] as String?;
    if (email == null || email.trim().isEmpty) return;
    final message = _requesterMessage(
      status,
      code: data?['code'] as String? ?? '',
      title: data?['title'] as String? ?? 'your request',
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
  }) {
    final label = code.trim().isEmpty ? 'Request' : 'Request $code';
    switch (status) {
      case RequestStatus.assigned:
        return _RequesterMessage(
          title: '$label accepted',
          body: '"$title" was accepted.',
          type: 'request_accepted',
        );
      case RequestStatus.rejected:
        return _RequesterMessage(
          title: '$label rejected',
          body: '"$title" was rejected.',
          type: 'request_rejected',
        );
      case RequestStatus.resolved:
        return _RequesterMessage(
          title: '$label completed',
          body: '"$title" has been completed.',
          type: 'request_completed',
        );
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
              r.status != RequestStatus.resolved &&
              r.status != RequestStatus.rejected,
        )
        .length;
    final inProgressCount = requests.where((r) => r.status == RequestStatus.inProgress).length;
    final resolvedCount = requests.where((r) => r.status == RequestStatus.resolved).length;

    return {
      'open': activeCount,
      'inProgress': inProgressCount,
      'resolved': resolvedCount,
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
