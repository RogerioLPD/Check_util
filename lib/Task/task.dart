import 'package:checkutil/Services/equipamentos.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

class AgendamentoScreen extends StatefulWidget {
  const AgendamentoScreen({super.key});

  @override
  State<AgendamentoScreen> createState() => _AgendamentoScreenState();
}

class _AgendamentoScreenState extends State<AgendamentoScreen> {
  String? unidadeSelecionada;
  String? selectedEquipment;
  String? selectedEquipmentType;
  String? selectedEquipmentId;

  DateTime selectedDate = DateTime.now();
  bool isLoading = false;

  List<Map<String, String>> equipmentList = [];

  String selectedChecklistType = 'Diário';

  final List<String> checklistTypes = [
    'Diário',
    'Semanal',
    'Mensal',
    'Trimestral',
    'Anual',
  ];

  LinearGradient appGradient(bool isDark) {
    return LinearGradient(
      colors: isDark
          ? const [Color(0xFF0F172A), Color(0xFF1E293B)]
          : const [Color(0xFFF8FAFC), Color(0xFFFFFFFF)],
    );
  }

  @override
  void initState() {
    super.initState();
    unidadeSelecionada = Provider.of<UnidadeProvider>(context, listen: false).unidadeSelecionada;
    _fetchEquipmentList();
  }

  // 🔹 BUSCA EQUIPAMENTOS DA EMPRESA
  Future<void> _fetchEquipmentList() async {
    if (unidadeSelecionada == null || unidadeSelecionada!.isEmpty) return;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

      if (!userDoc.exists) return;

      final empresaId = userDoc.data()?['empresaId'];
      if (empresaId == null || empresaId.isEmpty) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(empresaId)
          .collection('Equipamentos')
          .where('unidade', isEqualTo: unidadeSelecionada)
          .orderBy('createdAt', descending: true)
          .get();

      setState(() {
        equipmentList = snapshot.docs.map((doc) {
          final data = doc.data();
          return {
            'tipoEquipamento': data['tipoEquipamento']?.toString() ?? 'Desconhecido',
            'tag': data['tag']?.toString() ?? 'Sem tag',
            'id': doc.id,
          };
        }).toList();
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao buscar equipamentos: $e')),
      );
    }
  }

  // 🔹 AGENDAR ATIVIDADE
  Future<void> _scheduleChecklist() async {
    if (selectedEquipment == null || selectedEquipmentId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione um equipamento')),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

      final empresaId = userDoc.data()?['empresaId'];
      if (empresaId == null || empresaId.isEmpty) return;

      // 🔹 BUSCA CHECKLIST DO EQUIPAMENTO (ARRAY NO DOCUMENTO)
      final equipamentoDoc = await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(empresaId)
          .collection('Equipamentos')
          .doc(selectedEquipmentId)
          .get();

      if (!equipamentoDoc.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Equipamento não encontrado')),
        );
        return;
      }

      final data = equipamentoDoc.data()!;
      final List<dynamic> checklist = data['checklist'] ?? [];

      if (checklist.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Este equipamento não possui checklist')),
        );
        return;
      }

      // 🔹 GERA DATAS COM BASE NA PERIODICIDADE
      List<DateTime> datasAgendamento = [];
      DateTime baseDate = selectedDate;

      final firstDayOfMonth = DateTime(selectedDate.year, selectedDate.month, 1);
      final lastDayOfMonth = DateTime(selectedDate.year, selectedDate.month + 1, 0);

      switch (selectedChecklistType) {
        case 'Diário':
          DateTime current = firstDayOfMonth;
          while (!current.isAfter(lastDayOfMonth)) {
            datasAgendamento.add(current);
            current = current.add(const Duration(days: 1));
          }
          break;

        case 'Semanal':
          DateTime current = firstDayOfMonth;

          // Garante que começa na data selecionada ou após ela
          if (current.isBefore(selectedDate)) {
            current = selectedDate;
          }

          while (!current.isAfter(lastDayOfMonth)) {
            datasAgendamento.add(current);
            current = current.add(const Duration(days: 7));
          }
          break;

        case 'Mensal':
          datasAgendamento.add(
            DateTime(selectedDate.year, selectedDate.month, selectedDate.day),
          );
          break;

        case 'Trimestral':
          datasAgendamento.add(
            DateTime(selectedDate.year, selectedDate.month + 3, selectedDate.day),
          );
          break;

        case 'Anual':
          datasAgendamento.add(
            DateTime(selectedDate.year + 1, selectedDate.month, selectedDate.day),
          );
          break;
      }

      // 🔹 CRIA AGENDAMENTOS
      for (var date in datasAgendamento) {
        DateTime dateInBrazil = date.subtract(const Duration(hours: 3));

        final existing = await FirebaseFirestore.instance
            .collection('Empresas')
            .doc(empresaId)
            .collection('Agendamentos')
            .where('equipamentoId', isEqualTo: selectedEquipmentId)
            .where('dataAgendada', isEqualTo: Timestamp.fromDate(dateInBrazil))
            .get();

        if (existing.docs.isNotEmpty) continue;

        final agendamentoRef = await FirebaseFirestore.instance
            .collection('Empresas')
            .doc(empresaId)
            .collection('Agendamentos')
            .add({
          'unidade': unidadeSelecionada,
          'equipamento': selectedEquipment,
          'equipamentoId': selectedEquipmentId,
          'tipoEquipamento': selectedEquipmentType,
          'tag': selectedEquipment,
          'dataAgendada': Timestamp.fromDate(dateInBrazil),
          'periodicidade': selectedChecklistType,
          'status': 'pendente',
          'createdAt': DateTime.now(),
        });

        // 🔹 CLONA CHECKLIST DO EQUIPAMENTO
        for (final item in checklist) {
          await agendamentoRef.collection('Checklist').add({
            'titulo': item['titulo'],
            'descricao': item['descricao'],
            'status': 'pendente',
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Agendamento criado com sucesso!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao agendar: $e')),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  Widget buildGradientDropdown<T>({
    required bool isDark,
    required T? value,
    required String hint,
    required List<DropdownMenuItem<T>> items,
    required void Function(T?) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        gradient: appGradient(isDark),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white12 : Colors.black12,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          hint: Text(
            hint,
            style: GoogleFonts.inter(
              color: isDark ? Colors.white60 : Colors.black54,
            ),
          ),
          isExpanded: true,
          icon: Icon(
            Icons.keyboard_arrow_down,
            color: isDark ? Colors.white70 : Colors.black54,
          ),
          dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          style: GoogleFonts.inter(
            color: isDark ? Colors.white : Colors.black87,
          ),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: appGradient(isDark),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _DashboardHeader(),
              const SizedBox(height: 32),
              buildGradientDropdown<String>(
                isDark: isDark,
                value: selectedEquipment,
                hint: 'Selecione um equipamento',
                items: equipmentList.map((e) {
                  return DropdownMenuItem(
                    value: e['tag'],
                    child: Text('${e['tipoEquipamento']} • ${e['tag']}'),
                  );
                }).toList(),
                onChanged: (value) {
                  final equip = equipmentList.firstWhere((e) => e['tag'] == value);
                  setState(() {
                    selectedEquipment = equip['tag'];
                    selectedEquipmentId = equip['id'];
                    selectedEquipmentType = equip['tipoEquipamento'];
                  });
                },
              ),
              const SizedBox(height: 16),
              buildGradientDropdown<String>(
                isDark: isDark,
                value: selectedChecklistType,
                hint: 'Tipo de inspeção',
                items: checklistTypes
                    .map(
                      (e) => DropdownMenuItem(
                        value: e,
                        child: Text(e),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => selectedChecklistType = v!),
              ),
              const SizedBox(height: 24),
              TableCalendar(
                firstDay: DateTime.utc(2020),
                lastDay: DateTime.utc(2030),
                focusedDay: selectedDate,
                selectedDayPredicate: (day) => isSameDay(day, selectedDate),
                onDaySelected: (day, _) => setState(() => selectedDate = day),
                locale: 'pt_BR',
                calendarStyle: CalendarStyle(
                  todayDecoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.black12,
                    shape: BoxShape.circle,
                  ),
                  selectedDecoration: BoxDecoration(
                    color: isDark ? Colors.white38 : Colors.black26,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: isLoading ? null : _scheduleChecklist,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: appGradient(isDark),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark ? Colors.white12 : Colors.black12,
                      ),
                    ),
                    child: Center(
                      child: isLoading
                          ? const CircularProgressIndicator(strokeWidth: 2)
                          : Text(
                              'Agendar Atividade',
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Agendar Atividade',
          style: GoogleFonts.inter(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Agende uma nova atividade de inspeção',
          style: GoogleFonts.inter(
            fontSize: 15,
            color: isDark ? Colors.white60 : const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}
