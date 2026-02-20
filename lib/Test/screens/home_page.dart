import 'package:checkutil/Services/agendamentos_provider.dart';
import 'package:checkutil/Services/equipamentos.dart';
import 'package:checkutil/Test/widgets/custom_expandable_list.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class DashboardContent extends StatefulWidget {
  const DashboardContent({super.key});

  @override
  State<DashboardContent> createState() => _DashboardContentState();
}

class _DashboardContentState extends State<DashboardContent> with SingleTickerProviderStateMixin {
  bool _sincronizou = false;
  String? _ultimaUnidade;
  String? _ultimaEmpresa;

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
  Widget build(BuildContext context) {
    // 🔥 ISSO é o que faz o widget reagir em tempo real
    final unidadeSelecionada = context.watch<UnidadeProvider>().unidadeSelecionada;
    final empresaId = context.watch<UnidadeProvider>().empresaId;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final width = MediaQuery.of(context).size.width;

    final horizontalPadding = width >= 900 ? 32.0 : 16.0;
    final sectionSpacing = width >= 900 ? 40.0 : 24.0;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF0F172A), Color(0xFF1E293B)]
              : const [Color(0xFFF8FAFC), Color(0xFFFFFFFF)],
        ),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: sectionSpacing,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _DashboardHeader(),
            SizedBox(height: sectionSpacing),
            _buildMetricsGrid(isDark),
            SizedBox(height: sectionSpacing),
            _buildChartsSection(isDark),
            SizedBox(height: sectionSpacing),
            const _DashboardExpandableList(),
          ],
        ),
      ),
    );
  }

  // ───────────────── METRICS GRID ─────────────────

  Widget _buildMetricsGrid(bool isDark) {
    return Consumer<AgendamentosProvider>(
      builder: (_, ag, __) {
        final atrasadas = ag.atividadesAtrasadas.length;
        final hoje = ag.agendamentos.length;
        final naoConformes = ag.itensNaoConformes.length;

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;

            int columns;
            double ratio;

            if (width < 600) {
              columns = 1;
              ratio = 1.2;
            } else if (width < 900) {
              columns = 2;
              ratio = 1.4;
            } else {
              columns = 3;

              // ✅ Aqui está a correção real:
              ratio = 1.15; // cards mais altos para não achatar
            }

            return GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: columns,
              crossAxisSpacing: 24,
              mainAxisSpacing: 24,

              // ✅ equilíbrio perfeito
              childAspectRatio: ratio,
              children: [
                _buildMetricCard(
                  title: 'Atividades Atrasadas',
                  value: atrasadas.toString(),
                  icon: Icons.warning_rounded,
                  gradientColors: const [Color(0xFFEF4444), Color(0xFFDC2626)],
                  isDark: isDark,
                  compact: width < 700,
                ),
                _buildMetricCard(
                  title: 'Atividades do Dia',
                  value: hoje.toString(),
                  icon: Icons.today_rounded,
                  gradientColors: const [Color(0xFFF59E0B), Color(0xFFD97706)],
                  isDark: isDark,
                  compact: width < 700,
                ),
                _buildMetricCard(
                  title: 'Itens Não Conformes',
                  value: naoConformes.toString(),
                  icon: Icons.error_rounded,
                  gradientColors: const [Color(0xFFEC4899), Color(0xFFDB2777)],
                  isDark: isDark,
                  compact: width < 700,
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required List<Color> gradientColors,
    required bool isDark,
    required bool compact,
  }) {
    return Container(
      padding: EdgeInsets.all(compact ? 20 : 28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E293B), const Color(0xFF334155)]
              : [Colors.white, Colors.white],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ✅ Ícone no topo
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: gradientColors),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              icon,
              size: compact ? 24 : 30,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 18),

          // ✅ Valor principal
          Text(
            value,
            style: TextStyle(
              fontSize: compact ? 28 : 36,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),

          const SizedBox(height: 6),

          // ✅ Espaço flexível que empurra o título para baixo
          const Spacer(),

          // ✅ Título sempre no rodapé
          Text(
            title,
            style: TextStyle(
              fontSize: compact ? 14 : 16,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white70 : Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────── CHARTS ─────────────────

  Widget _buildChartsSection(bool isDark) {
    return Consumer<AgendamentosProvider>(
      builder: (_, ag, __) {
        final data = {
          'Do Dia': ag.agendamentos.length,
          'Atrasadas': ag.atividadesAtrasadas.length,
          'Não Conformes': ag.itensNaoConformes.length,
        };

        return Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xFF1E293B), const Color(0xFF334155)]
                  : [Colors.white, Colors.white],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.3 : 0.06),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Distribuição das Atividades',
                style: GoogleFonts.inter(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 220,
                child: PieChart(
                  PieChartData(
                    sections: _buildPieChartSections(data),
                    centerSpaceRadius: 60,
                    sectionsSpace: 2,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<PieChartSectionData> _buildPieChartSections(Map<String, int> data) {
    final colors = [
      const Color(0xFFF59E0B),
      const Color(0xFF6366F1),
      const Color(0xFF10B981),
    ];

    int index = 0;
    return data.entries.map((entry) {
      final color = colors[index++ % colors.length];
      return PieChartSectionData(
        value: entry.value.toDouble(),
        title: entry.value.toString(),
        color: color,
        radius: 50,
        titleStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      );
    }).toList();
  }
}

// ───────────────── HEADER ─────────────────

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Dashboard de Facilities',
          style: GoogleFonts.inter(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Visão geral do sistema de gestão',
          style: GoogleFonts.inter(
            fontSize: 15,
            color: isDark ? Colors.white60 : const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}

// ───────────────── LISTA ─────────────────

class _DashboardExpandableList extends StatelessWidget {
  const _DashboardExpandableList();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Selector<AgendamentosProvider, List<Map<String, dynamic>>>(
      selector: (_, p) => p.agendamentos,
      builder: (_, agendamentos, __) {
        final now = DateTime.now();

        final hoje = agendamentos.where((a) {
          if (a['dataAgendada'] is Timestamp) {
            final d = (a['dataAgendada'] as Timestamp).toDate();
            return d.year == now.year && d.month == now.month && d.day == now.day;
          }
          return false;
        }).toList();

        return CustomExpandableList(
          title: 'Atividades do Dia',
          items: hoje,
          useGrid: true,
          isDark: isDark,
          itemBuilder: (context, agendamento) {
            final data = (agendamento['dataAgendada'] as Timestamp).toDate();
            return Text(
              '${agendamento['equipamento']} - '
              '${DateFormat('dd/MM/yyyy HH:mm').format(data)}',
            );
          },
        );
      },
    );
  }
}

// ───────────────── METRIC CONTENT ─────────────────

class _MetricCardContent extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final List<Color> gradientColors;
  final bool isDark;
  final bool compact;

  const _MetricCardContent({
    required this.title,
    required this.value,
    required this.icon,
    required this.gradientColors,
    required this.isDark,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(compact ? 10 : 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: gradientColors),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(height: 20),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: compact ? 32 : 42,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 14,
            color: isDark ? Colors.white60 : const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}
