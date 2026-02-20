import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ChecklistFinalizadoProvider extends ChangeNotifier {
  bool isLoading = false;
  Map<String, dynamic>? checklist;
  List<Map<String, dynamic>> itens = [];
  String? errorMessage;

  /// Carrega relatório completo do checklist
  Future<void> carregarChecklist({
    required String empresaId,
    required String checklistId,
  }) async {
    try {
      isLoading = true;
      notifyListeners();

      final doc = await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(empresaId)
          .collection('Veiculos_finalizados')
          .doc(checklistId)
          .get();

      if (!doc.exists) {
        errorMessage = "Checklist não encontrado.";
        checklist = null;
        itens = [];
        isLoading = false;
        notifyListeners();
        return;
      }

      checklist = doc.data();
      itens = List<Map<String, dynamic>>.from(checklist?['itens'] ?? []);

      isLoading = false;
      notifyListeners();
    } catch (e) {
      errorMessage = "Erro ao carregar checklist: $e";
      isLoading = false;
      notifyListeners();
    }
  }

  /// Limpa relatório
  void limpar() {
    checklist = null;
    itens = [];
    errorMessage = null;
    notifyListeners();
  }
}
