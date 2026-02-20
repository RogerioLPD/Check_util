// file: lib/New/services/occurrence_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:checkutil/New/models/occurrence_model.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OccurrenceService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Busca ocorrências; se "unidade" for passada, filtra por ela.
  Future<List<OccurrenceModel>> getOccurrences({
    String? unidade,
    OccurrenceStatus? filter,
  }) async {
    User? user = FirebaseAuth.instance.currentUser;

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
    try {
      QuerySnapshot<Map<String, dynamic>> snapshot;

      if (unidade != null && unidade.isNotEmpty) {
        // 1) Tenta estrutura com subcoleções
        final sub = await _firestore
            .collection('Empresas')
            .doc(empresaId)
            .collection('Ocorrencias')
            .doc(unidade)
            .collection('Ocorrencia')
            .get();

        if (sub.docs.isNotEmpty) {
          final list = sub.docs.map((d) => OccurrenceModel.fromFirestore(d.data(), d.id)).toList();
          return _applyFilter(list, filter);
        }

        // 2) Cai para coleção plana
        snapshot =
            await _firestore.collection('Ocorrencias').where('unidade', isEqualTo: unidade).get();
      } else {
        // Sem unidade definida → pega tudo da raiz
        snapshot = await _firestore.collection('Ocorrencias').get();
      }

      final list = snapshot.docs.map((d) => OccurrenceModel.fromFirestore(d.data(), d.id)).toList();
      return _applyFilter(list, filter);
    } catch (e) {
      print('Erro getOccurrences: $e');
      return [];
    }
  }

  /// Cria ocorrência com suporte a raiz ou subcoleção por unidade.
  Future<void> createOccurrence(OccurrenceModel o, {String? unidade}) async {
    try {
      final u = (unidade != null && unidade.isNotEmpty)
          ? unidade
          : (o.unidade.isNotEmpty ? o.unidade : null);

      final data = <String, dynamic>{
        'ocorrencia': o.ocorrencia,
        'observacoes': o.observacoes,
        'imageUrl': o.imageUrl,
        'nomeUsuario': o.nomeUsuario,
        'unidade': o.unidade,
        'ocorrenciaEmEquipamento': o.ocorrenciaEmEquipamento,
        'dataInicio': o.dataInicio,
        'dataTermino': o.dataTermino,
        'horaInicio': o.horaInicio,
        'horaTermino': o.horaTermino,
        'assinatura': o.assinatura ?? '',
        'statusEquipamento': o.statusEquipamento ?? '',
        'status': _statusToString(o.status),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (u != null && u.isNotEmpty) {
        await _firestore
            .collection('Ocorrencias')
            .doc(u)
            .collection('Ocorrencia')
            .doc(o.id)
            .set(data);
      } else {
        await _firestore.collection('Ocorrencias').doc(o.id).set(data);
      }
    } catch (e) {
      print('Erro createOccurrence: $e');
      rethrow;
    }
  }

  /// Atualiza status de ocorrência em qualquer estrutura.
  Future<void> updateOccurrenceStatus(String id, OccurrenceStatus status) async {
    try {
      // 1) Tenta raiz
      final root = _firestore.collection('Ocorrencias').doc(id);
      final rootDoc = await root.get();
      if (rootDoc.exists) {
        await root.update({
          'status': _statusToString(status),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return;
      }

      // 2) Tenta subcoleções por unidade
      final unidades = await _firestore.collection('Ocorrencias').get();
      for (final u in unidades.docs) {
        final subRef =
            _firestore.collection('Ocorrencias').doc(u.id).collection('Ocorrencia').doc(id);

        final subDoc = await subRef.get();
        if (subDoc.exists) {
          await subRef.update({
            'status': _statusToString(status),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          return;
        }
      }

      // 3) collectionGroup fallback
      final cg = await _firestore
          .collectionGroup('Ocorrencia')
          .where(FieldPath.documentId, isEqualTo: id)
          .get();

      for (final doc in cg.docs) {
        await doc.reference.update({
          'status': _statusToString(status),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      print('Erro updateOccurrenceStatus: $e');
      rethrow;
    }
  }

  // Helpers
  List<OccurrenceModel> _applyFilter(List<OccurrenceModel> list, OccurrenceStatus? filter) {
    if (filter == null) return list;
    return list.where((i) => i.status == filter).toList();
  }

  String _statusToString(OccurrenceStatus s) {
    final name = s.name; // pendente → Pendente
    return name[0].toUpperCase() + name.substring(1);
  }
}
