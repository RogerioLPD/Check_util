import 'dart:convert';
import 'package:checkutil/Test/models/equipment_cliente.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EquipmentService {
  static const String _key = 'equipments';

  Future<List<Equipment>> getAllEquipments() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_key);
    if (data == null) {
      await _initializeSampleData();
      return getAllEquipments();
    }
    final List<dynamic> jsonList = jsonDecode(data);
    return jsonList.map((json) => Equipment.fromJson(json)).toList();
  }

  Future<void> addEquipment(Equipment equipment) async {
    final equipments = await getAllEquipments();
    equipments.add(equipment);
    await _saveEquipments(equipments);
  }

  Future<void> updateEquipment(Equipment equipment) async {
    final equipments = await getAllEquipments();
    final index = equipments.indexWhere((e) => e.id == equipment.id);
    if (index != -1) {
      equipments[index] = equipment;
      await _saveEquipments(equipments);
    }
  }

  Future<void> deleteEquipment(String id) async {
    final equipments = await getAllEquipments();
    equipments.removeWhere((e) => e.id == id);
    await _saveEquipments(equipments);
  }

  Future<void> _saveEquipments(List<Equipment> equipments) async {
    final prefs = await SharedPreferences.getInstance();
    final String data = jsonEncode(equipments.map((e) => e.toJson()).toList());
    await prefs.setString(_key, data);
  }

  Future<void> _initializeSampleData() async {
    final now = DateTime.now();
    final sampleData = [
      Equipment(
        id: '1',
        name: 'Gerador Diesel 500kVA',
        type: 'Gerador',
        brand: 'Cummins',
        model: 'C500D6',
        tag: 'GER-001',
        createdAt: now,
        updatedAt: now,
      ),
      Equipment(
        id: '2',
        name: 'Compressor de Ar 100HP',
        type: 'Compressor',
        brand: 'Atlas Copco',
        model: 'GA-100',
        tag: 'COMP-002',
        createdAt: now,
        updatedAt: now,
      ),
      Equipment(
        id: '3',
        name: 'Empilhadeira 3 Ton',
        type: 'Empilhadeira',
        brand: 'Toyota',
        model: '8FD30',
        tag: 'EMP-003',
        createdAt: now,
        updatedAt: now,
      ),
    ];
    await _saveEquipments(sampleData);
  }
}
