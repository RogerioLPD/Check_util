import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class EquipamentoFinalizado extends ChangeNotifier {
  bool isLoading = false;

  /// Checklist finalizado
  Map<String, dynamic>? checklist;

  /// Itens do checklist
  List<Map<String, dynamic>> itens = [];

  /// 🔹 DADOS DO EQUIPAMENTO (NOVO)
  Map<String, dynamic>? equipamento;

  String? errorMessage;

  /// 🔹 Carrega relatório completo do checklist
  Future<void> carregarChecklist({
    required String empresaId,
    required String checklistId,
  }) async {
    try {
      isLoading = true;
      errorMessage = null;
      notifyListeners();

      final doc = await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(empresaId)
          .collection('Checklist_finalizados')
          .doc(checklistId)
          .get();

      if (!doc.exists) {
        errorMessage = "Checklist não encontrado.";
        checklist = null;
        itens = [];
        equipamento = null;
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

  /// 🔹 Define dados do equipamento (marca, modelo, tipo, etc)
  void setDadosEquipamento(Map<String, dynamic> data) {
    equipamento = data;
    notifyListeners();
  }

  /// 🔹 Limpa relatório
  void limpar() {
    checklist = null;
    itens = [];
    equipamento = null;
    errorMessage = null;
    notifyListeners();
  }
}
