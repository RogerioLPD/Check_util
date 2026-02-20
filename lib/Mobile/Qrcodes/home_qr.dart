// ignore: unused_import

import 'package:checkutil/Services/agendamentos_provider.dart';
import 'package:checkutil/Services/equipamentos.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart'; // kIsWeb

class HomeQRScreen extends StatefulWidget {
  const HomeQRScreen({super.key});

  @override
  State<HomeQRScreen> createState() => _HomeQRScreenState();
}

class _HomeQRScreenState extends State<HomeQRScreen> with SingleTickerProviderStateMixin {
  bool _sincronizou = false;
  late AnimationController _animationController;

  DateTime? _dataInicio;
  DateTime? _dataFim;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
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
              // ✅ Só aparece no Mobile e se puder voltar
              if (!kIsWeb && Navigator.canPop(context))
                IconButton(
                  icon: Icon(
                    Icons.arrow_back,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                  },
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
                  const SizedBox(height: 4),
                  Text(
                    'Atividades da unidade',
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
                icon: Icon(
                  Icons.date_range_rounded,
                  color: isDark ? Colors.white70 : Colors.grey[700],
                ),
                tooltip: 'Selecionar período',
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
                child: const Icon(
                  Icons.dashboard_rounded,
                  color: Colors.white,
                  size: 28,
                ),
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
            '${DateFormat('dd/MM/yyyy').format(_dataInicio!)}'
            ' até '
            '${DateFormat('dd/MM/yyyy').format(_dataFim!)}',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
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
          child: _buildCard(a, data, isDark),
        );
      },
    );
  }

  // ============================= CARD =============================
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
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'Equipamento: ',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white70 : Colors.grey[700],
                    ),
                  ),
                  TextSpan(
                    text: a['tipoEquipamento'] ?? '',
                    style: GoogleFonts.outfit(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                ],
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: 'Unidade: ',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white70 : Colors.grey[700],
                          ),
                        ),
                        TextSpan(
                          text: a['unidade'] ?? '',
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildStatus(' ${a['status'] ?? ''}'),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ============================= TAG =============================
  Widget _buildTag(String tag) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0EA5E9), Color(0xFF38BDF8)],
        ),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        tag,
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }

  // ============================= STATUS =============================
  Widget _buildStatus(String status) {
    final bool isPendente = status.toLowerCase() == 'pendente';

    final List<Color> gradientColors = isPendente
        // 🔴 Gradiente vermelho (pendente)
        ? const [
            Color(0xFF16A34A), // green-600
            Color(0xFF4ADE80), // green-400
          ]
        // 🟢 Gradiente verde (realizado)
        : const [
            Color(0xFFDC2626), // red-600
            Color(0xFFEF4444), // red-500
          ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradientColors),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        status.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.white,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  // ============================= EMPTY =============================
  Widget _buildEmptyState() {
    return Center(
      child: Text(
        'Nenhuma atividade encontrada',
        style: GoogleFonts.inter(
          fontSize: 16,
          color: const Color(0xFF64748B),
        ),
      ),
    );
  }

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

  // ============================= DATE SAFE =============================
  DateTime _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }
}
