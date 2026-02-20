import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RelatoriosVeiculosProvider extends ChangeNotifier {
  final List<Map<String, dynamic>> _veiculos = [];

  List<Map<String, dynamic>> get veiculos => _veiculos;

  Future<void> listarVeiculos(String empresaId, String unidade) async {
    try {
      print('Buscando veículos da empresa: $empresaId | Unidade: $unidade');

      final snapshot = await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(empresaId)
          .collection('Veiculos')
          .get();

      print('Documentos encontrados: ${snapshot.docs.length}');

      _veiculos.clear();

      for (var doc in snapshot.docs) {
        final data = doc.data();

        print('Veículo carregado: ${data['placa']}');

        _veiculos.add({
          'id': doc.id,
          'unidade': data['unidade'],
          'placa': data['placa'],
          'marca': data['marca'],
          'modelo': data['modelo'],
          'tipoVeiculo': data['tipoVeiculo'],
          'imageUrl': data['imageUrl'],
          'checklist': data['checklist'],
          'createdAt': data['createdAt'],
        });
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Erro ao listar veículos: $e');
    }
  }
}
