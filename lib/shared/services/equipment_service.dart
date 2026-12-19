import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/models/equipment_model.dart';
import '../../data/models/request_model.dart';

class EquipmentService {
  CollectionReference<Map<String, dynamic>> get _collection =>
      FirebaseFirestore.instance.collection('equipment');

  Future<List<EquipmentModel>> getAllEquipment() async {
    final snap = await _collection.get();
    final list = snap.docs.map(EquipmentModel.fromFirestore).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  Future<void> addEquipment(EquipmentModel equipment) async {
    final doc = equipment.id.isEmpty ? _collection.doc() : _collection.doc(equipment.id);
    await doc.set(equipment.copyWith(id: doc.id).toFirestore());
  }

  Future<void> updateEquipment(EquipmentModel equipment) async {
    await _collection.doc(equipment.id).set(
      equipment.toFirestore(),
      SetOptions(merge: true),
    );
  }

  Future<List<RequestModel>> getMaintenanceHistory(EquipmentModel equipment) async {
    final snap = await FirebaseFirestore.instance.collection('requests').get();
    final code = equipment.assetCode.trim().toLowerCase();
    final name = equipment.name.trim().toLowerCase();

    final matches = snap.docs.map(RequestModel.fromFirestore).where((r) {
      if (r.equipmentId != null && r.equipmentId == equipment.id) return true;
      if (code.isNotEmpty &&
          (r.equipmentCode ?? '').trim().toLowerCase() == code) {
        return true;
      }
      if (name.isNotEmpty &&
          (r.equipmentName ?? '').trim().toLowerCase() == name) {
        return true;
      }
      return false;
    }).toList();

    final now = DateTime.now();
    matches.sort((a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now));
    return matches;
  }
}
