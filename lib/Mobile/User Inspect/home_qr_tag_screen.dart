import 'dart:convert';

import 'package:checkutil/Mobile/User%20Inspect/checklist_equipamento.dart';
import 'package:checkutil/New/services/checklist_equipamento_service.dart';
import 'package:checkutil/New/services/checklist_finalizado_offline_service.dart';
import 'package:checkutil/Services/agendamentos_provider.dart';
import 'package:checkutil/Services/equipamentos.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeQRTagScreen extends StatefulWidget {
  final String tag; // ✅ vem do QRCode
  final String unidade;

  const HomeQRTagScreen({
    super.key,
    required this.tag,
    required this.unidade,
  });

  @override
  State<HomeQRTagScreen> createState() => _HomeQRTagScreenState();
}

class _HomeQRTagScreenState extends State<HomeQRTagScreen> with SingleTickerProviderStateMixin {
  bool _sincronizou = false;
  late AnimationController _animationController;

  DateTime? _dataInicio;
  DateTime? _dataFim;
  bool _pressedBaixar = false;
  bool _pressedEnviar = false;

  @override
  void initState() {
    super.initState();
    _animationController =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..forward();
  }

  Future<void> _baixarAtividadeOffline(Map<String, dynamic> agendamento) async {
    try {
      final agendamentoId = agendamento['id']?.toString();

      if (agendamentoId == null || agendamentoId.isEmpty) {
        throw Exception('Agendamento inválido');
      }

      final prefs = await SharedPreferences.getInstance();

      // ✅ Evita download duplicado
      final existente = prefs.getString('checklist_offline_$agendamentoId');

      if (existente != null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Atividade já está offline')),
          );
        }
        return;
      }

      final checklistService = ChecklistEquipamentoService();

      final items = await checklistService.getChecklistByAgendamentoId(agendamentoId);

      if (items.isEmpty) {
        throw Exception('Checklist vazio');
      }

      final offlineData = {
        'agendamentoId': agendamentoId,
        'tag': agendamento['tag'],
        'unidade': agendamento['unidade'],
        'inicio': null,
        'fim': null,
        'offlineReady': true,
        'offlineCompleted': false,
        'sincronizado': false,
        'items': items.map((item) {
          return {
            'id': item.id,
            'title': item.title,
            'description': item.description,
            'status': item.status.name,
            'comment': '',
            'photoPath': null,
          };
        }).toList(),
      };

      await prefs.setString(
        'checklist_offline_$agendamentoId',
        jsonEncode(offlineData),
      );

      debugPrint('✅ Checklist salvo offline: $agendamentoId');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Atividade disponível offline')),
        );
      }
    } catch (e) {
      debugPrint('🔥 ERRO OFFLINE: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao baixar atividade')),
        );
      }
    }
  }

  Future<void> _enviarChecklistOfflineIndividual(String agendamentoId) async {
    try {
      final checklist = await ChecklistFinalizadoOfflineService.getByAgendamentoId(agendamentoId);

      if (checklist == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nenhum checklist offline encontrado')),
        );
        return;
      }

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

      final empresaId = userDoc.data()?['empresaId'];

      await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(empresaId)
          .collection('Checklist_finalizados')
          .add({
        'unidade': checklist['unidade'],
        'tag': checklist['tag'],
        'agendamentoId': checklist['agendamentoId'],
        'itens': checklist['itens'],
        'dataInicio': Timestamp.fromDate(DateTime.parse(checklist['inicio'])),
        'dataFinalizacao': Timestamp.fromDate(DateTime.parse(checklist['termino'])),
      });

      // remove só ele
      await ChecklistFinalizadoOfflineService.removeByAgendamentoId(agendamentoId);

      if (mounted) {
        await context.read<AgendamentosProvider>().removerAgendamento(agendamentoId);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Checklist enviado com sucesso')),
      );

      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Checklist enviado com sucesso')),
      );

      setState(() {});
    } catch (e) {
      debugPrint('Erro ao enviar checklist offline: $e');

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erro ao enviar checklist')),
      );
    }
  }

  Future<bool> _temChecklistOffline(String agendamentoId) async {
    final checklist = await ChecklistFinalizadoOfflineService.getByAgendamentoId(agendamentoId);

    return checklist != null;
  }

  Future<void> _salvarChecklistLocal(
    String checklistId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      'checklist_offline_$checklistId',
      jsonEncode(data),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final unidadeProvider = context.watch<UnidadeProvider>();
    final agProvider = context.read<AgendamentosProvider>();

    if (unidadeProvider.empresaId == null && !unidadeProvider.isLoading) {
      unidadeProvider.carregarUnidades();
      return;
    }

    final empresaId = unidadeProvider.empresaId;
    final unidade = unidadeProvider.unidadeSelecionada;

    if (empresaId != null && unidade != null && !_sincronizou) {
      _sincronizou = true;

      agProvider.syncComUnidade(
        empresaId: empresaId,
        unidade: unidade,
      );

      // ✅ busca do dia por TAG + UNIDADE
      agProvider.buscarAgendamentosPorTagUnidadeEPeriodo(
        tag: widget.tag,
        unidadeSelecionada: unidade,
        dataInicio: DateTime.now(),
        dataFim: DateTime.now(),
      );
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // ============================= BUILD =============================
  @override
  Widget build(BuildContext context) {
    final unidadeSelecionada = context.watch<UnidadeProvider>().unidadeSelecionada;
    final agProvider = context.watch<AgendamentosProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF0F172A), const Color(0xFF1E293B)]
              : [const Color(0xFFF8FAFC), Colors.white],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: unidadeSelecionada == null
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    _buildHeader(isDark),
                    if (_dataInicio != null && _dataFim != null)
                      _buildPeriodoSelecionado(unidadeSelecionada),
                    Expanded(
                      child: agProvider.agendamentos.isEmpty
                          ? _buildEmptyState()
                          : _buildList(agProvider, isDark),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // ============================= HEADER =============================
  Widget _buildHeader(bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              if (!kIsWeb && Navigator.canPop(context))
                IconButton(
                  icon: Icon(Icons.arrow_back, color: isDark ? Colors.white : Colors.black87),
                  onPressed: () => Navigator.pop(context),
                ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Atividades',
                    style: GoogleFonts.outfit(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  Text(
                    'TAG: ${widget.tag}',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      color: isDark ? Colors.white70 : Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ],
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.date_range_rounded, color: Colors.white),
                onPressed: _selecionarPeriodo,
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.dashboard_rounded, color: Colors.white, size: 28),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================= PERÍODO =============================
  Widget _buildPeriodoSelecionado(String unidade) {
    final agProvider = context.read<AgendamentosProvider>();

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Row(
        children: [
          const Icon(Icons.filter_alt_rounded, size: 16),
          const SizedBox(width: 8),
          Text(
            '${DateFormat('dd/MM/yyyy').format(_dataInicio!)} até ${DateFormat('dd/MM/yyyy').format(_dataFim!)}',
            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500),
          ),
          const Spacer(),
          TextButton(
            onPressed: () {
              setState(() {
                _dataInicio = null;
                _dataFim = null;
              });
              agProvider.buscarHoje(unidade);
            },
            child: const Text('Limpar'),
          ),
        ],
      ),
    );
  }

  // ============================= LISTA =============================
  Widget _buildList(AgendamentosProvider agProvider, bool isDark) {
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: agProvider.agendamentos.length,
      itemBuilder: (context, index) {
        final a = agProvider.agendamentos[index];
        final DateTime data = _parseDate(a['dataAgendada']);

        return AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            final slide = Tween<double>(begin: 40, end: 0).animate(
              CurvedAnimation(
                parent: _animationController,
                curve: Interval(
                  (index * 0.1).clamp(0.0, 1.0),
                  1.0,
                  curve: Curves.easeOutQuart,
                ),
              ),
            );

            return Transform.translate(
              offset: Offset(0, slide.value),
              child: child,
            );
          },
          child: GestureDetector(
            onTap: () {
              final agendamentoId = a['id'];

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChecklistEquipamentoScreen(
                    tag: a['tag'] ?? widget.tag,
                    agendamentoId: a['id'], // 👈 essencial
                    unidade: a['unidade'],
                  ),
                ),
              );
            },
            child: _buildCard(a, data, isDark),
          ),
        );
      },
    );
  }

  // ============================= CARD (IGUAL AO SEU) =============================
  Widget _buildCard(Map<String, dynamic> a, DateTime data, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E293B), const Color(0xFF334155)]
              : [Colors.white, Colors.white],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🔹 TOPO
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildTag('TAG: ${a['equipamento'] ?? ''}'),
                Text(
                  DateFormat('dd MMM', 'pt_BR').format(data).toUpperCase(),
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            Text(
              'Equipamento: ${a['tipoEquipamento'] ?? ''}',
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            if (a['periodicidade'] != null) ...[
              const SizedBox(height: 8),
              Text(
                'Tipo de inspeção: ${a['periodicidade']}',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: isDark ? Colors.white70 : Colors.grey[700],
                ),
              ),
              const SizedBox(height: 16),
            ],
            Text('Unidade: ${a['unidade'] ?? ''}'),

            const SizedBox(height: 20),

            // 🔽 BOTÃO OFFLINE
            FutureBuilder<bool>(
              future: _temChecklistOffline(a['id']),
              builder: (context, snapshot) {
                final temOffline = snapshot.data ?? false;

                return Row(
                  children: [
                    // 🔽 BOTÃO BAIXAR
                    Expanded(
                      child: GestureDetector(
                        onTapDown: (_) => setState(() => _pressedBaixar = true),
                        onTapUp: (_) => setState(() => _pressedBaixar = false),
                        onTapCancel: () => setState(() => _pressedBaixar = false),
                        onTap: () => _baixarAtividadeOffline(a),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0EA5E9), Color(0xFF38BDF8)],
                            ),
                            borderRadius: BorderRadius.circular(100),
                            boxShadow: _pressedBaixar
                                ? []
                                : [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.18),
                                      blurRadius: 10,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                          ),
                          child: OutlinedButton.icon(
                            onPressed: null, // 👈 desativa o gesture interno
                            icon: const Icon(Icons.download_rounded, color: Colors.white),
                            label: Text(
                              'Baixar atividade',
                              style: GoogleFonts.inter(fontSize: 12, color: Colors.white),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide.none,
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),

                    if (temOffline) ...[
                      const SizedBox(width: 12),

                      // ☁️ BOTÃO ENVIAR
                      Expanded(
                        child: GestureDetector(
                          onTapDown: (_) => setState(() => _pressedEnviar = true),
                          onTapUp: (_) => setState(() => _pressedEnviar = false),
                          onTapCancel: () => setState(() => _pressedEnviar = false),
                          onTap: () => _enviarChecklistOfflineIndividual(a['id']),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 120),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color.fromARGB(255, 233, 222, 14),
                                  Color.fromARGB(255, 248, 229, 56),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(100),
                              boxShadow: _pressedEnviar
                                  ? []
                                  : [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.18),
                                        blurRadius: 10,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                            ),
                            child: ElevatedButton.icon(
                              onPressed: null,
                              icon: const Icon(Icons.cloud_upload, color: Colors.white),
                              label: Text(
                                'Enviar offline',
                                style: GoogleFonts.inter(fontSize: 12, color: Colors.white),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                surfaceTintColor: Colors.transparent,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            )
          ],
        ),
      ),
    );
  }

  Widget _buildTag(String tag) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0EA5E9), Color(0xFF38BDF8)],
          ),
          borderRadius: BorderRadius.circular(100),
        ),
        child: Text(tag, style: GoogleFonts.inter(fontSize: 12, color: Colors.white)),
      );

  Widget _buildEmptyState() => const Center(
        child: Text('Nenhuma atividade encontrada'),
      );

  // ============================= DATE PICKER =============================
  Future<void> _selecionarPeriodo() async {
    final unidade = context.read<UnidadeProvider>().unidadeSelecionada;
    if (unidade == null) return;

    final agProvider = context.read<AgendamentosProvider>();

    final picked = await showDateRangePicker(
      context: context,
      locale: const Locale('pt', 'BR'),
      firstDate: DateTime(2023),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        _dataInicio = picked.start;
        _dataFim = picked.end;
      });

      await agProvider.buscarPorPeriodo(
        unidadeSelecionada: unidade,
        dataInicio: picked.start,
        dataFim: picked.end,
      );
    }
  }

  DateTime _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }
}
