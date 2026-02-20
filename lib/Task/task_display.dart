import 'package:checkutil/Services/agendamentos_provider.dart';
import 'package:checkutil/Services/equipamentos.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

class CalendarioAgendamentosScreen extends StatefulWidget {
  const CalendarioAgendamentosScreen({super.key});

  @override
  State<CalendarioAgendamentosScreen> createState() => _CalendarioAgendamentosScreenState();
}

class _CalendarioAgendamentosScreenState extends State<CalendarioAgendamentosScreen> {
  bool isLoading = true;
  String? _ultimaEmpresa;
  String? _ultimaUnidade;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final unidadeProvider = context.watch<UnidadeProvider>();
    final agProvider = context.read<AgendamentosProvider>();

    final empresaId = unidadeProvider.empresaId;
    final unidade = unidadeProvider.unidadeSelecionada;

    if (empresaId == null || unidade == null) return;

    // 🔒 evita chamadas repetidas
    if (_ultimaEmpresa == empresaId && _ultimaUnidade == unidade) return;

    _ultimaEmpresa = empresaId;
    _ultimaUnidade = unidade;

    debugPrint('🔄 Sincronizando empresa e unidade');
    debugPrint('🏢 Empresa: $empresaId | 🏭 Unidade: $unidade');

    // 🔹 Chama o método correto do provider
    agProvider.syncComUnidade(
      empresaId: empresaId,
      unidade: unidade,
    );

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final unidadeSelecionada = context.watch<UnidadeProvider>().unidadeSelecionada;
    final agProvider = context.watch<AgendamentosProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Atividades Agendadas'),
        backgroundColor: Colors.teal,
        elevation: 4,
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today, color: Colors.white),
            onPressed: () => _mostrarCalendario(context, agProvider, unidadeSelecionada ?? ''),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: unidadeSelecionada == null
            ? const Center(
                child: Text(
                  'Selecione uma unidade para visualizar as atividades.',
                  style: TextStyle(fontSize: 16),
                ),
              )
            : isLoading
                ? const Center(child: CircularProgressIndicator())
                : agProvider.agendamentos.isEmpty
                    ? const Center(
                        child: Text(
                          'Nenhuma atividade agendada para este dia.',
                          style: TextStyle(fontSize: 16),
                        ),
                      )
                    : ListView.builder(
                        itemCount: agProvider.agendamentos.length,
                        itemBuilder: (context, index) {
                          final agendamento = agProvider.agendamentos[index];
                          final checklistItems =
                              agProvider.agendamentosComChecklist[agendamento['id']] ?? [];
                          final dataAgendada = (agendamento['dataAgendada'] as Timestamp).toDate();

                          return Card(
                            elevation: 8,
                            margin: const EdgeInsets.symmetric(vertical: 8.0),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            color: _getCardColor(
                              agendamento['checklistNome'] ?? '',
                              dataAgendada,
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(16.0),
                              title: Text(
                                '${agendamento['tipoEquipamento']} - ${agendamento['equipamento']}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Tipo de Inspeção: ${agendamento['checklistNome'] ?? ''}'),
                                  Text('Status: ${agendamento['status']}'),
                                  if (checklistItems.isNotEmpty)
                                    ...checklistItems.map(
                                      (item) => Card(
                                        margin:
                                            const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        child: Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: Text(
                                            'Item: ${item['item']} - Status: ${item['status']}',
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }

  void _mostrarCalendario(
      BuildContext context, AgendamentosProvider provider, String unidadeSelecionada) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16.0),
        child: TableCalendar(
          firstDay: DateTime.utc(2020, 1, 1),
          lastDay: DateTime.utc(2030, 12, 31),
          focusedDay: provider.selectedDate,
          selectedDayPredicate: (day) => isSameDay(provider.selectedDate, day),
          onDaySelected: (selectedDay, focusedDay) {
            provider.setSelectedDate(selectedDay, unidadeSelecionada);
            Navigator.pop(context);
          },
          locale: 'pt_BR',
          calendarFormat: CalendarFormat.month,
        ),
      ),
    );
  }

  Color _getCardColor(String checklistNome, DateTime dataAgendada) {
    final now = DateTime.now();
    final start = DateTime(dataAgendada.year, dataAgendada.month, dataAgendada.day, 7);
    late DateTime end;

    switch (checklistNome) {
      case 'Diário':
        end = DateTime(dataAgendada.year, dataAgendada.month, dataAgendada.day, 18);
        break;
      case 'Semanal':
        end = start.add(const Duration(days: 6, hours: 11));
        break;
      case 'Mensal':
        end = DateTime(dataAgendada.year, dataAgendada.month + 1, 0, 18);
        break;
      case 'Trimestral':
        end = DateTime(dataAgendada.year, dataAgendada.month + 3, 0, 18);
        break;
      case 'Anual':
        end = DateTime(dataAgendada.year, 12, 31, 18);
        break;
      default:
        end = start;
    }

    return now.isBefore(end) ? Colors.yellow.shade200 : Colors.red.shade200;
  }
}
