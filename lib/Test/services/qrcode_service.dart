import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:checkutil/Test/models/qrcode_item.dart';
import 'package:firebase_auth/firebase_auth.dart';

class QRCodeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 🔹 Busca QR Codes gerados pela função _salvarEquipamento()
  Future<List<QRCodeItem>> getQRCodesByEquipamentos(String? unidade) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (unidade == null) {
      throw Exception('Unidade não selecionada.');
    }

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

    final snapshot = await FirebaseFirestore.instance
        .collection('Empresas')
        .doc(empresaId)
        .collection('Equipamentos')
        .where('unidade', isEqualTo: unidade)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();

      return QRCodeItem(
        id: doc.id,
        imageUrl: data['qrCodeUrl'] ?? '',
        tag: data['tag'] ?? '',
        local: data['unidade'] ?? '',
        equipmentType: data['tipoEquipamento'] ?? '',
        createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        updatedAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
    }).toList();
  }

  // 🔹 Deleta o QR Code removendo o equipamento completo
  Future<void> deleteQRCodeFromEquipamento(String equipamentoId) async {
    await _firestore.collection('Equipamentos').doc(equipamentoId).delete();
  }
}
