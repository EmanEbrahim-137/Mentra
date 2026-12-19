import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum RequestStatus {
  newRequest,
  approved,
  rejected,
  assigned,
  inProgress,
  awaitingReview,
  completed,
}

class SparePartUsage {
  final String name;
  final int quantity;

  const SparePartUsage({required this.name, required this.quantity});

  factory SparePartUsage.fromMap(Map<String, dynamic> map) {
    final qty = map['quantity'];
    return SparePartUsage(
      name: (map['name'] as String?) ?? '',
      quantity: qty is int ? qty : int.tryParse('$qty') ?? 1,
    );
  }

  Map<String, dynamic> toMap() => {'name': name, 'quantity': quantity};
}

class RequestTimelineEntry {
  final RequestStatus status;
  final String label;
  final String? note;
  final String? actor;
  final DateTime timestamp;

  const RequestTimelineEntry({
    required this.status,
    required this.label,
    this.note,
    this.actor,
    required this.timestamp,
  });

  factory RequestTimelineEntry.fromMap(Map<String, dynamic> map) {
    final status = RequestModel.parseStatus(map['status'] as String?);
    final rawTs = map['timestamp'];
    DateTime ts = DateTime.now();
    if (rawTs is Timestamp) {
      ts = rawTs.toDate();
    } else if (rawTs is DateTime) {
      ts = rawTs;
    } else if (rawTs is String) {
      ts = DateTime.tryParse(rawTs) ?? ts;
    }
    return RequestTimelineEntry(
      status: status,
      label: (map['label'] as String?) ?? RequestModel.labelForStatus(status),
      note: map['note'] as String?,
      actor: map['actor'] as String?,
      timestamp: ts,
    );
  }

  Map<String, dynamic> toMap() => {
    'status': status.name,
    'label': label,
    if (note != null && note!.isNotEmpty) 'note': note,
    if (actor != null && actor!.isNotEmpty) 'actor': actor,
    'timestamp': Timestamp.fromDate(timestamp),
  };
}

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
  final String? createdByDepartment;

  // Equipment fields
  final String? equipmentId;
  final String? equipmentName;
  final String? equipmentCode;
  final String? equipmentDepartment;
  final String? equipmentLocation;

  // Assignment & workflow fields
  final String? assignedTechnicianId;
  final String? assignedTechnicianName;
  final String? assignedTechnicianEmail;
  final DateTime? assignedAt;
  final String? rejectionReason;
  final String? reworkReason;

  // Review details submitted by technician
  final String? inspectionResults;
  final String? workDone;
  final List<SparePartUsage> spareParts;
  final String? technicianNotes;
  final String? reviewedBy;
  final DateTime? reviewedAt;

  final List<RequestTimelineEntry> timeline;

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
    this.createdByDepartment,
    this.equipmentId,
    this.equipmentName,
    this.equipmentCode,
    this.equipmentDepartment,
    this.equipmentLocation,
    this.assignedTechnicianId,
    this.assignedTechnicianName,
    this.assignedTechnicianEmail,
    this.assignedAt,
    this.rejectionReason,
    this.reworkReason,
    this.inspectionResults,
    this.workDone,
    this.spareParts = const [],
    this.technicianNotes,
    this.reviewedBy,
    this.reviewedAt,
    this.timeline = const [],
  });

  static RequestStatus parseStatus(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'new':
      case 'newrequest':
      case 'new_request':
        return RequestStatus.newRequest;
      case 'approved':
        return RequestStatus.approved;
      case 'rejected':
        return RequestStatus.rejected;
      case 'assigned':
        return RequestStatus.assigned;
      case 'inprogress':
      case 'in_progress':
        return RequestStatus.inProgress;
      case 'awaitingreview':
      case 'awaiting_review':
        return RequestStatus.awaitingReview;
      case 'completed':
      case 'resolved':
        return RequestStatus.completed;
      default:
        return RequestStatus.newRequest;
    }
  }

  static DateTime? _parseDate(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  factory RequestModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const {};
    final category = data['category'] as String?;
    final rawParts = data['spareParts'] as List? ?? const [];
    final rawTimeline = data['timeline'] as List? ?? const [];

    return RequestModel(
      id: doc.id,
      code: data['code'] as String? ?? '',
      title: data['title'] as String? ?? '',
      location: data['location'] as String? ?? '',
      timeAgo: '',
      createdAt: _parseDate(data['createdAt']),
      resolvedAt: _parseDate(data['resolvedAt']),
      status: parseStatus(data['status'] as String?),
      icon: categoryIcons[category] ?? Icons.build_outlined,
      category: category,
      priority: data['priority'] as String?,
      description: data['description'] as String?,
      createdByEmail: data['createdByEmail'] as String?,
      createdByName: data['createdByName'] as String?,
      createdByDepartment: data['createdByDepartment'] as String?,
      equipmentId: data['equipmentId'] as String?,
      equipmentName: data['equipmentName'] as String?,
      equipmentCode: data['equipmentCode'] as String?,
      equipmentDepartment: data['equipmentDepartment'] as String?,
      equipmentLocation: data['equipmentLocation'] as String?,
      assignedTechnicianId: data['assignedTechnicianId'] as String?,
      assignedTechnicianName: data['assignedTechnicianName'] as String?,
      assignedTechnicianEmail: data['assignedTechnicianEmail'] as String?,
      assignedAt: _parseDate(data['assignedAt']),
      rejectionReason: data['rejectionReason'] as String?,
      reworkReason: data['reworkReason'] as String?,
      inspectionResults: data['inspectionResults'] as String?,
      workDone: data['workDone'] as String?,
      spareParts: rawParts
          .whereType<Map>()
          .map((m) => SparePartUsage.fromMap(Map<String, dynamic>.from(m)))
          .toList(),
      technicianNotes: data['technicianNotes'] as String?,
      reviewedBy: data['reviewedBy'] as String?,
      reviewedAt: _parseDate(data['reviewedAt']),
      timeline: rawTimeline
          .whereType<Map>()
          .map(
            (m) => RequestTimelineEntry.fromMap(Map<String, dynamic>.from(m)),
          )
          .toList(),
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
      if (createdByDepartment != null)
        'createdByDepartment': createdByDepartment,
      if (equipmentId != null) 'equipmentId': equipmentId,
      if (equipmentName != null) 'equipmentName': equipmentName,
      if (equipmentCode != null) 'equipmentCode': equipmentCode,
      if (equipmentDepartment != null)
        'equipmentDepartment': equipmentDepartment,
      if (equipmentLocation != null) 'equipmentLocation': equipmentLocation,
      if (assignedTechnicianId != null)
        'assignedTechnicianId': assignedTechnicianId,
      if (assignedTechnicianName != null)
        'assignedTechnicianName': assignedTechnicianName,
      if (assignedTechnicianEmail != null)
        'assignedTechnicianEmail': assignedTechnicianEmail,
      if (assignedAt != null) 'assignedAt': Timestamp.fromDate(assignedAt!),
      if (rejectionReason != null) 'rejectionReason': rejectionReason,
      if (reworkReason != null) 'reworkReason': reworkReason,
      if (inspectionResults != null) 'inspectionResults': inspectionResults,
      if (workDone != null) 'workDone': workDone,
      if (spareParts.isNotEmpty)
        'spareParts': spareParts.map((p) => p.toMap()).toList(),
      if (technicianNotes != null) 'technicianNotes': technicianNotes,
      if (reviewedBy != null) 'reviewedBy': reviewedBy,
      if (reviewedAt != null) 'reviewedAt': Timestamp.fromDate(reviewedAt!),
      if (timeline.isNotEmpty)
        'timeline': timeline.map((e) => e.toMap()).toList(),
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'resolvedAt': resolvedAt != null ? Timestamp.fromDate(resolvedAt!) : null,
    };
  }

  RequestModel copyWith({
    String? id,
    String? code,
    String? title,
    String? location,
    String? timeAgo,
    DateTime? createdAt,
    DateTime? resolvedAt,
    RequestStatus? status,
    IconData? icon,
    String? category,
    String? priority,
    String? description,
    String? createdByEmail,
    String? createdByName,
    String? createdByDepartment,
    String? equipmentId,
    String? equipmentName,
    String? equipmentCode,
    String? equipmentDepartment,
    String? equipmentLocation,
    String? assignedTechnicianId,
    String? assignedTechnicianName,
    String? assignedTechnicianEmail,
    DateTime? assignedAt,
    String? rejectionReason,
    String? reworkReason,
    String? inspectionResults,
    String? workDone,
    List<SparePartUsage>? spareParts,
    String? technicianNotes,
    String? reviewedBy,
    DateTime? reviewedAt,
    List<RequestTimelineEntry>? timeline,
  }) {
    return RequestModel(
      id: id ?? this.id,
      code: code ?? this.code,
      title: title ?? this.title,
      location: location ?? this.location,
      timeAgo: timeAgo ?? this.timeAgo,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      status: status ?? this.status,
      icon: icon ?? this.icon,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      description: description ?? this.description,
      createdByEmail: createdByEmail ?? this.createdByEmail,
      createdByName: createdByName ?? this.createdByName,
      createdByDepartment: createdByDepartment ?? this.createdByDepartment,
      equipmentId: equipmentId ?? this.equipmentId,
      equipmentName: equipmentName ?? this.equipmentName,
      equipmentCode: equipmentCode ?? this.equipmentCode,
      equipmentDepartment: equipmentDepartment ?? this.equipmentDepartment,
      equipmentLocation: equipmentLocation ?? this.equipmentLocation,
      assignedTechnicianId: assignedTechnicianId ?? this.assignedTechnicianId,
      assignedTechnicianName:
          assignedTechnicianName ?? this.assignedTechnicianName,
      assignedTechnicianEmail:
          assignedTechnicianEmail ?? this.assignedTechnicianEmail,
      assignedAt: assignedAt ?? this.assignedAt,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      reworkReason: reworkReason ?? this.reworkReason,
      inspectionResults: inspectionResults ?? this.inspectionResults,
      workDone: workDone ?? this.workDone,
      spareParts: spareParts ?? this.spareParts,
      technicianNotes: technicianNotes ?? this.technicianNotes,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      timeline: timeline ?? this.timeline,
    );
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

  String get priorityLabel {
    final p = (priority ?? '').trim();
    return p.isEmpty ? 'Medium' : p;
  }

  Color get priorityBackgroundColor {
    switch (priorityLabel.toLowerCase()) {
      case 'urgent':
        return const Color(0xFFFDE8E4);
      case 'high':
        return const Color(0xFFFFF3E0);
      case 'low':
        return const Color(0xFFF0F4F2);
      case 'medium':
      default:
        return const Color(0xFFEAF2F8);
    }
  }

  Color get priorityTextColor {
    switch (priorityLabel.toLowerCase()) {
      case 'urgent':
        return const Color(0xFFB42318);
      case 'high':
        return const Color(0xFFB85C00);
      case 'low':
        return const Color(0xFF4A6157);
      case 'medium':
      default:
        return const Color(0xFF3B739E);
    }
  }

  String get effectiveEquipmentName =>
      (equipmentName != null && equipmentName!.trim().isNotEmpty)
      ? equipmentName!
      : (category != null && category!.trim().isNotEmpty ? category! : title);

  String get effectiveEquipmentCode =>
      (equipmentCode != null && equipmentCode!.trim().isNotEmpty)
      ? equipmentCode!
      : '—';

  String get effectiveEquipmentDepartment =>
      (equipmentDepartment != null && equipmentDepartment!.trim().isNotEmpty)
      ? equipmentDepartment!
      : (category ?? 'General');

  String get effectiveEquipmentLocation =>
      (equipmentLocation != null && equipmentLocation!.trim().isNotEmpty)
      ? equipmentLocation!
      : (location.isNotEmpty ? location : '—');

  String get effectiveEmployeeName =>
      (createdByName != null && createdByName!.trim().isNotEmpty)
      ? createdByName!
      : (createdByEmail ?? 'Employee');

  String get effectiveEmployeeDepartment =>
      (createdByDepartment != null && createdByDepartment!.trim().isNotEmpty)
      ? createdByDepartment!
      : 'General';

  List<RequestTimelineEntry> get effectiveTimeline {
    if (timeline.isNotEmpty) {
      final sorted = List<RequestTimelineEntry>.from(timeline)
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
      return sorted;
    }
    final created = createdAt ?? DateTime.now();
    final entries = <RequestTimelineEntry>[
      RequestTimelineEntry(
        status: RequestStatus.newRequest,
        label: 'Request submitted',
        actor: effectiveEmployeeName,
        timestamp: created,
      ),
    ];
    if (status == RequestStatus.rejected) {
      entries.add(
        RequestTimelineEntry(
          status: RequestStatus.rejected,
          label: 'Rejected',
          note: rejectionReason,
          timestamp: resolvedAt ?? created,
        ),
      );
      return entries;
    }
    if (status.index >= RequestStatus.approved.index &&
        status != RequestStatus.newRequest) {
      entries.add(
        RequestTimelineEntry(
          status: RequestStatus.approved,
          label: 'Approved',
          timestamp: assignedAt ?? created,
        ),
      );
    }
    if (status.index >= RequestStatus.assigned.index) {
      entries.add(
        RequestTimelineEntry(
          status: RequestStatus.assigned,
          label: 'Assigned',
          note: assignedTechnicianName != null
              ? 'Technician: $assignedTechnicianName'
              : null,
          timestamp: assignedAt ?? created,
        ),
      );
    }
    if (status.index >= RequestStatus.inProgress.index) {
      entries.add(
        RequestTimelineEntry(
          status: RequestStatus.inProgress,
          label: 'In progress',
          note: reworkReason != null ? 'Rework: $reworkReason' : null,
          timestamp: assignedAt ?? created,
        ),
      );
    }
    if (status.index >= RequestStatus.awaitingReview.index) {
      entries.add(
        RequestTimelineEntry(
          status: RequestStatus.awaitingReview,
          label: 'Awaiting review',
          timestamp: resolvedAt ?? created,
        ),
      );
    }
    if (status == RequestStatus.completed) {
      entries.add(
        RequestTimelineEntry(
          status: RequestStatus.completed,
          label: 'Completed',
          actor: reviewedBy,
          timestamp: reviewedAt ?? resolvedAt ?? created,
        ),
      );
    }
    return entries;
  }

  String get statusLabel => labelForStatus(status);

  static String labelForStatus(RequestStatus status) {
    switch (status) {
      case RequestStatus.newRequest:
        return 'New';
      case RequestStatus.approved:
        return 'Approved';
      case RequestStatus.rejected:
        return 'Rejected';
      case RequestStatus.assigned:
        return 'Assigned';
      case RequestStatus.inProgress:
        return 'In progress';
      case RequestStatus.awaitingReview:
        return 'Awaiting review';
      case RequestStatus.completed:
        return 'Completed';
    }
  }

  Color get statusBackgroundColor {
    switch (status) {
      case RequestStatus.newRequest:
        return const Color(0xFFEAF2F8);
      case RequestStatus.approved:
        return const Color(0xFFE6F4F1);
      case RequestStatus.rejected:
        return const Color(0xFFFDE8E4);
      case RequestStatus.assigned:
        return const Color(0xFFF2EFFB);
      case RequestStatus.inProgress:
        return const Color(0xFFFFF3E0);
      case RequestStatus.awaitingReview:
        return const Color(0xFFFDF3E7);
      case RequestStatus.completed:
        return const Color(0xFFE8F5EE);
    }
  }

  Color get statusTextColor {
    switch (status) {
      case RequestStatus.newRequest:
        return const Color(0xFF2B6CB0);
      case RequestStatus.approved:
        return const Color(0xFF1F7A6B);
      case RequestStatus.rejected:
        return const Color(0xFFB42318);
      case RequestStatus.assigned:
        return const Color(0xFF6B54A6);
      case RequestStatus.inProgress:
        return const Color(0xFFB85C00);
      case RequestStatus.awaitingReview:
        return const Color(0xFFB8722E);
      case RequestStatus.completed:
        return const Color(0xFF2E7D5B);
    }
  }
}
