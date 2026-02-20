import 'dart:convert';
import 'package:checkutil/New/models/checklist_item_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_calendar/table_calendar.dart';

class AgendamentosProvider extends ChangeNotifier {
  static const String _storageKey = 'checklist_items';

  // 🔹 DADOS
  List<Map<String, dynamic>> agendamentos = [];
  List<Map<String, dynamic>> atividadesAtrasadas = [];
  List<Map<String, dynamic>> itensNaoConformes = [];
  Map<String, List<Map<String, dynamic>>> agendamentosComChecklist = {};

  // 🔹 ESTADO
  String? empresaId;
  DateTime selectedDate = DateTime.now();

  bool get pronto => empresaId != null;

  // ======================================================
  // 🔹 SINCRONIZAÇÃO COM EMPRESA + UNIDADE
  // ======================================================
  Future<void> syncComUnidade({
    required String empresaId,
    required String unidade,
  }) async {
    this.empresaId = empresaId;
    notifyListeners();
    await carregarAgendamentos(unidade);
  }

  // ======================================================
  // 🔹 FETCH BASE (SUPORTA RANGE)
  // ======================================================
  Future<void> _fetchPorPeriodo({
    required String unidadeSelecionada,
    required DateTime dataInicio,
    required DateTime dataFim,
  }) async {
    if (!pronto) {
      debugPrint('❌ Provider não pronto');
      return;
    }

    try {
      final inicio = DateTime(dataInicio.year, dataInicio.month, dataInicio.day);
      final fim = DateTime(dataFim.year, dataFim.month, dataFim.day, 23, 59, 59);

      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('🔍 FETCH AGENDAMENTOS (PERÍODO)');
      debugPrint('🏢 Empresa: $empresaId');
      debugPrint('🏭 Unidade: $unidadeSelecionada');
      debugPrint('📅 $inicio → $fim');

      final snapshot = await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(empresaId)
          .collection('Agendamentos')
          .where('unidade', isEqualTo: unidadeSelecionada)
          .where(
            'dataAgendada',
            isGreaterThanOrEqualTo: Timestamp.fromDate(inicio),
          )
          .where(
            'dataAgendada',
            isLessThanOrEqualTo: Timestamp.fromDate(fim),
          )
          .get();

      agendamentos = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      _processarChecklists();
      notifyListeners();

      debugPrint('✅ ${agendamentos.length} agendamentos carregados');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    } catch (e) {
      debugPrint('🔥 Erro ao buscar agendamentos: $e');
    }
  }

  // ======================================================
// 🔹 SETAR DATA ÚNICA (COMPATIBILIDADE COM TELAS ANTIGAS)
// ======================================================
  void setSelectedDate(DateTime date, String unidadeSelecionada) {
    selectedDate = date;

    buscarPorPeriodo(
      unidadeSelecionada: unidadeSelecionada,
      dataInicio: date,
      dataFim: date,
    );
  }

  // ======================================================
  // 🔹 BUSCAR HOJE (USADO NA HOME)
  // ======================================================
  Future<void> buscarHoje(String unidadeSelecionada) async {
    selectedDate = DateTime.now();
    await _fetchPorPeriodo(
      unidadeSelecionada: unidadeSelecionada,
      dataInicio: selectedDate,
      dataFim: selectedDate,
    );
  }

  // ======================================================
  // 🔹 BUSCAR POR RANGE (USADO NO DATE PICKER)
  // ======================================================
  Future<void> buscarPorPeriodo({
    required String unidadeSelecionada,
    required DateTime dataInicio,
    required DateTime dataFim,
  }) async {
    await _fetchPorPeriodo(
      unidadeSelecionada: unidadeSelecionada,
      dataInicio: dataInicio,
      dataFim: dataFim,
    );
  }

  Future<void> buscarAgendamentosPorTagUnidadeEPeriodo({
    required String tag,
    required String unidadeSelecionada,
    required DateTime dataInicio,
    required DateTime dataFim,
  }) async {
    if (!pronto) return;

    try {
      final inicio = DateTime(dataInicio.year, dataInicio.month, dataInicio.day);
      final fim = DateTime(dataFim.year, dataFim.month, dataFim.day, 23, 59, 59);

      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('🔍 FETCH AGENDAMENTOS POR TAG + UNIDADE + PERÍODO');
      debugPrint('🏢 Empresa: $empresaId');
      debugPrint('🏷️ Tag: $tag');
      debugPrint('🏭 Unidade: $unidadeSelecionada');
      debugPrint('📅 $inicio → $fim');

      final snapshot = await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(empresaId)
          .collection('Agendamentos')
          .where('tag', isEqualTo: tag)
          .where('unidade', isEqualTo: unidadeSelecionada)
          .where(
            'dataAgendada',
            isGreaterThanOrEqualTo: Timestamp.fromDate(inicio),
          )
          .where(
            'dataAgendada',
            isLessThanOrEqualTo: Timestamp.fromDate(fim),
          )
          .get();

      agendamentos = snapshot.docs.map((d) => {...d.data(), 'id': d.id}).toList();

      _processarChecklists();
      notifyListeners();

      debugPrint('✅ ${agendamentos.length} agendamentos carregados por tag + período');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    } catch (e) {
      debugPrint('🔥 Erro ao buscar agendamentos por tag + período: $e');
    }
  }

  // ======================================================
  // 🔹 ATIVIDADES ATRASADAS
  // ======================================================
  Future<void> buscarAtividadesAtrasadas(String unidadeSelecionada) async {
    if (!pronto) return;

    try {
      final now = DateTime.now();

      final snapshot = await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(empresaId)
          .collection('Agendamentos')
          .where('unidade', isEqualTo: unidadeSelecionada)
          .where('dataAgendada', isLessThan: Timestamp.fromDate(now))
          .get();

      atividadesAtrasadas = snapshot.docs
          .map((d) => {...d.data(), 'id': d.id})
          .where((a) => a['status'] != 'Concluído')
          .toList();

      notifyListeners();
    } catch (e) {
      debugPrint('🔥 Erro atividades atrasadas: $e');
    }
  }

  // ======================================================
  // 🔹 ITENS NÃO CONFORMES
  // ======================================================
  Future<void> listarItensNaoConformes(String unidadeSelecionada) async {
    if (!pronto) return;

    try {
      itensNaoConformes.clear();

      final snapshot = await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(empresaId)
          .collection('Checklist_finalizados')
          .where('unidade', isEqualTo: unidadeSelecionada)
          .get();

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final List itens = data['itens'] ?? [];
        for (final item in itens) {
          if (item is Map<String, dynamic> &&
              item['status']?.toString().toLowerCase() == 'não conforme') {
            itensNaoConformes.add({...item, 'agendamentoId': data['agendamentoId']});
          }
        }
      }

      notifyListeners();
    } catch (e) {
      debugPrint('🔥 Erro listarItensNaoConformes: $e');
    }
  }

  // ======================================================
// 🔹 REMOVER AGENDAMENTO
// ======================================================
  Future<void> removerAgendamento(String agendamentoId) async {
    if (empresaId == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(empresaId)
          .collection('Agendamentos')
          .doc(agendamentoId)
          .delete();

      agendamentos.removeWhere((a) => a['id'] == agendamentoId);
      agendamentosComChecklist.remove(agendamentoId);

      notifyListeners();

      debugPrint('🗑️ Agendamento removido: $agendamentoId');
    } catch (e) {
      debugPrint('🔥 Erro ao remover agendamento: $e');
    }
  }

// ======================================================
// 🔹 REMOVER ITEM NÃO CONFORME
// ======================================================
  Future<void> removerItemNaoConforme({
    required String agendamentoId,
    required String itemNome,
    required String dataFinalizacao,
    required String unidadeSelecionada,
  }) async {
    if (empresaId == null) return;

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(empresaId)
          .collection('Checklist_finalizados')
          .where('agendamentoId', isEqualTo: agendamentoId)
          .where('dataFinalizacao', isEqualTo: dataFinalizacao)
          .get();

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final List<Map<String, dynamic>> itens =
            List<Map<String, dynamic>>.from(data['itens'] ?? []);

        for (final item in itens) {
          if (item['item'] == itemNome &&
              item['status']?.toString().toLowerCase() == 'não conforme') {
            item['status'] = 'Conforme';
            break;
          }
        }

        await FirebaseFirestore.instance
            .collection('Empresas')
            .doc(empresaId)
            .collection('Checklist_finalizados')
            .doc(doc.id)
            .update({'itens': itens});
      }

      // 🔄 Atualiza lista após correção
      await listarItensNaoConformes(unidadeSelecionada);

      debugPrint('✅ Item não conforme removido: $itemNome');
    } catch (e) {
      debugPrint('🔥 Erro ao remover item não conforme: $e');
    }
  }

  // ======================================================
  // 🔹 CARREGAR TODOS (PADRÃO)
  // ======================================================
  Future<void> carregarAgendamentos(String unidadeSelecionada) async {
    await buscarHoje(unidadeSelecionada);
    await buscarAtividadesAtrasadas(unidadeSelecionada);
    await listarItensNaoConformes(unidadeSelecionada);
  }

  // ======================================================
  // 🔹 PROCESSAR CHECKLIST
  // ======================================================
  void _processarChecklists() {
    agendamentosComChecklist.clear();
    for (final a in agendamentos) {
      final id = a['id'];
      final List checklist = a['Checklist'] ?? [];
      agendamentosComChecklist[id] = checklist.map((item) {
        return {
          'item': item['item'],
          'status': item['status'],
          'tag': item['tag'],
          'createdAt':
              item['createdAt'] is Timestamp ? (item['createdAt'] as Timestamp).toDate() : null,
        };
      }).toList();
    }
  }

  // ======================================================
  // 🔹 CACHE
  // ======================================================
  Future<void> updateItemStatus(
    String id,
    ChecklistStatus status, {
    String? comment,
    String? photoPath,
    String? imageUrl,
  }) async {
    final items = await _loadFromCache();
    final index = items.indexWhere((i) => i.id == id);

    if (index != -1) {
      items[index] = items[index].copyWith(
        status: status,
        comment: comment,
        photoPath: imageUrl ?? photoPath,
        updatedAt: DateTime.now(),
      );
      await _saveItems(items);
    }
  }

  Future<void> _saveItems(List<ChecklistItemModel> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      json.encode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<ChecklistItemModel>> _loadFromCache() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_storageKey);
    if (data == null) return [];
    final List list = json.decode(data);
    return list.map((e) => ChecklistItemModel.fromJson(e)).toList();
  }
}
