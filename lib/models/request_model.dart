import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum RequestStatus { awaitingReview, inProgress, assigned, resolved, rejected }

class RequestModel {
  final String id;
  final String code;
  final String title;
  final String location;
  final String timeAgo;
  final DateTime? createdAt;
  final DateTime? resolvedAt;
  final RequestStatus status;
  final IconData icon;
  final String? category;
  final String? priority;
  final String? description;
  final String? createdByEmail;
  final String? createdByName;

  static const Map<String, IconData> categoryIcons = {
    'Air conditioning': Icons.ac_unit_rounded,
    'Electrical': Icons.electrical_services_rounded,
    'Plumbing': Icons.water_drop_outlined,
    'Elevators & doors': Icons.apartment_rounded,
    'General facility': Icons.business_rounded,
  };

  const RequestModel({
    required this.id,
    required this.code,
    required this.title,
    required this.location,
    required this.timeAgo,
    this.createdAt,
    this.resolvedAt,
    required this.status,
    required this.icon,
    this.category,
    this.priority,
    this.description,
    this.createdByEmail,
    this.createdByName,
  });

  factory RequestModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const {};
    final category = data['category'] as String?;
    return RequestModel(
      id: doc.id,
      code: data['code'] as String? ?? '',
      title: data['title'] as String? ?? '',
      location: data['location'] as String? ?? '',
      timeAgo: '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      resolvedAt: (data['resolvedAt'] as Timestamp?)?.toDate(),
      status: RequestStatus.values.firstWhere(
        (s) => s.name == data['status'],
        orElse: () => RequestStatus.awaitingReview,
      ),
      icon: categoryIcons[category] ?? Icons.build_outlined,
      category: category,
      priority: data['priority'] as String?,
      description: data['description'] as String?,
      createdByEmail: data['createdByEmail'] as String?,
      createdByName: data['createdByName'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'code': code,
      'title': title,
      'location': location,
      'status': status.name,
      'category': category,
      'priority': priority,
      'description': description,
      'createdByEmail': createdByEmail,
      'createdByName': createdByName,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'resolvedAt': resolvedAt != null ? Timestamp.fromDate(resolvedAt!) : null,
    };
  }

  String get timeAgoText {
    final c = createdAt;
    if (c == null) return timeAgo;
    final d = DateTime.now().difference(c);
    if (d.inMinutes < 1) return 'Just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} hr ago';
    if (d.inDays == 1) return 'Yesterday';
    return '${d.inDays} days ago';
  }

  String get statusLabel {
    switch (status) {
      case RequestStatus.awaitingReview:
        return 'Awaiting review';
      case RequestStatus.inProgress:
        return 'In progress';
      case RequestStatus.assigned:
        return 'Assigned';
      case RequestStatus.resolved:
        return 'Resolved';
      case RequestStatus.rejected:
        return 'Rejected';
    }
  }

  Color get statusBackgroundColor {
    switch (status) {
      case RequestStatus.awaitingReview:
        return const Color(0xFFFDF3E7);
      case RequestStatus.inProgress:
        return const Color(0xFFEAF2F8);
      case RequestStatus.assigned:
        return const Color(0xFFF2EFFB);
      case RequestStatus.resolved:
        return const Color(0xFFE8F5EE);
      case RequestStatus.rejected:
        return const Color(0xFFFDE8E4);
    }
  }

  Color get statusTextColor {
    switch (status) {
      case RequestStatus.awaitingReview:
        return const Color(0xFFB8722E);
      case RequestStatus.inProgress:
        return const Color(0xFF3B739E);
      case RequestStatus.assigned:
        return const Color(0xFF6B54A6);
      case RequestStatus.resolved:
        return const Color(0xFF2E7D5B);
      case RequestStatus.rejected:
        return const Color(0xFFB42318);
    }
  }
}
