import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/Mobile/Qrcodes/home_qr.dart';
import 'package:checkutil/Mobile/User%20Driver/scaffold_driver.dart';
import 'package:checkutil/Mobile/User%20Inspect/scaffold_inspect.dart';
import 'package:checkutil/Test/screens/qr_scanner_page.dart';
import 'package:flutter/material.dart';

class HomeInspect extends StatefulWidget {
  final String tag;
  final String unidade;
  final String agendamentoId;

  const HomeInspect({
    required this.tag,
    required this.unidade,
    required this.agendamentoId,
    super.key,
  });

  @override
  _HomeInspectState createState() => _HomeInspectState();
}

class _HomeInspectState extends State<HomeInspect> {
  @override
  Widget build(BuildContext context) {
    return ScaffoldInspect(
      showAppBar: false,
      tag: widget.tag,
      unidade: widget.unidade,
      agendamentoId: widget.agendamentoId,
      currentTab: TabInspect.home,
      body: Stack(
        children: [
          // 🔹 Fundo com gradient que cobre toda a tela
          // 🔹 Fundo com gradient cobrindo 100% da tela
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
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
                              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.05),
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

                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 35),
                    child: GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 23,
                      mainAxisSpacing: 23,
                      childAspectRatio: 1.1,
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
                          icon: Icons.list_outlined,
                          title: 'Listar Atividades',
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFF9F43), Color(0xFFFF6B6B)],
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => HomeQRScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, size: 40, color: Colors.white),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: Colors.white, height: 1.2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
