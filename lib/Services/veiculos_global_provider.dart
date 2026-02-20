import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class VeiculosGlobalModel {
  final String id; // ← nome do checklist (ex: "Anual")
  final List<Map<String, dynamic>> itens;

  VeiculosGlobalModel({
    required this.id,
    required this.itens,
  });
}

class VeiculosGlobalProvider with ChangeNotifier {
  final List<VeiculosGlobalModel> _checklists = [];

  List<VeiculosGlobalModel> get checklists => _checklists;

  /// 🔄 Carrega todos os documentos da coleção ChecklistGlobal
  Future<void> loadChecklists() async {
    _checklists.clear();

    try {
      final docs = await FirebaseFirestore.instance.collection('VeiculosGlobal').get();

      for (var doc in docs.docs) {
        final itensSnap = await doc.reference.collection('Itens').get();

        final itens = itensSnap.docs.map((e) {
          final itemMap = e['item'];

          // Garante estrutura correta
          if (itemMap is Map) {
            return {
              'titulo': itemMap['titulo'] ?? '',
              'descricao': itemMap['descricao'] ?? '',
            };
          }

          // Caso venha como string "Titulo: Descrição"
          if (itemMap is String) {
            final partes = itemMap.split(':');
            return {
              'titulo': partes[0].trim(),
              'descricao': partes.length > 1 ? partes.sublist(1).join(':').trim() : '',
            };
          }

          // fallback
          return {
            'titulo': itemMap.toString(),
            'descricao': '',
          };
        }).toList();

        _checklists.add(
          VeiculosGlobalModel(
            id: doc.id, // ← nome do checklist (ex: "Anual")
            itens: itens,
          ),
        );
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Erro ao carregar VeiculosGlobal: $e');
    }
  }
}
