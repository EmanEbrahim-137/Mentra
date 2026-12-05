import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum EquipmentStatus {
  operational,
  underMaintenance,
  outOfService,
}

class EquipmentModel {
  final String id;
  final String name;
  final String assetCode;
  final String category;
  final String department;
  final String location;
  final DateTime? installDate;
  final EquipmentStatus status;
  final DateTime? lastServiced;
  final IconData icon;

  static const Map<String, IconData> categoryIcons = {
    'Air conditioning': Icons.ac_unit_rounded,
    'Electrical': Icons.electrical_services_rounded,
    'Plumbing': Icons.water_drop_outlined,
    'Elevators & doors': Icons.apartment_rounded,
    'General facility': Icons.business_rounded,
    'Safety & Fire': Icons.local_fire_department_outlined,
    'IT & Network': Icons.router_outlined,
  };

  const EquipmentModel({
    required this.id,
    required this.name,
    required this.assetCode,
    required this.category,
    required this.department,
    required this.location,
    this.installDate,
    required this.status,
    this.lastServiced,
    IconData? icon,
  }) : icon = icon ?? Icons.precision_manufacturing_outlined;

  factory EquipmentModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const {};
    final category = (data['category'] as String?) ?? 'General facility';
    return EquipmentModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      assetCode: data['assetCode'] as String? ?? '',
      category: category,
      department: data['department'] as String? ?? '',
      location: data['location'] as String? ?? '',
      installDate: _parseDate(data['installDate']),
      status: parseStatus(data['status'] as String?),
      lastServiced: _parseDate(data['lastServiced']),
      icon: categoryIcons[category] ?? Icons.precision_manufacturing_outlined,
    );
  }

  static EquipmentStatus parseStatus(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'undermaintenance':
      case 'under_maintenance':
      case 'under maintenance':
        return EquipmentStatus.underMaintenance;
      case 'outofservice':
      case 'out_of_service':
      case 'out of service':
      case 'retired':
        return EquipmentStatus.outOfService;
      case 'operational':
      case 'available':
      case 'inuse':
      default:
        return EquipmentStatus.operational;
    }
  }

  static DateTime? _parseDate(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'assetCode': assetCode,
      'category': category,
      'department': department,
      'location': location,
      'installDate':
          installDate != null ? Timestamp.fromDate(installDate!) : null,
      'status': status.name,
      'lastServiced':
          lastServiced != null ? Timestamp.fromDate(lastServiced!) : null,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  EquipmentModel copyWith({
    String? id,
    String? name,
    String? assetCode,
    String? category,
    String? department,
    String? location,
    DateTime? installDate,
    EquipmentStatus? status,
    DateTime? lastServiced,
    IconData? icon,
  }) {
    final nextCategory = category ?? this.category;
    return EquipmentModel(
      id: id ?? this.id,
      name: name ?? this.name,
      assetCode: assetCode ?? this.assetCode,
      category: nextCategory,
      department: department ?? this.department,
      location: location ?? this.location,
      installDate: installDate ?? this.installDate,
      status: status ?? this.status,
      lastServiced: lastServiced ?? this.lastServiced,
      icon:
          icon ??
          categoryIcons[nextCategory] ??
          Icons.precision_manufacturing_outlined,
    );
  }

  String get statusLabel => labelForStatus(status);

  static String labelForStatus(EquipmentStatus s) {
    switch (s) {
      case EquipmentStatus.operational:
        return 'Operational';
      case EquipmentStatus.underMaintenance:
        return 'Under maintenance';
      case EquipmentStatus.outOfService:
        return 'Out of service';
    }
  }

  Color get statusColor {
    switch (status) {
      case EquipmentStatus.operational:
        return const Color(0xFF2E7D5B);
      case EquipmentStatus.underMaintenance:
        return const Color(0xFFB8722E);
      case EquipmentStatus.outOfService:
        return const Color(0xFFB42318);
    }
  }

  Color get statusBackgroundColor {
    switch (status) {
      case EquipmentStatus.operational:
        return const Color(0xFFE8F5EE);
      case EquipmentStatus.underMaintenance:
        return const Color(0xFFFDF3E7);
      case EquipmentStatus.outOfService:
        return const Color(0xFFFDE8E4);
    }
  }
}
