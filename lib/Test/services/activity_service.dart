import 'package:checkutil/Test/models/activity.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class ActivityService {
  static const String _key = 'activities';

  Future<List<Activity>> getActivities() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_key);

    if (data == null) {
      final sampleData = _generateSampleActivities();
      await _saveActivities(sampleData);
      return sampleData;
    }

    final List<dynamic> jsonList = json.decode(data);
    return jsonList.map((json) => Activity.fromJson(json)).toList();
  }

  Future<void> _saveActivities(List<Activity> activities) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = activities.map((a) => a.toJson()).toList();
    await prefs.setString(_key, json.encode(jsonList));
  }

  Future<void> addActivity(Activity activity) async {
    final activities = await getActivities();
    activities.add(activity);
    await _saveActivities(activities);
  }

  Future<void> updateActivity(Activity activity) async {
    final activities = await getActivities();
    final index = activities.indexWhere((a) => a.id == activity.id);
    if (index != -1) {
      activities[index] = activity;
      await _saveActivities(activities);
    }
  }

  List<Activity> _generateSampleActivities() {
    final now = DateTime.now();
    return [
      Activity(
        id: '1',
        title: 'Manutenção preventiva ar-condicionado',
        description: 'Realizar manutenção preventiva nos sistemas de ar-condicionado do 3º andar',
        status: ActivityStatus.inProgress,
        priority: ActivityPriority.high,
        assignedTo: 'João Silva',
        dueDate: now.add(const Duration(days: 2)),
        createdAt: now.subtract(const Duration(days: 5)),
        updatedAt: now,
        location: '3º Andar - Sala 301',
        category: 'Manutenção',
      ),
      Activity(
        id: '2',
        title: 'Inspeção elétrica sala de servidores',
        description: 'Verificar instalações elétricas e quadro de distribuição',
        status: ActivityStatus.pending,
        priority: ActivityPriority.critical,
        assignedTo: 'Maria Santos',
        dueDate: now.subtract(const Duration(days: 1)),
        createdAt: now.subtract(const Duration(days: 10)),
        updatedAt: now.subtract(const Duration(days: 2)),
        location: 'Subsolo - Data Center',
        category: 'Inspeção',
      ),
      Activity(
        id: '3',
        title: 'Limpeza sistema de ventilação',
        description: 'Higienização completa dos dutos de ventilação',
        status: ActivityStatus.pending,
        priority: ActivityPriority.medium,
        assignedTo: 'Pedro Costa',
        dueDate: now.add(const Duration(days: 7)),
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now,
        location: 'Todos os andares',
        category: 'Limpeza',
      ),
      Activity(
        id: '4',
        title: 'Troca de filtros HVAC',
        description: 'Substituição de filtros do sistema HVAC',
        status: ActivityStatus.overdue,
        priority: ActivityPriority.high,
        assignedTo: 'Ana Oliveira',
        dueDate: now.subtract(const Duration(days: 3)),
        createdAt: now.subtract(const Duration(days: 15)),
        updatedAt: now.subtract(const Duration(days: 5)),
        location: '2º Andar',
        category: 'Manutenção',
      ),
      Activity(
        id: '5',
        title: 'Calibração sensores de temperatura',
        description: 'Calibrar todos os sensores de temperatura do edifício',
        status: ActivityStatus.completed,
        priority: ActivityPriority.medium,
        assignedTo: 'Carlos Mendes',
        dueDate: now.subtract(const Duration(days: 7)),
        createdAt: now.subtract(const Duration(days: 20)),
        updatedAt: now.subtract(const Duration(days: 8)),
        location: 'Todos os andares',
        category: 'Calibração',
      ),
      Activity(
        id: '6',
        title: 'Verificação sistema anti-incêndio',
        description: 'Teste completo do sistema de detecção e combate a incêndio',
        status: ActivityStatus.pending,
        priority: ActivityPriority.critical,
        assignedTo: 'João Silva',
        dueDate: now.add(const Duration(days: 1)),
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now,
        location: 'Todos os andares',
        category: 'Segurança',
      ),
    ];
  }
}
