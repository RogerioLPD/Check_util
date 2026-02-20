import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class ChecklistGlobalModel {
  final String id; // ← nome do checklist (ex: "Anual")
  final List<Map<String, dynamic>> itens; // ← itens da subcoleção Itens

  ChecklistGlobalModel({
    required this.id,
    required this.itens,
  });
}

class ChecklistGlobalProvider with ChangeNotifier {
  final List<ChecklistGlobalModel> _checklists = [];

  bool _loaded = false;

  List<ChecklistGlobalModel> get checklists => _checklists;

  Future<void> loadChecklists() async {
    if (_loaded) return; // ✅ impede duplicação

    _loaded = true;
    _checklists.clear();

    try {
      final docs = await FirebaseFirestore.instance.collection('ChecklistGlobal').get();

      for (var doc in docs.docs) {
        final itensSnap = await doc.reference.collection('Itens').get();

        final itens = itensSnap.docs.map((e) {
          final itemMap = e['item'];

          if (itemMap is Map) {
            return {
              'titulo': itemMap['titulo'] ?? '',
              'descricao': itemMap['descricao'] ?? '',
            };
          }

          if (itemMap is String) {
            final partes = itemMap.split(':');
            return {
              'titulo': partes[0].trim(),
              'descricao': partes.length > 1 ? partes.sublist(1).join(':').trim() : '',
            };
          }

          return {
            'titulo': itemMap.toString(),
            'descricao': '',
          };
        }).toList();

        _checklists.add(
          ChecklistGlobalModel(
            id: doc.id,
            itens: itens,
          ),
        );
      }

      notifyListeners();
    } catch (e) {
      debugPrint("Erro ao carregar ChecklistGlobal: $e");
    }
  }
}
