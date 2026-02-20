import 'dart:convert';
import 'package:checkutil/Test/models/vehicle.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VehicleService {
  static const String _key = 'vehicles';

  Future<List<Vehicle>> getAllVehicles() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_key);
    if (data == null) {
      await _initializeSampleData();
      return getAllVehicles();
    }
    final List<dynamic> jsonList = jsonDecode(data);
    return jsonList.map((json) => Vehicle.fromJson(json)).toList();
  }

  Future<void> addVehicle(Vehicle vehicle) async {
    final vehicles = await getAllVehicles();
    vehicles.add(vehicle);
    await _saveVehicles(vehicles);
  }

  Future<void> updateVehicle(Vehicle vehicle) async {
    final vehicles = await getAllVehicles();
    final index = vehicles.indexWhere((v) => v.id == vehicle.id);
    if (index != -1) {
      vehicles[index] = vehicle;
      await _saveVehicles(vehicles);
    }
  }

  Future<void> deleteVehicle(String id) async {
    final vehicles = await getAllVehicles();
    vehicles.removeWhere((v) => v.id == id);
    await _saveVehicles(vehicles);
  }

  Future<void> _saveVehicles(List<Vehicle> vehicles) async {
    final prefs = await SharedPreferences.getInstance();
    final String data = jsonEncode(vehicles.map((v) => v.toJson()).toList());
    await prefs.setString(_key, data);
  }

  Future<void> _initializeSampleData() async {
    final now = DateTime.now();
    final sampleData = [
      Vehicle(
        id: '1',
        plate: 'ABC-1234',
        brand: 'Toyota',
        model: 'Hilux',
        year: 2023,
        createdAt: now,
        updatedAt: now,
      ),
      Vehicle(
        id: '2',
        plate: 'DEF-5678',
        brand: 'Volkswagen',
        model: 'Amarok',
        year: 2022,
        createdAt: now,
        updatedAt: now,
      ),
      Vehicle(
        id: '3',
        plate: 'GHI-9012',
        brand: 'Ford',
        model: 'Ranger',
        year: 2024,
        createdAt: now,
        updatedAt: now,
      ),
    ];
    await _saveVehicles(sampleData);
  }
}
