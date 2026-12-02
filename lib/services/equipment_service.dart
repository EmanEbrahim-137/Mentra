import 'package:flutter/material.dart';
import '../models/equipment_model.dart';

abstract class EquipmentService {
  Future<List<EquipmentModel>> getAllEquipment();
  Future<List<EquipmentModel>> getEquipmentByCategory(String category);
}

class EquipmentServiceImpl implements EquipmentService {
  static const List<EquipmentModel> _equipment = [
    EquipmentModel(
      id: '1',
      name: 'Main AC Chiller Unit',
      category: 'HVAC',
      location: 'Finance · Floor 3',
      assetCode: 'EQ-0041',
      status: EquipmentStatus.available,
      icon: Icons.ac_unit_rounded,
      lastServiced: '3 days ago',
    ),
    EquipmentModel(
      id: '2',
      name: 'Passenger Elevator',
      category: 'Elevators',
      location: 'Main Lobby · North Wing',
      assetCode: 'EQ-0028',
      status: EquipmentStatus.inUse,
      icon: Icons.apartment_rounded,
      lastServiced: '1 week ago',
    ),
    EquipmentModel(
      id: '3',
      name: 'Conference Room Screen',
      category: 'AV Equipment',
      location: 'Executive Room · Floor 4',
      assetCode: 'EQ-0053',
      status: EquipmentStatus.available,
      icon: Icons.tv_rounded,
      lastServiced: '2 weeks ago',
    ),
    EquipmentModel(
      id: '4',
      name: 'Water Cooler Dispenser',
      category: 'Plumbing',
      location: 'Cafeteria · Floor 1',
      assetCode: 'EQ-0019',
      status: EquipmentStatus.underMaintenance,
      icon: Icons.water_drop_outlined,
      lastServiced: 'Under service',
    ),
    EquipmentModel(
      id: '5',
      name: 'Office Printer XL',
      category: 'Office Equipment',
      location: 'Operations · Room 204',
      assetCode: 'EQ-0067',
      status: EquipmentStatus.available,
      icon: Icons.print_rounded,
      lastServiced: '5 days ago',
    ),
    EquipmentModel(
      id: '6',
      name: 'Server Room HVAC',
      category: 'HVAC',
      location: 'IT · Server Room B2',
      assetCode: 'EQ-0012',
      status: EquipmentStatus.inUse,
      icon: Icons.dns_rounded,
      lastServiced: 'Yesterday',
    ),
    EquipmentModel(
      id: '7',
      name: 'Emergency Generator',
      category: 'Electrical',
      location: 'Basement · Level 1',
      assetCode: 'EQ-0004',
      status: EquipmentStatus.available,
      icon: Icons.electrical_services_rounded,
      lastServiced: '10 days ago',
    ),
    EquipmentModel(
      id: '8',
      name: 'Lobby Security Door',
      category: 'Security',
      location: 'Main Lobby · Ground Floor',
      assetCode: 'EQ-0088',
      status: EquipmentStatus.underMaintenance,
      icon: Icons.sensor_door_outlined,
      lastServiced: 'Under service',
    ),
  ];

  @override
  Future<List<EquipmentModel>> getAllEquipment() async {
    return List.unmodifiable(_equipment);
  }

  @override
  Future<List<EquipmentModel>> getEquipmentByCategory(String category) async {
    if (category == 'All') return getAllEquipment();
    return _equipment.where((e) => e.category == category).toList();
  }
}
