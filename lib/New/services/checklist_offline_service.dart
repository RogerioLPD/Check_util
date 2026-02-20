import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/checklist_item_model.dart';

class ChecklistOfflineService {
  static String _key(String agendamentoId) => 'checklist_offline_$agendamentoId';

  /// Salva checklist offline
  static Future<void> save({
    required String agendamentoId,
    required String tag,
    required String unidade,
    required DateTime inicio,
    required List<ChecklistItemModel> items,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    final data = {
      'agendamentoId': agendamentoId,
      'tag': tag,
      'unidade': unidade,
      'inicio': inicio.toIso8601String(),
      'items': items
          .map((i) => {
                'id': i.id,
                'title': i.title,
                'description': i.description,
                'status': i.status.name,
                'comment': i.comment,
                'photoPath': i.photoPath, // LOCAL se offline
              })
          .toList(),
    };

    await prefs.setString(_key(agendamentoId), jsonEncode(data));
  }

  /// Lê checklist offline
  static Future<Map<String, dynamic>?> load(String agendamentoId) async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_key(agendamentoId));
    if (json == null) return null;
    return jsonDecode(json);
  }

  /// Remove após sincronizar
  static Future<void> clear(String agendamentoId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(agendamentoId));
  }
}
