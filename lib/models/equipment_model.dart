import 'package:flutter/material.dart';

enum EquipmentStatus {
  available,
  inUse,
  underMaintenance,
  retired,
}

class EquipmentModel {
  final String id;
  final String name;
  final String category;
  final String location;
  final String assetCode;
  final EquipmentStatus status;
  final IconData icon;
  final String? lastServiced;

  const EquipmentModel({
    required this.id,
    required this.name,
    required this.category,
    required this.location,
    required this.assetCode,
    required this.status,
    required this.icon,
    this.lastServiced,
  });

  String get statusLabel {
    switch (status) {
      case EquipmentStatus.available:
        return 'Available';
      case EquipmentStatus.inUse:
        return 'In use';
      case EquipmentStatus.underMaintenance:
        return 'Under maintenance';
      case EquipmentStatus.retired:
        return 'Retired';
    }
  }

  Color get statusColor {
    switch (status) {
      case EquipmentStatus.available:
        return const Color(0xFF2E7D5B);
      case EquipmentStatus.inUse:
        return const Color(0xFF3B739E);
      case EquipmentStatus.underMaintenance:
        return const Color(0xFFB8722E);
      case EquipmentStatus.retired:
        return const Color(0xFF7D8E87);
    }
  }

  Color get statusBackgroundColor {
    switch (status) {
      case EquipmentStatus.available:
        return const Color(0xFFE8F5EE);
      case EquipmentStatus.inUse:
        return const Color(0xFFEAF2F8);
      case EquipmentStatus.underMaintenance:
        return const Color(0xFFFDF3E7);
      case EquipmentStatus.retired:
        return const Color(0xFFF0F4F2);
    }
  }
}
