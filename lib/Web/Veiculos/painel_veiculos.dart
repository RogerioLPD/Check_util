import 'package:checkutil/Services/equipamentos.dart';
import 'package:checkutil/Services/journey_provider.dart';
import 'package:checkutil/Services/naoconforme_veiculos.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class PainelVeiculos extends StatefulWidget {
  const PainelVeiculos({super.key});

  @override
  _PainelVeiculosState createState() => _PainelVeiculosState();
}

class _PainelVeiculosState extends State<PainelVeiculos> {
  bool _isLoading = true;
  int totalVeiculos = 0;
  int totalNaoConforme = 0;
  List<Map<String, dynamic>> listaNaoConformes = [];

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  Future<void> _carregarDados() async {
    try {
      // Carregar total de veículos
      final veiculos = await FirebaseFirestore.instance.collection("Veiculos").get();

      setState(() {
        totalVeiculos = veiculos.docs.length;
      });

      // Carregar itens não conformes
      final naoConformeProvider = Provider.of<ItensNaoConformesVeiculos>(context, listen: false);
      await naoConformeProvider.fetchItensNaoConformes();

      // Carregar Jornadas
      await Provider.of<JourneyProvider>(context, listen: false).loadJornadas();

      setState(() {
        listaNaoConformes = naoConformeProvider.itensNaoConformes;
        totalNaoConforme = listaNaoConformes.length;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      print("Erro ao carregar dados: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final journeysProv = Provider.of<JourneyProvider>(context);

    final activeVehicles = journeysProv.veiculosAtivos.length;
    final journeys = journeysProv.jornadas;

    final width = MediaQuery.of(context).size.width;
    final horizontalPadding = width >= 1400
        ? 48.0
        : width >= 1200
            ? 40.0
            : width >= 900
                ? 32.0
                : width >= 600
                    ? 24.0
                    : 16.0;

    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors:
              isDark ? [Color(0xFF0F172A), Color(0xFF1E293B)] : [Color(0xFFF8FAFC), Colors.white],
        ),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(isDark),
            const SizedBox(height: 40),

            // --------------------------
            // GRID DE MÉTRICAS
            // --------------------------
            _buildMetricsGrid(isDark, activeVehicles),

            const SizedBox(height: 40),

            // --------------------------
            // LISTA ITENS NÃO CONFORME
            // --------------------------
            Text(
              "Itens Não Conforme",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 16),

            if (listaNaoConformes.isEmpty)
              Text("Nenhum item não conforme encontrado.", style: TextStyle(fontSize: 16))
            else
              ListView.builder(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                itemCount: listaNaoConformes.length,
                itemBuilder: (context, index) => _buildNaoConformeCard(listaNaoConformes[index]),
              ),

            const SizedBox(height: 40),

            // --------------------------
            // LISTAGEM DE JORNADAS
            // --------------------------
            Text(
              "Jornadas Recentes",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 16),

            if (journeys.isEmpty)
              Text("Nenhuma jornada registrada.", style: TextStyle(fontSize: 16))
            else
              ListView.builder(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                itemCount: journeys.length,
                itemBuilder: (context, index) {
                  final j = journeys[index];
                  return _buildJourneyCard(j);
                },
              ),
          ],
        ),
      ),
    );
  }

  // --------------------------
  // HEADER
  // --------------------------
  Widget _buildHeader(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Dashboard de Veículos',
          style: GoogleFonts.inter(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Visão geral do sistema de gestão',
          style: GoogleFonts.inter(
            fontSize: 16,
            color: isDark ? Colors.white70 : Colors.grey[700],
          ),
        ),
      ],
    );
  }

  // --------------------------
  // MÉTRICAS DO GRID
  // --------------------------
  Widget _buildMetricsGrid(bool isDark, int activeVehicles) {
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
              title: "Total de Veículos",
              value: totalVeiculos.toString(),
              icon: Icons.local_shipping,
              gradientColors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
              isDark: isDark,
              delay: 0,
              compact: width < 700,
            ),
            _buildMetricCard(
              title: "Itens Não Conforme",
              value: totalNaoConforme.toString(),
              icon: Icons.warning_amber_rounded,
              gradientColors: [Color(0xFFEF4444), Color(0xFFB91C1C)],
              isDark: isDark,
              delay: 0,
              compact: width < 700,
            ),
            _buildMetricCard(
              title: "Veículos Ativos",
              value: activeVehicles.toString(),
              icon: Icons.directions_car_filled,
              gradientColors: [Color(0xFF10B981), Color(0xFF059669)],
              isDark: isDark,
              delay: 0,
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
                  //begin: Alignment.topLeft,
                  //end: Alignment.bottomRight,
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

  Widget _buildNaoConformeCard(Map<String, dynamic> item) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final String titulo = item['titulo'] ?? '';
    final String nomeItem = item['item'] ?? '';
    final String comentario = item['comentario'] ?? '';
    final String placa = item['placa'] ?? '';
    final String tipoVeiculo = item['tipoVeiculo'] ?? '';
    final Timestamp? dataTS = item['dataFinalizacao'];
    final String dataFormatada =
        dataTS != null ? DateFormat('dd/MM/yyyy – HH:mm').format(dataTS.toDate()) : '';
    final String imagem = item['imagem'] ?? '';

    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: Text(
              titulo.isNotEmpty ? titulo : nomeItem,
              style: const TextStyle(fontSize: 18),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Item: $nomeItem', style: const TextStyle(fontSize: 14)),
                if (placa.isNotEmpty) Text('Placa: $placa', style: const TextStyle(fontSize: 14)),
                if (tipoVeiculo.isNotEmpty)
                  Text('Tipo Veículo: $tipoVeiculo', style: const TextStyle(fontSize: 14)),
                if (comentario.isNotEmpty)
                  Text('Comentário: $comentario', style: const TextStyle(fontSize: 14)),
                if (dataFormatada.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text('Data: $dataFormatada'),
                  ),
                if (imagem.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Image.network(
                      imagem,
                      height: 150,
                      width: 150,
                      fit: BoxFit.cover,
                    ),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Fechar'),
              ),
            ],
          ),
        );
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
              //begin: Alignment.topLeft,
              //end: Alignment.bottomRight,
              colors: [Color.fromARGB(255, 159, 1, 1), Color.fromARGB(255, 124, 1, 1)]),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🔥 Cabeçalho com ícone + título
            Row(
              children: [
                const Icon(Icons.warning_rounded, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    titulo.isNotEmpty ? titulo : nomeItem,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 4),

            // 🔥 Informações secundárias
            Text('Placa: $placa', style: const TextStyle(color: Colors.white70)),
            Text('Tipo Veículo: $tipoVeiculo', style: const TextStyle(color: Colors.white70)),
            Text('Item: $nomeItem', style: const TextStyle(color: Colors.white70)),

            if (dataFormatada.isNotEmpty)
              Text('Data: $dataFormatada', style: const TextStyle(color: Colors.white70)),

            const SizedBox(height: 4),

            // 🔥 Comentário (opcional)
            if (comentario.isNotEmpty)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.comment, color: Colors.white70, size: 16),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Comentário: $comentario',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  // --------------------------
  // CARD DE JORNADA
  // --------------------------
  Widget _buildJourneyCard(Map<String, dynamic> j) {
    return Container(
      margin: EdgeInsets.only(bottom: 14),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blueGrey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Veículo: ${j['placa'] ?? ''}",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          SizedBox(height: 6),
          Row(
            children: [
              Text("Usuário: ${j['userName']}"),
              SizedBox(width: 8),
              Text(" ${j['userEmail']}"),
            ],
          ),
          Text("Unidade: ${j['unidade'] ?? ''}"),
          Row(
            children: [
              Text("KM início: ${j['startKm']} KM"),
              SizedBox(width: 8),
              Text("Data início: ${_formatDate(j['startAt'])}"),
            ],
          ),
          Row(
            children: [
              Text("KM final: ${j['endKm']} KM"),
              SizedBox(width: 8),
              Text("Data final: ${_formatDate(j['endAt'])}"),
            ],
          ),
          Text("Distância percorrida: ${j['distance']}KM"),
          Text("Status: ${j['status']}"),
        ],
      ),
    );
  }
}

String _formatDate(dynamic value) {
  if (value == null) return "-";

  try {
    DateTime dt;

    // Caso seja Timestamp do Firestore
    if (value is Timestamp) {
      dt = value.toDate();
    }
    // Caso venha como string ISO-8601
    else if (value is String) {
      dt = DateTime.parse(value);
    } else {
      return value.toString();
    }

    return "${dt.day.toString().padLeft(2, '0')}/"
        "${dt.month.toString().padLeft(2, '0')}/"
        "${dt.year} "
        "${dt.hour.toString().padLeft(2, '0')}:"
        "${dt.minute.toString().padLeft(2, '0')}";
  } catch (e) {
    return value.toString();
  }
}
