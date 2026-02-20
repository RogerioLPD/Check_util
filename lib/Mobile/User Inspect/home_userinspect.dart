import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/Mobile/Qrcodes/home_qr.dart';
import 'package:checkutil/Mobile/User%20Driver/scaffold_driver.dart';
import 'package:checkutil/Mobile/User%20Inspect/scaffold_inspect.dart';
import 'package:checkutil/Mobile/User%20Inspect/user_scaffold.dart';
import 'package:checkutil/Test/screens/qr_scanner_page.dart';
import 'package:flutter/material.dart';

class HomeUserInspect extends StatefulWidget {
  final String unidade;
  final String? nomeLocal;

  const HomeUserInspect({
    required this.unidade,
    this.nomeLocal,
    super.key,
  });

  @override
  _HomeUserInspectState createState() => _HomeUserInspectState();
}

class _HomeUserInspectState extends State<HomeUserInspect> {
  @override
  Widget build(BuildContext context) {
    return ScaffoldUserInspect(
      showAppBar: false,
      unidade: widget.unidade,
      nomeLocal: widget.nomeLocal,
      currentTab: TabUserInspect.home,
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
                const SizedBox(height: 20),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 320, // 👈 CONTROLA A LARGURA DO CARD
                      ),
                      child: GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 1,
                          mainAxisSpacing: 23,
                          crossAxisSpacing: 23,
                          mainAxisExtent: 320, // 👈 ALTURA DO CARD (diminua aqui)
                        ),
                        itemCount: 1,
                        itemBuilder: (context, index) {
                          return _ActionCard(
                            icon: Icons.qr_code_scanner,
                            title: 'Escanear\nQR Code',
                            gradient: const LinearGradient(
                              colors: [Color(0xFF6C63FF), Color(0xFF5F27CD)],
                            ),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const QrScannerPage()),
                            ),
                          );
                        },
                      ),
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
