// lib/Test/services/local_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:checkutil/Test/models/local.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LocalQRCodeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Lista todos os Locais cadastrados de uma unidade específica
  Future<List<LocalQRCodeItem>> getQRCodesByUnidade(String unidade) async {
    final user = FirebaseAuth.instance.currentUser;

    if (unidade.isEmpty) {
      throw Exception('Unidade não selecionada.');
    }

    if (user == null) {
      throw Exception('Usuário não autenticado.');
    }

    /// Buscar empresaId do usuário logado
    final userDoc = await _firestore.collection('users').doc(user.uid).get();

    if (!userDoc.exists) {
      throw Exception('Usuário não encontrado no banco de dados.');
    }

    final empresaId = userDoc.data()?['empresaId'];

    if (empresaId == null || empresaId.isEmpty) {
      throw Exception('Este usuário não está vinculado a nenhuma empresa.');
    }

    /// Buscar locais cadastrados da unidade
    final snapshot = await _firestore
        .collection('Empresas')
        .doc(empresaId)
        .collection('Locais')
        .where('unidade', isEqualTo: unidade)
        .orderBy('createdAt', descending: true)
        .get();

    /// Converter Firestore → Model
    return snapshot.docs.map((doc) {
      return LocalQRCodeItem.fromJson(doc.id, doc.data());
    }).toList();
  }

  /// Deletar Local cadastrado
  Future<void> deleteLocal({
    required String unidade,
    required String localId,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception("Usuário não autenticado.");
    }

    final userDoc = await _firestore.collection("users").doc(user.uid).get();

    final empresaId = userDoc.data()?['empresaId'];

    if (empresaId == null || empresaId.isEmpty) {
      throw Exception("Empresa não encontrada.");
    }

    await _firestore
        .collection("Empresas")
        .doc(empresaId)
        .collection("Locais")
        .doc(localId)
        .delete();
  }
}
