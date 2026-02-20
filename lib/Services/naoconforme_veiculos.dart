import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ItensNaoConformesVeiculos extends ChangeNotifier {
  List<Map<String, dynamic>> _itensNaoConformes = [];
  String? _unidadeSelecionada;
  String? _placaSelecionada; // opcional, caso queira filtrar por placa
  final bool _isLoading = false;

  List<Map<String, dynamic>> get itensNaoConformes => _itensNaoConformes;
  bool get isLoading => _isLoading;
  String? get unidadeSelecionada => _unidadeSelecionada;
  String? get placaSelecionada => _placaSelecionada;

  void setUnidadeSelecionada(String? unidade) {
    print("🟩 setUnidadeSelecionada: $unidade");
    _unidadeSelecionada = unidade;
    fetchItensNaoConformes();
  }

  void setPlacaSelecionada(String? placa) {
    print("🟦 setPlacaSelecionada: $placa");
    _placaSelecionada = placa;
    fetchItensNaoConformes();
  }

  /// Busca itens não conformes dentro dos documentos em Veiculos_finalizados.
  /// Se _unidadeSelecionada estiver definida, tentamos usar where('unidade', ...).
  /// Se não existir esse campo nos documentos, buscamos todos os documentos e filtramos localmente.
  Future<void> fetchItensNaoConformes() async {
    print("=== INICIANDO BUSCA DE ITENS NÃO CONFORME ===");

    User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      print("❌ Usuário não logado!");
      return;
    }

    final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

    if (!userDoc.exists) {
      print("❌ Documento do usuário não existe!");
      return;
    }

    final empresaId = userDoc.data()?['empresaId'];
    print("empresaId: $empresaId");

    if (empresaId == null || empresaId.isEmpty) {
      print("❌ empresaId vazio!");
      return;
    }

    final query = await FirebaseFirestore.instance
        .collection('Empresas')
        .doc(empresaId)
        .collection('Veiculos_finalizados')
        .orderBy('dataFinalizacao', descending: true)
        .get();

    print("Documentos encontrados: ${query.docs.length}");

    List<Map<String, dynamic>> listaFinal = [];

    for (var doc in query.docs) {
      final data = doc.data();

      print("📄 Documento ${doc.id}: $data");

      if (!data.containsKey('itens')) {
        print("⚠ Documento sem campo 'itens'");
        continue;
      }

      final rawItens = data['itens'];

      List<Map<String, dynamic>> itens = [];

      // CASO SEJA UM MAPA COM INDICES NUMÉRICOS
      if (rawItens is Map) {
        print("✔ Campo 'itens' é um MAPA -- convertendo para List...");
        rawItens.forEach((key, value) {
          itens.add(Map<String, dynamic>.from(value));
        });
      }

      // CASO SEJA UMA LISTA NORMAL
      else if (rawItens is List) {
        print("✔ Campo 'itens' é uma LISTA -- convertendo...");
        itens = List<Map<String, dynamic>>.from(rawItens);
      }

      print("Itens convertidos: ${itens.length}");

      final naoConformes = itens.where((i) => i['status'] == 'naoConforme');

      print("Itens NÃO CONFORME encontrados: ${naoConformes.length}");

      for (var item in naoConformes) {
        listaFinal.add({
          'item': item['item'],
          'descricao': item['descricao'],
          'comentario': item['comentario'],
          'imagem': item['imagem'],
          'placa': data['placa'],
          'tipoVeiculo': data['tipoVeiculo'],
          'dataFinalizacao': data['dataFinalizacao'],
        });
      }
    }

    print("==== RESULTADO FINAL ====");
    print("TOTAL FINAL DE ITENS NÃO CONFORME: ${listaFinal.length}");

    _itensNaoConformes = listaFinal;

    notifyListeners();
  }
}
