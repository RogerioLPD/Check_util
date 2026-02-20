import 'dart:convert';
import 'package:checkutil/New/models/checklist_item_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChecklistService {
  static const String _storageKey = 'checklist_items';

  /// 🔹 Carrega os itens de checklist
  /// 1. Primeiro tenta buscar do Firestore (dados reais)
  /// 2. Se falhar, tenta carregar do cache local (SharedPreferences)
  Future<List<ChecklistItemModel>> getChecklistItems(String placa) async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('Usuário não autenticado.');
      }

      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

      if (!userDoc.exists) {
        throw Exception('Usuário não encontrado no banco de dados.');
      }

      final empresaId = userDoc.data()?['empresaId'];
      if (empresaId == null || empresaId.isEmpty) {
        throw Exception('Este usuário não está vinculado a nenhuma empresa.');
      }

      // Busca no Firestore
      final QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(empresaId)
          .collection('Veiculos')
          .where('placa', isEqualTo: placa)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final data = querySnapshot.docs.first.data() as Map<String, dynamic>;

        if (data.containsKey('checklist') && data['checklist'] is List) {
          final List<dynamic> rawList = data['checklist'];

          // Mapeia os dados reais em ChecklistItemModel corretamente
          final List<ChecklistItemModel> items = rawList.asMap().entries.map((entry) {
            final index = entry.key;
            final value = entry.value;

            if (value is Map<String, dynamic>) {
              // Usa o método helper do modelo
              return ChecklistItemModel.fromChecklistMap(value, index);
            }

            // fallback caso venha como string
            return ChecklistItemModel(
              id: '${index + 1}',
              number: index + 1,
              title: value.toString(),
              description: '',
              status: ChecklistStatus.none,
              createdAt: DateTime.now(),
              updatedAt: DateTime.now(),
            );
          }).toList();

          // Salva localmente para uso offline
          await _saveItems(items);

          return items;
        }
      }

      // Se não houver dados no Firestore, tenta do cache local
      return await _loadFromCache();
    } catch (e) {
      print('❌ Erro ao carregar checklist do Firestore: $e');
      return await _loadFromCache();
    }
  }

  /// 🔹 Atualiza o status de um item
  Future<void> updateItemStatus(
    String id,
    ChecklistStatus status, {
    String? comment,
    String? photoPath,
    String? imageUrl,
  }) async {
    final items = await _loadFromCache();
    final index = items.indexWhere((item) => item.id == id);

    if (index != -1) {
      items[index] = items[index].copyWith(
        status: status,
        comment: comment,
        photoPath: photoPath,
        updatedAt: DateTime.now(),
      );
      await _saveItems(items);
    }
  }

  /// 🔹 Calcula o progresso
  Future<double> getProgress() async {
    final items = await _loadFromCache();
    if (items.isEmpty) return 0.0;
    final completed = items.where((item) => item.status != ChecklistStatus.none).length;
    return completed / items.length;
  }

  Future<bool> isComplete() async {
    final progress = await getProgress();
    return progress >= 1.0;
  }

  Future<void> finalizeChecklist() async {
    final items = await _loadFromCache();
    await _saveItems(items);
  }

  Future<void> resetChecklist(String placa) async {
    // Recarrega dados reais do Firestore
    final items = await getChecklistItems(placa);
    await _saveItems(items);
  }

  // 🔹 Salva localmente
  Future<void> _saveItems(List<ChecklistItemModel> items) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = items.map((item) => item.toJson()).toList();
    await prefs.setString(_storageKey, json.encode(jsonList));
  }

  // 🔹 Carrega do cache local
  Future<List<ChecklistItemModel>> _loadFromCache() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_storageKey);
    if (data == null) return [];

    try {
      final List<dynamic> jsonList = json.decode(data);
      return jsonList.map((item) => ChecklistItemModel.fromJson(item)).toList();
    } catch (e) {
      print('Erro ao decodificar cache local: $e');
      return [];
    }
  }
}
