import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class LocalProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? _empresaId;

  // ============================================================
  // 🔹 CARREGAR empresaId DO USUÁRIO (PADRÃO ÚNICO)
  // ============================================================
  Future<String?> _getEmpresaId() async {
    if (_empresaId != null) return _empresaId;

    final user = _auth.currentUser;
    if (user == null) return null;

    final userDoc = await _firestore.collection('users').doc(user.uid).get();

    _empresaId = userDoc.data()?['empresaId'];

    debugPrint("🏢 empresaId resolvido (Locais): $_empresaId");

    return _empresaId;
  }

  // ============================================================
  // 🔹 LISTAR LOCAIS CADASTRADOS
  // ============================================================
  Stream<List<Map<String, dynamic>>> listarLocais() async* {
    final empresaId = await _getEmpresaId();
    if (empresaId == null || empresaId.isEmpty) {
      yield [];
      return;
    }

    yield* _firestore
        .collection("Empresas")
        .doc(empresaId)
        .collection("Locais")
        .orderBy("createdAt", descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'nomeLocal': data['nomeLocal'],
          'unidade': data['unidade'],
          'imageUrl': data['imageUrl'],
          'checklist': data['checklist'],
        };
      }).toList();
    });
  }

  // ============================================================
  // 🔹 QUANTIDADE DE LOCAIS CADASTRADOS
  // ============================================================
  Future<int> quantidadeLocais() async {
    final empresaId = await _getEmpresaId();
    if (empresaId == null || empresaId.isEmpty) return 0;

    final snapshot =
        await _firestore.collection("Empresas").doc(empresaId).collection("Locais").get();

    final nomesUnicos = snapshot.docs.map((doc) => doc['nomeLocal'].toString()).toSet();

    return nomesUnicos.length;
  }

  // ============================================================
  // 🔹 QUANTIDADE TOTAL DE CHECKLIST FINALIZADOS
  // ============================================================
  Future<int> quantidadeChecklistsFinalizados() async {
    final empresaId = await _getEmpresaId();
    if (empresaId == null || empresaId.isEmpty) return 0;

    final snapshot = await _firestore
        .collection("Empresas")
        .doc(empresaId)
        .collection("Locais_finalizados")
        .get();

    return snapshot.size;
  }

  // ============================================================
  // 🔹 QUANTIDADE DE CHECKLIST FINALIZADOS POR LOCAL
  // ============================================================
  Future<int> quantidadeChecklistsPorLocal(String nomeLocal) async {
    final empresaId = await _getEmpresaId();
    if (empresaId == null || empresaId.isEmpty) return 0;

    final snapshot = await _firestore
        .collection("Empresas")
        .doc(empresaId)
        .collection("Locais_finalizados")
        .where("nomeLocal", isEqualTo: nomeLocal)
        .get();

    return snapshot.size;
  }

  // ============================================================
  // 🔹 QUANTIDADE DE CHECKLIST FINALIZADOS HOJE
  // ============================================================
  Future<int> quantidadeChecklistsHoje() async {
    final empresaId = await _getEmpresaId();
    if (empresaId == null || empresaId.isEmpty) return 0;

    final now = DateTime.now();
    final inicioDia = DateTime(now.year, now.month, now.day);
    final fimDia = DateTime(now.year, now.month, now.day, 23, 59, 59);

    final snapshot = await _firestore
        .collection("Empresas")
        .doc(empresaId)
        .collection("Locais_finalizados")
        .where(
          "dataFinalizacao",
          isGreaterThanOrEqualTo: Timestamp.fromDate(inicioDia),
        )
        .where(
          "dataFinalizacao",
          isLessThanOrEqualTo: Timestamp.fromDate(fimDia),
        )
        .get();

    return snapshot.size;
  }

  // ============================================================
  // 🔹 COMPARAR LOCAIS x CHECKLISTS DE HOJE
  // ============================================================
  Future<Map<String, dynamic>> compararLocaisVsChecklistsHoje() async {
    final totalLocais = await quantidadeLocais();
    final checklistsHoje = await quantidadeChecklistsHoje();

    return {
      'totalLocais': totalLocais,
      'checklistsHoje': checklistsHoje,
      'todosFinalizadosHoje': totalLocais > 0 && checklistsHoje >= totalLocais,
      'pendentes': totalLocais - checklistsHoje,
    };
  }
}
