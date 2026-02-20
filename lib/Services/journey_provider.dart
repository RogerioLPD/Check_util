import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class JourneyProvider with ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  List<Map<String, dynamic>> _jornadas = [];
  List<Map<String, dynamic>> get jornadas => _jornadas;

  bool _loading = false;
  bool get loading => _loading;

  /// Total de Jornadas
  int get totalJornadas => _jornadas.length;

  /// Total de KM percorridos (corrigido)
  int get totalKm {
    return _jornadas.fold<int>(0, (sum, item) {
      final km = (item['distance'] ?? 0);
      return sum + (km is int ? km : (km as num).toInt());
    });
  }

  /// KM por mês (corrigido)
  Map<String, int> get kmPorMes {
    final Map<String, int> result = {};

    for (var j in _jornadas) {
      final Timestamp? ts = j['startAt'];
      if (ts == null) continue;

      final date = ts.toDate();
      final key = "${date.year}-${date.month.toString().padLeft(2, '0')}";

      final km = (j['distance'] ?? 0);
      final int kmInt = km is int ? km : (km as num).toInt();

      result[key] = (result[key] ?? 0) + kmInt;
    }

    return result;
  }

  /// 🔥 VEÍCULOS ATIVOS → (jornadas com fim em aberto ou status ativo)
  List<Map<String, dynamic>> get veiculosAtivos {
    return _jornadas.where((j) {
      final status = j['status'] ?? "";
      final endKm = j['endKm'];
      final endAt = j['endAt'];

      final ativo = status.toString().toLowerCase() == "ativo";
      final semFinalizacao = (endKm == null || endKm == 0) && endAt == null;

      return ativo || semFinalizacao;
    }).toList();
  }

  /// 🔥 TOTAL DE VEÍCULOS ATIVOS
  int get totalVeiculosAtivos => veiculosAtivos.length;

  /// 🔥 Stream para atualizar automaticamente
  Stream<List<Map<String, dynamic>>> streamJornadas() async* {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      yield [];
      return;
    }

    final userDoc = await _db.collection('users').doc(user.uid).get();
    final empresaId = userDoc.data()?['empresaId'];

    if (empresaId == null) {
      yield [];
      return;
    }

    yield* _db
        .collection('Empresas')
        .doc(empresaId)
        .collection('Jornadas')
        .orderBy('startAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => d.data()).toList());
  }

  /// 🔥 Carrega jornadas manualmente
  Future<void> loadJornadas() async {
    _loading = true;
    notifyListeners();

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _jornadas = [];
        _loading = false;
        notifyListeners();
        return;
      }

      final userDoc = await _db.collection('users').doc(user.uid).get();
      final empresaId = userDoc.data()?['empresaId'];

      if (empresaId == null) {
        _jornadas = [];
        _loading = false;
        notifyListeners();
        return;
      }

      final snap = await _db
          .collection('Empresas')
          .doc(empresaId)
          .collection('Jornadas')
          .orderBy('startAt', descending: true)
          .get();

      _jornadas = snap.docs.map((d) => d.data()).toList();
    } catch (e) {
      debugPrint("Erro ao carregar jornadas: $e");
    }

    _loading = false;
    notifyListeners();
  }

  /// Filtros opcionais
  List<Map<String, dynamic>> filterByUser(String userId) {
    return _jornadas.where((j) => j['userId'] == userId).toList();
  }

  List<Map<String, dynamic>> filterByDateRange(DateTime start, DateTime end) {
    return _jornadas.where((j) {
      final ts = j['startAt'] as Timestamp?;
      if (ts == null) return false;
      final date = ts.toDate();
      return date.isAfter(start) && date.isBefore(end);
    }).toList();
  }

  List<Map<String, dynamic>> filterByVehicle(String vehicleId) {
    return _jornadas.where((j) => j['vehicleId'] == vehicleId).toList();
  }
}
