import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ChecklistFinalizadoOfflineService {
  static const String _key = 'checklists_finalizados_offline';

  /// SALVAR CHECKLIST FINALIZADO
  static Future<void> save(Map<String, dynamic> checklist) async {
    final prefs = await SharedPreferences.getInstance();

    final list = await getAll();

    // evita duplicar
    list.removeWhere(
      (c) => c['agendamentoId'] == checklist['agendamentoId'],
    );

    list.add(checklist);

    await prefs.setString(_key, jsonEncode(list));
  }

  /// PEGAR TODOS
  static Future<List<Map<String, dynamic>>> getAll() async {
    final prefs = await SharedPreferences.getInstance();

    final json = prefs.getString(_key);

    if (json == null) return [];

    return List<Map<String, dynamic>>.from(jsonDecode(json));
  }

  /// PEGAR POR AGENDAMENTO
  static Future<Map<String, dynamic>?> getByAgendamentoId(String agendamentoId) async {
    final list = await getAll();

    try {
      return list.firstWhere(
        (c) => c['agendamentoId'] == agendamentoId,
      );
    } catch (_) {
      return null;
    }
  }

  /// REMOVER POR AGENDAMENTO
  static Future<void> removeByAgendamentoId(String agendamentoId) async {
    final prefs = await SharedPreferences.getInstance();

    final list = await getAll();

    list.removeWhere(
      (c) => c['agendamentoId'] == agendamentoId,
    );

    await prefs.setString(_key, jsonEncode(list));
  }

  /// LIMPAR TODOS
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
