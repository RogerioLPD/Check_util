import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/vehicle_qr_item.dart';

class VehicleQRCodeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// 🔹 Lista os veículos de uma unidade
  Future<List<VehicleQRCodeItem>> getVeiculosByUnidade(String? unidade) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (unidade == null || unidade.isEmpty) return [];

    if (user == null) {
      throw Exception('Usuário não autenticado.');
    }

    final userDoc = await FirebaseFirestore.instance
        .collection('users') // ✔ colecao correta!
        .doc(user.uid)
        .get();

    if (!userDoc.exists) {
      throw Exception('Usuário não encontrado no banco de dados.');
    }
    final empresaId = userDoc.data()?['empresaId'];

    if (empresaId == null || empresaId.isEmpty) {
      throw Exception('Este usuário não está vinculado a nenhuma empresa.');
    }

    // 🔥 CAMINHO CORRETO ONDE O VEÍCULO É SALVO
    final query = await _firestore
        .collection('Empresas')
        .doc(empresaId)
        .collection('Veiculos')
        //.doc(unidade) // ← DOC DA UNIDADE
        //.collection('Cadastrados') // ← SUBCOLEÇÃO DOS VEÍCULOS
        .orderBy('createdAt', descending: true)
        .get();

    return query.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      return VehicleQRCodeItem.fromJson(doc.id, data);
    }).toList();
  }

  /// 🔹 Deleta um veículo pelo ID (CORRIGIDO)
  Future<void> deleteVeiculo(String unidade, String veiculoId, String empresaId) async {
    await _firestore
        .collection('Empresas')
        .doc(empresaId)
        .collection('Veiculos')
        .doc(unidade)
        .collection('Cadastrados')
        .doc(veiculoId)
        .delete();
  }
}
