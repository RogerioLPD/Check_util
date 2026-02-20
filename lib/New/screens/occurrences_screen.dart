import 'package:checkutil/New/models/occurrence_model.dart';
import 'package:checkutil/New/screens/checklist_screen.dart';
import 'package:checkutil/New/services/occurrence_service.dart';
import 'package:checkutil/New/widgets/filter_chip_button.dart';
import 'package:checkutil/New/widgets/occurrence_card.dart';
import 'package:checkutil/New/widgets/status_legend.dart';
import 'package:checkutil/Services/equipamentos.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class OccurrencesScreen extends StatefulWidget {
  const OccurrencesScreen({super.key});

  @override
  State<OccurrencesScreen> createState() => _OccurrencesScreenState();
}

class _OccurrencesScreenState extends State<OccurrencesScreen> {
  final OccurrenceService _occurrenceService = OccurrenceService();

  List<OccurrenceModel> _occurrences = [];
  OccurrenceStatus? _selectedFilter;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    final unidadeSelecionada =
        Provider.of<UnidadeProvider>(context, listen: false).unidadeSelecionada;

    final occurrences = await _occurrenceService.getOccurrences(
      unidade: unidadeSelecionada,
      filter: _selectedFilter,
    );

    setState(() {
      _occurrences = occurrences;
      _isLoading = false;
    });
  }

  void _setFilter(OccurrenceStatus? filter) {
    setState(() => _selectedFilter = filter);
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final unidadeSelecionada = Provider.of<UnidadeProvider>(context).unidadeSelecionada;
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
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: sectionSpacing,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _DashboardHeader(),
                    SizedBox(height: sectionSpacing),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(20, 20, 20, 16),
                      child: StatusLegend(),
                    ),

                    // 🔹 Chips de filtro — SEM overflow horizontal
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            FilterChipButton(
                              label: 'Todas',
                              isSelected: _selectedFilter == null,
                              onTap: () => _setFilter(null),
                            ),
                            const SizedBox(width: 8),
                            FilterChipButton(
                              label: 'Pendente',
                              isSelected: _selectedFilter == OccurrenceStatus.pendente,
                              onTap: () => _setFilter(OccurrenceStatus.pendente),
                            ),
                            const SizedBox(width: 8),
                            FilterChipButton(
                              label: 'Analisada',
                              isSelected: _selectedFilter == OccurrenceStatus.analisada,
                              onTap: () => _setFilter(OccurrenceStatus.analisada),
                            ),
                            const SizedBox(width: 8),
                            FilterChipButton(
                              label: 'Realizada',
                              isSelected: _selectedFilter == OccurrenceStatus.realizada,
                              onTap: () => _setFilter(OccurrenceStatus.realizada),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // 🔹 Lista SEM overflow
                    _isLoading
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.only(top: 40),
                              child: CircularProgressIndicator(),
                            ),
                          )
                        : _occurrences.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.only(top: 60),
                                child: Center(
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.info_outline,
                                        size: 64,
                                        color:
                                            Theme.of(context).colorScheme.primary.withOpacity(0.5),
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'Nenhuma ocorrência encontrada',
                                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface
                                                  .withOpacity(0.6),
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 20),
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _occurrences.length,
                                itemBuilder: (context, index) {
                                  final occurrence = _occurrences[index];
                                  return OccurrenceCard(
                                    occurrence: occurrence,
                                    onStatusChanged: (status) async {
                                      await _occurrenceService.updateOccurrenceStatus(
                                        occurrence.id,
                                        status,
                                      );
                                      await _loadData();
                                    },
                                  );
                                },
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
          'Lista de Ocorrências',
          style: GoogleFonts.inter(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Visão geral das ocorrências registradas',
          style: GoogleFonts.inter(
            fontSize: 15,
            color: isDark ? Colors.white60 : const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}
