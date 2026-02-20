import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/Ocorrencias/Novaocorrencia/nova_ocorrencia.dart';
import 'package:checkutil/Test/screens/journey_page.dart';
import 'package:checkutil/Test/screens/qr_scanner_page.dart';
import 'package:checkutil/Web/Veiculos/checklist_veiculos.dart';
import 'package:checkutil/Web/Veiculos/scaffold_motorista.dart';
import 'package:flutter/material.dart';

class UserMotorista extends StatefulWidget {
  final String placa;
  final String unidade;
  final String tipoVeiculo;

  const UserMotorista({
    required this.placa,
    required this.unidade,
    required this.tipoVeiculo,
    super.key,
  });

  @override
  _UserMotoristaState createState() => _UserMotoristaState();
}

class _UserMotoristaState extends State<UserMotorista> {
  @override
  Widget build(BuildContext context) {
    return ScaffoldMotorista(
      currentTab: TabMotorista.home,
      showAppBar: false,
      placa: widget.placa,
      unidade: widget.unidade,
      tipoVeiculo: widget.tipoVeiculo,
      body: Stack(
        children: [
          // 🔹 Fundo com gradient que cobre toda a tela
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  //begin: Alignment.topCenter,
                  //end: Alignment.bottomCenter,
                  colors: [
                    Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                    Theme.of(context).colorScheme.surface,
                  ],
                ),
              ),
            ),
          ),

          // 🔹 Conteúdo principal
          SafeArea(
            child: RepaintBoundary(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 🔸 Cabeçalho
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 24, 24, 24),
                    child: Row(
                      children: [
                        Builder(
                          builder: (context) => IconButton(
                            onPressed: () => Scaffold.of(context).openDrawer(),
                            icon: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Theme.of(context).colorScheme.primary,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.menu,
                                color: LightModeColors.lightPrimary,
                              ),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Bem-vindo!',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(color: LightModeColors.lightPrimary),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Selecione uma operação',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyLarge
                                    ?.copyWith(color: Colors.grey[600]),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    Theme.of(context).colorScheme.primary.withValues(alpha: 0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.notifications_outlined,
                            color: LightModeColors.lightPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 🔸 Grid principal
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(35, 30, 35, 0),
                      child: GridView.count(
                        crossAxisCount: 2,
                        crossAxisSpacing: 20,
                        mainAxisSpacing: 20,
                        childAspectRatio: 1.0,
                        children: [
                          _ActionCard(
                            icon: Icons.qr_code_scanner,
                            title: 'Escanear\nQR Code',
                            gradient: const LinearGradient(
                              colors: [Color(0xFF6C63FF), Color(0xFF5F27CD)],
                            ),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const QrScannerPage()),
                            ),
                          ),
                          _ActionCard(
                            icon: Icons.assignment_outlined,
                            title: 'Realizar\nInspeção',
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFF9F43), Color(0xFFFF6B6B)],
                            ),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChecklistPlacaScreen(
                                  placa: widget.placa,
                                  tipoVeiculo: widget.tipoVeiculo,
                                  unidade: widget.unidade,
                                ),
                              ),
                            ),
                          ),
                          _ActionCard(
                            icon: Icons.report_problem_outlined,
                            title: 'Registrar\nOcorrência',
                            gradient: const LinearGradient(
                              colors: [Color(0xFFEE5A6F), Color(0xFFFF6B9D)],
                            ),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => CadastrarOcorrenciaScreen(
                                        placa: widget.placa,
                                        unidade: widget.unidade,
                                        tipoVeiculo: widget.tipoVeiculo,
                                        tag: '',
                                      )),
                            ),
                          ),
                          _ActionCard(
                            icon: Icons.route_outlined,
                            title: 'Jornada',
                            gradient: const LinearGradient(
                              colors: [Color(0xFF10AC84), Color(0xFF00D9C0)],
                            ),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => JourneyPage(
                                        placa: widget.placa,
                                        tipoVeiculo: widget.tipoVeiculo,
                                        unidade: widget.unidade,
                                      )),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatefulWidget {
  final IconData icon;
  final String title;
  final Gradient gradient;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.gradient,
    required this.onTap,
  });

  @override
  State<_ActionCard> createState() => _ActionCardState();
}

class _ActionCardState extends State<_ActionCard> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );

    _scale = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOut,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scale,
      builder: (context, child) {
        return Transform.scale(
          scale: _scale.value,
          child: child,
        );
      },
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTapDown: (_) => _controller.forward(),
          onTapUp: (_) {
            _controller.reverse();
            widget.onTap();
          },
          onTapCancel: () => _controller.reverse(),
          splashColor: Colors.white.withValues(alpha: 0.15),
          highlightColor: Colors.white.withValues(alpha: 0.08),
          child: Container(
            decoration: BoxDecoration(
              gradient: widget.gradient,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                /// 🔹 ESPAÇO SUPERIOR (IGUAL AO INFERIOR)
                const Expanded(flex: 2, child: SizedBox()),

                /// 🔹 ÍCONE
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(
                    widget.icon,
                    size: 42,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 15),

                /// 🔹 TÍTULO
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                        letterSpacing: 0.3,
                      ),
                ),

                /// 🔹 ESPAÇO INFERIOR (MESMO TAMANHO DO SUPERIOR)
                const Expanded(flex: 2, child: SizedBox()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
