import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ItensNaoConformesLocais extends ChangeNotifier {
  List<Map<String, dynamic>> _itensNaoConformes = [];

  String? _unidadeSelecionada;
  String? _localSelecionado; // nomeLocal
  bool _isLoading = false;

  List<Map<String, dynamic>> get itensNaoConformes => _itensNaoConformes;
  bool get isLoading => _isLoading;
  String? get unidadeSelecionada => _unidadeSelecionada;
  String? get localSelecionado => _localSelecionado;

  // ============================================================
  // SETTERS DE FILTRO
  // ============================================================
  void setUnidadeSelecionada(String? unidade) {
    debugPrint("🟩 setUnidadeSelecionada: $unidade");
    _unidadeSelecionada = unidade;
    fetchItensNaoConformes();
  }

  void setLocalSelecionado(String? nomeLocal) {
    debugPrint("🟦 setLocalSelecionado: $nomeLocal");
    _localSelecionado = nomeLocal;
    fetchItensNaoConformes();
  }

  // ============================================================
  // BUSCA ITENS NÃO CONFORME (LOCAIS)
  // ============================================================
  Future<void> fetchItensNaoConformes() async {
    debugPrint("=== 🔥 BUSCANDO ITENS NÃO CONFORME (LOCAIS) ===");

    _isLoading = true;
    notifyListeners();

    User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      debugPrint("❌ Usuário não logado");
      _isLoading = false;
      notifyListeners();
      return;
    }

    final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

    if (!userDoc.exists) {
      debugPrint("❌ Documento do usuário não existe");
      _isLoading = false;
      notifyListeners();
      return;
    }

    final empresaId = userDoc.data()?['empresaId'];

    if (empresaId == null || empresaId.isEmpty) {
      debugPrint("❌ empresaId inválido");
      _isLoading = false;
      notifyListeners();
      return;
    }

    debugPrint("🏢 empresaId: $empresaId");

    final query = await FirebaseFirestore.instance
        .collection('Empresas')
        .doc(empresaId)
        .collection('Locais_finalizados')
        .orderBy('dataFinalizacao', descending: true)
        .get();

    debugPrint("📄 Documentos encontrados: ${query.docs.length}");

    List<Map<String, dynamic>> listaFinal = [];

    for (var doc in query.docs) {
      final data = doc.data();

      // 🔎 Filtro por unidade (se selecionado)
      if (_unidadeSelecionada != null && data['unidade'] != _unidadeSelecionada) {
        continue;
      }

      // 🔎 Filtro por local (nomeLocal)
      if (_localSelecionado != null && data['nomeLocal'] != _localSelecionado) {
        continue;
      }

      if (!data.containsKey('itens')) {
        debugPrint("⚠ Documento ${doc.id} sem campo 'itens'");
        continue;
      }

      final rawItens = data['itens'];
      List<Map<String, dynamic>> itens = [];

      // 🔄 Caso MAP
      if (rawItens is Map) {
        rawItens.forEach((key, value) {
          itens.add(Map<String, dynamic>.from(value));
        });
      }

      // 🔄 Caso LIST
      else if (rawItens is List) {
        itens = List<Map<String, dynamic>>.from(rawItens);
      }

      final naoConformes = itens.where((i) => i['status'] == 'naoConforme');

      for (var item in naoConformes) {
        listaFinal.add({
          'item': item['item'],
          'descricao': item['descricao'] ?? '',
          'comentario': item['comentario'] ?? '',
          'imagem': item['imagem'] ?? '',
          'nomeLocal': data['nomeLocal'],
          'unidade': data['unidade'],
          'dataFinalizacao': data['dataFinalizacao'],
        });
      }
    }

    debugPrint("✅ TOTAL ITENS NÃO CONFORME: ${listaFinal.length}");

    _itensNaoConformes = listaFinal;
    _isLoading = false;

    notifyListeners();
  }
}
