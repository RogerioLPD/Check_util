import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

// Modelo da Empresa
class EmpresaModel {
  final String id;
  final String nome;
  final String endereco;
  final String cnpj;
  final String cep;
  final String cidade;
  final String telefone;
  final String email;
  final String logoUrl;

  EmpresaModel({
    required this.id,
    required this.nome,
    required this.endereco,
    required this.cnpj,
    required this.cep,
    required this.cidade,
    required this.telefone,
    required this.email,
    required this.logoUrl,
  });

  factory EmpresaModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return EmpresaModel(
      id: doc.id,
      nome: data['nome'] ?? '',
      endereco: data['endereco'] ?? '',
      cnpj: data['cnpj'] ?? '',
      cep: data['cep'] ?? '',
      cidade: data['cidade'] ?? '',
      telefone: data['telefone'] ?? '',
      email: data['email'] ?? '',
      logoUrl: data['logoUrl'] ?? '',
    );
  }
}

// Provider
class EmpresaProvider with ChangeNotifier {
  String empresaId;
  List<EmpresaModel> _empresas = [];
  bool _loading = false;
  String? _error;

  EmpresaProvider({required this.empresaId});

  List<EmpresaModel> get empresas => _empresas;
  bool get loading => _loading;
  String? get error => _error;

  /// ✅ Atualiza empresaId vindo do ProxyProvider
  void atualizarEmpresa(String novoEmpresaId) {
    if (novoEmpresaId == empresaId) return;

    empresaId = novoEmpresaId;

    if (empresaId.isNotEmpty) {
      fetchEmpresas();
    }
  }

  Future<void> fetchEmpresas() async {
    if (empresaId.isEmpty) return;

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      print("🔍 Buscando empresa em: Empresas/$empresaId/Empresa Principal");

      final snapshot = await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(empresaId)
          .collection('Empresa Principal')
          .get();

      if (snapshot.docs.isEmpty) {
        _empresas = [];
        _error = "Nenhuma empresa cadastrada";
      } else {
        _empresas = snapshot.docs.map((doc) => EmpresaModel.fromFirestore(doc)).toList();

        print("✅ Empresa carregada: ${_empresas.first.nome}");
      }
    } catch (e) {
      _error = "Erro ao carregar empresa: $e";
      _empresas = [];
    }

    _loading = false;
    notifyListeners();
  }
}
