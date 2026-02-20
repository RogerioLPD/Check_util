import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// ================================
/// MODELO DA UNIDADE (COM CNPJ)
/// ================================
class UnidadeModel {
  final String id;
  final String nome;
  final String endereco;
  final String cnpj;
  final String cep;
  final String estado;
  final String cidade;
  final String telefone;
  final String email;
  final String logoUrl;

  UnidadeModel({
    required this.id,
    required this.nome,
    required this.endereco,
    required this.cnpj,
    required this.cep,
    required this.estado,
    required this.cidade,
    required this.telefone,
    required this.email,
    required this.logoUrl,
  });

  factory UnidadeModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return UnidadeModel(
      id: doc.id,
      nome: data['nome'] ?? '',
      endereco: data['endereco'] ?? '',
      cnpj: data['cnpj'] ?? '',
      cep: data['cep'] ?? '',
      estado: data['estado'] ?? '',
      cidade: data['cidade'] ?? '',
      telefone: data['telefone'] ?? '',
      email: data['email'] ?? '',
      logoUrl: data['logoUrl'] ?? '',
    );
  }
}

/// ================================
/// PROVIDER DE UNIDADES
/// ================================
class UnidadeListaProvider with ChangeNotifier {
  String empresaId;

  List<UnidadeModel> _unidades = [];
  bool _loading = false;
  String? _error;

  UnidadeListaProvider({required this.empresaId});

  List<UnidadeModel> get unidades => _unidades;
  bool get loading => _loading;
  String? get error => _error;

  /// ✅ Atualiza empresaId vindo do ProxyProvider
  void atualizarEmpresa(String novoEmpresaId) {
    if (novoEmpresaId == empresaId) return;

    empresaId = novoEmpresaId;

    if (empresaId.isNotEmpty) {
      fetchUnidades();
    }
  }

  /// ================================
  /// BUSCAR UNIDADES NO FIRESTORE
  /// ================================
  Future<void> fetchUnidades() async {
    if (empresaId.isEmpty) return;

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      print("🔍 Buscando unidades em: Empresas/$empresaId/Unidades");

      final snapshot = await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(empresaId)
          .collection('Unidades')
          .get();

      if (snapshot.docs.isEmpty) {
        _unidades = [];
        _error = "Nenhuma unidade cadastrada";
      } else {
        _unidades = snapshot.docs.map((doc) => UnidadeModel.fromFirestore(doc)).toList();

        print("✅ Unidade carregada: ${_unidades.first.nome}");
      }
    } catch (e) {
      _error = "Erro ao carregar unidades: $e";
      _unidades = [];
    }

    _loading = false;
    notifyListeners();
  }
}
