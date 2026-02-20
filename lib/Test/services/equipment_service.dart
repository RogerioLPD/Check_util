import 'package:checkutil/Test/models/equipment.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class EquipmentService {
  static const String _key = 'equipment';
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<List<Equipment>> getEquipment() async {
    // Primeiro tenta buscar do cache local
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_key);

    if (data != null) {
      final List<dynamic> jsonList = json.decode(data);
      return jsonList.map((json) => Equipment.fromJson(json)).toList();
    }

    // Se não tiver cache, busca do Firestore
    final snapshot = await _firestore.collection('equipamentos').get();
    final List<Equipment> equipments = snapshot.docs.map((doc) {
      final json = doc.data();
      return Equipment(
        id: doc.id,
        name: json['name'] ?? '',
        type: json['type'] ?? '',
        location: json['location'] ?? '',
        status: _parseStatus(json['status']),
        lastMaintenanceDate:
            (json['lastMaintenanceDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
        nextMaintenanceDate:
            (json['nextMaintenanceDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
        serialNumber: json['serialNumber'] ?? '',
        manufacturer: json['manufacturer'] ?? '',
        createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        updatedAt: (json['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
    }).toList();

    // Salva no cache local
    await _saveEquipment(equipments);

    return equipments;
  }

  EquipmentStatus _parseStatus(String? status) {
    switch (status) {
      case 'operational':
        return EquipmentStatus.operational;
      case 'nonCompliant':
        return EquipmentStatus.nonCompliant;
      case 'maintenance':
        return EquipmentStatus.maintenance;
      default:
        return EquipmentStatus.operational;
    }
  }

  Future<void> _saveEquipment(List<Equipment> equipment) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = equipment.map((e) => e.toJson()).toList();
    await prefs.setString(_key, json.encode(jsonList));
  }

  Future<void> addEquipment(Equipment equipment) async {
    final equipmentList = await getEquipment();
    equipmentList.add(equipment);
    await _saveEquipment(equipmentList);
  }

  Future<void> updateEquipment(Equipment equipment) async {
    final equipmentList = await getEquipment();
    final index = equipmentList.indexWhere((e) => e.id == equipment.id);
    if (index != -1) {
      equipmentList[index] = equipment;
      await _saveEquipment(equipmentList);
    }
  }
}
