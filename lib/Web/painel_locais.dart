import 'package:checkutil/Services/local_provider.dart';
import 'package:checkutil/Services/naoconforme_locais.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class PainelLocais extends StatefulWidget {
  final String empresaId;

  const PainelLocais({super.key, required this.empresaId});

  @override
  State<PainelLocais> createState() => _PainelLocaisState();
}

class _PainelLocaisState extends State<PainelLocais> {
  bool _isLoading = true;

  int totalLocais = 0;
  int totalNaoConforme = 0;
  int checklistsHoje = 0;

  List<Map<String, dynamic>> listaNaoConformes = [];

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  Future<void> _carregarDados() async {
    try {
      final locaisProvider = Provider.of<LocalProvider>(context, listen: false);

      final naoConformeProvider = Provider.of<ItensNaoConformesLocais>(context, listen: false);

      totalLocais = await locaisProvider.quantidadeLocais();
      checklistsHoje = await locaisProvider.quantidadeChecklistsHoje();

      // ✅ CHAMADA CORRETA
      await naoConformeProvider.fetchItensNaoConformes();

      listaNaoConformes = naoConformeProvider.itensNaoConformes;
      totalNaoConforme = listaNaoConformes.length;

      setState(() => _isLoading = false);
    } catch (e) {
      setState(() => _isLoading = false);
      debugPrint("Erro ao carregar dados: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF0F172A), Color(0xFF1E293B)]
              : const [Color(0xFFF8FAFC), Colors.white],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(isDark),
            const SizedBox(height: 40),

            _buildMetricsGrid(isDark),

            const SizedBox(height: 40),

            // --------------------------
            // ITENS NÃO CONFORME
            // --------------------------
            Text(
              "Itens Não Conforme",
              style: GoogleFonts.inter(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            if (listaNaoConformes.isEmpty)
              const Text("Nenhum item não conforme encontrado.")
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: listaNaoConformes.length,
                itemBuilder: (context, index) => _buildNaoConformeCard(listaNaoConformes[index]),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================
  Widget _buildHeader(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Dashboard de Locais',
          style: GoogleFonts.inter(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Visão geral das inspeções por local',
          style: GoogleFonts.inter(
            fontSize: 16,
            color: isDark ? Colors.white70 : Colors.grey[700],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // MÉTRICAS
  // ============================================================
  Widget _buildMetricsGrid(bool isDark) {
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
          ratio = 1.15; // 🔥 mesmo ajuste do original
        }

        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: columns,
          crossAxisSpacing: 24,
          mainAxisSpacing: 24,
          childAspectRatio: ratio,
          children: [
            _buildMetricCard(
              title: "Total de Locais",
              value: totalLocais.toString(),
              icon: Icons.location_on,
              gradientColors: const [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
              isDark: isDark,
              delay: 0,
              compact: width < 700,
            ),
            _buildMetricCard(
              title: "Itens Não Conforme",
              value: totalNaoConforme.toString(),
              icon: Icons.warning_amber_rounded,
              gradientColors: const [Color(0xFFEF4444), Color(0xFFB91C1C)],
              isDark: isDark,
              delay: 100,
              compact: width < 700,
            ),
            _buildMetricCard(
              title: "Checklists Hoje",
              value: checklistsHoje.toString(),
              icon: Icons.check_circle,
              gradientColors: const [Color(0xFF10B981), Color(0xFF059669)],
              isDark: isDark,
              delay: 200,
              compact: width < 700,
            ),
          ],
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
    required int delay,
    required bool compact,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 600 + delay),
      curve: Curves.easeOutCubic,
      builder: (context, animValue, child) {
        final cardPadding = EdgeInsets.all(compact ? 20 : 28);
        final iconWrapperPadding = EdgeInsets.all(compact ? 10 : 12);
        final iconSize = compact ? 24.0 : 28.0;
        final trendIconSize = compact ? 20.0 : 24.0;
        final valueFontSize = compact ? 32.0 : 42.0;
        final titleFontSize = compact ? 13.0 : 14.0;

        return Transform.scale(
          scale: 0.8 + (0.2 * animValue),
          child: Opacity(
            opacity: animValue,
            child: Container(
              padding: cardPadding,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? const [Color(0xFF1E293B), Color(0xFF334155)]
                      : const [Colors.white, Colors.white],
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: iconWrapperPadding,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: gradientColors),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: gradientColors[0].withValues(alpha: 0.4),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(icon, color: Colors.white, size: iconSize),
                      ),
                      Icon(
                        Icons.trending_up_rounded,
                        color: gradientColors[0],
                        size: trendIconSize,
                      ),
                    ],
                  ),
                  SizedBox(height: compact ? 16 : 24),
                  Text(
                    value,
                    style: GoogleFonts.inter(
                      fontSize: valueFontSize,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                      letterSpacing: -1,
                    ),
                  ),
                  SizedBox(height: compact ? 6 : 8),
                  const Spacer(),
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: titleFontSize,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white60 : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // CARD NÃO CONFORME (MANTIDO)
  // ============================================================
  Widget _buildNaoConformeCard(Map<String, dynamic> item) {
    final Timestamp? dataTS = item['dataFinalizacao'];
    final data = dataTS != null ? DateFormat('dd/MM/yyyy – HH:mm').format(dataTS.toDate()) : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF9F0101), Color(0xFF7C0101)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.warning, color: Colors.white),
              SizedBox(width: 8),
              Text(
                "Item Não Conforme",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text("Local: ${item['nomeLocal']}", style: const TextStyle(color: Colors.white70)),
          Text("Item: ${item['item']}", style: const TextStyle(color: Colors.white70)),
          if (item['comentario'] != null && item['comentario'] != '')
            Text("Comentário: ${item['comentario']}",
                style: const TextStyle(color: Colors.white70)),
          if (data.isNotEmpty) Text("Data: $data", style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }
}
