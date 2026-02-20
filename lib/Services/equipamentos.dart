import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class UnidadeProvider with ChangeNotifier {
  String? _empresaId;
  String? _unidadeSelecionada;
  String? _logoBase64;
  int? _ultimoNumeroVenda;
  bool _isLoading = false;

  List<String> _unidades = [];

  // 🔹 GETTERS
  String? get empresaId => _empresaId;
  String? get unidadeSelecionada => _unidadeSelecionada;
  String? get logoBase64 => _logoBase64;
  int? get ultimoNumeroVenda => _ultimoNumeroVenda;
  bool get isLoading => _isLoading;
  List<String> get unidades => List.unmodifiable(_unidades);

  User? get _user => FirebaseAuth.instance.currentUser;

  // ======================================================
  // 🔹 CARREGAR UNIDADES DA EMPRESA
  // ======================================================
  Future<bool> carregarUnidades() async {
    try {
      final user = _user;
      if (user == null) {
        _reset();
        return false;
      }

      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

      if (!userDoc.exists) {
        _reset();
        return false;
      }

      final userData = Map<String, dynamic>.from(userDoc.data() ?? {});
      _empresaId = userData['empresaId'] as String?;

      if (_empresaId == null || _empresaId!.isEmpty) {
        _reset();
        return false;
      }

      final snap = await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(_empresaId)
          .collection('Unidades')
          .get();

      _unidades = snap.docs
          .map((d) => (d.data()['nome'] ?? '').toString().trim())
          .where((n) => n.isNotEmpty)
          .toList();

      // ✅ SELECIONA AUTOMATICAMENTE
      if (_unidades.isNotEmpty && _unidadeSelecionada == null) {
        _unidadeSelecionada = _unidades.first;
        debugPrint('✅ Unidade auto-selecionada: $_unidadeSelecionada');
        _buscarDadosDaUnidade(_unidadeSelecionada!);
      }

      notifyListeners();
      return true;
    } catch (e) {
      if (kDebugMode) print('Erro carregarUnidades: $e');
      _reset();
      return false;
    }
  }

  // ======================================================
  // 🔹 SET UNIDADE
  // ======================================================
  void setUnidadeSelecionada(String? unidade) {
    if (_unidadeSelecionada == unidade) return;

    _unidadeSelecionada = unidade;
    _logoBase64 = null;
    _ultimoNumeroVenda = null;
    notifyListeners();

    if (unidade != null) {
      _buscarDadosDaUnidade(unidade);
    }
  }

  // ======================================================
  // 🔹 BUSCAR LOGO + ÚLTIMO NÚMERO
  // ======================================================
  Future<void> _buscarDadosDaUnidade(String unidade) async {
    _isLoading = true;
    notifyListeners();

    await buscarLogoDaUnidade(unidade);
    await buscarUltimoNumeroVenda();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> buscarLogoDaUnidade(String unidade) async {
    try {
      if (_empresaId == null) return;

      final snap = await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(_empresaId)
          .collection('Unidades')
          .where('nome', isEqualTo: unidade)
          .limit(1)
          .get();

      _logoBase64 = snap.docs.isNotEmpty ? snap.docs.first.data()['logo']?.toString() : null;

      if (kDebugMode) print('Logo recuperada: $_logoBase64');
    } catch (e) {
      if (kDebugMode) print('Erro buscarLogoDaUnidade: $e');
      _logoBase64 = null;
    }
  }

  Future<void> buscarUltimoNumeroVenda() async {
    try {
      if (_unidadeSelecionada == null) return;

      final snap = await FirebaseFirestore.instance
          .collection('Ocorrencias')
          .where('unidade', isEqualTo: _unidadeSelecionada)
          .orderBy('_vendaNumero', descending: true)
          .limit(1)
          .get();

      if (snap.docs.isNotEmpty) {
        final v = snap.docs.first.data()['_vendaNumero'];
        _ultimoNumeroVenda = v is int ? v : int.tryParse(v.toString()) ?? 0;
      } else {
        _ultimoNumeroVenda = 0;
      }

      if (kDebugMode) print('Último número de venda: $_ultimoNumeroVenda');
    } catch (e) {
      if (kDebugMode) print('Erro buscarUltimoNumeroVenda: $e');
      _ultimoNumeroVenda = 0;
    }
  }

  void _reset() {
    _empresaId = null;
    _unidadeSelecionada = null;
    _unidades = [];
    _logoBase64 = null;
    _ultimoNumeroVenda = null;
    notifyListeners();
  }
}
