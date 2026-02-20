import 'package:checkutil/Login/login.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class CustomNavigationBar extends StatefulWidget {
  final void Function(String section) onNavItemTap;

  const CustomNavigationBar({super.key, required this.onNavItemTap});

  @override
  State<CustomNavigationBar> createState() => _CustomNavigationBarState();
}

class _CustomNavigationBarState extends State<CustomNavigationBar> {
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > 800;
    final logoSize = screenWidth * 0.06;

    return Container(
      height: 80,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          /// 🔹 Logo
          Row(
            children: [
              Image.asset(
                "assets/images/Home.png",
                width: logoSize.clamp(40.0, 80.0),
                height: logoSize.clamp(40.0, 80.0),
                fit: BoxFit.contain,
              ).animate().slideX(begin: -1).fadeIn(),
              const SizedBox(width: 16),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Check Util',
                    style: Theme.of(context).textTheme.titleLarge!.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                  ),
                  Text(
                    'Gestão de Facilities',
                    style: Theme.of(context).textTheme.bodySmall!.copyWith(color: Colors.grey[600]),
                  ),
                ],
              ),
            ],
          ),

          /// 🔹 Navegação
          if (isWide)
            Flexible(
              child: Wrap(
                spacing: 16,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _buildNavItem('Recursos'),
                  _buildNavItem('Benefícios'),
                  _buildNavItem('Contato'),
                  _buildCTA(context),
                ],
              ),
            )
          else
            IconButton(
              icon: Icon(
                Icons.menu,
                color: Colors.grey[700],
              ),
              onPressed: () => _openFullscreenMenu(context),
            ).animate().slideX(begin: 1, duration: 500.ms).fadeIn(),
        ],
      ),
    );
  }

  /// 🔹 Item desktop
  Widget _buildNavItem(String title) {
    return TextButton(
      onPressed: () => widget.onNavItemTap(title),
      child: Text(
        title,
        style: Theme.of(context).textTheme.bodyLarge!.copyWith(
              color: Colors.grey[700],
              fontWeight: FontWeight.w500,
            ),
      ),
    ).animate().slideY(begin: -1).fadeIn();
  }

  Widget _buildCTA(BuildContext context) {
    return ElevatedButton(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const LoginPage(
              placa: '',
              unidade: '',
              tipoVeiculo: '',
              tag: '',
              agendamentoId: '',
            ),
          ),
        );
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: const Text('Começar Agora'),
    ).animate().slideX(begin: 1, duration: 600.ms).fadeIn();
  }

  // ============================================================
  // 🔥 MENU FULLSCREEN MOBILE + LATERAL ANIMADO
  // ============================================================

  void _openFullscreenMenu(BuildContext context) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierDismissible: true,
        pageBuilder: (_, __, ___) {
          return _MobileFullscreenMenu(
            onItemTap: (section) {
              widget.onNavItemTap(section);
            },
          );
        },
        transitionsBuilder: (_, animation, __, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          );
        },
      ),
    );
  }
}

/// ============================================================
/// 🔹 MENU MOBILE FULLSCREEN
/// ==================================]\==========================

class _MobileFullscreenMenu extends StatelessWidget {
  final void Function(String section) onItemTap;

  const _MobileFullscreenMenu({required this.onItemTap});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black.withOpacity(0.4),
      body: SafeArea(
        child: Row(
          children: [
            /// 🔹 Menu lateral
            Container(
              width: MediaQuery.of(context).size.width * 0.75,
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// Fechar
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),

                  const SizedBox(height: 24),

                  _MobileMenuItem(
                    icon: Icons.widgets_outlined,
                    title: 'Recursos',
                    index: 0,
                    onTap: () {
                      Navigator.pop(context);
                      onItemTap('Recursos');
                    },
                  ),
                  _MobileMenuItem(
                    icon: Icons.star_outline,
                    title: 'Benefícios',
                    index: 1,
                    onTap: () {
                      Navigator.pop(context);
                      onItemTap('Benefícios');
                    },
                  ),
                  _MobileMenuItem(
                    icon: Icons.mail_outline,
                    title: 'Contato',
                    index: 2,
                    onTap: () {
                      Navigator.pop(context);
                      onItemTap('Contato');
                    },
                  ),

                  const Spacer(),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginPage(
                              placa: '',
                              unidade: '',
                              tipoVeiculo: '',
                              tag: '',
                              agendamentoId: '',
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Começar Agora'),
                    ),
                  ),
                ],
              ),
            ),

            /// Área para fechar ao tocar fora
            Expanded(
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(color: Colors.transparent),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ============================================================
/// 🔹 ITEM MOBILE COM ANIMAÇÃO
/// ============================================================

class _MobileMenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final int index;

  const _MobileMenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title,
          style: Theme.of(context).textTheme.titleMedium!.copyWith(
                color: Colors.grey[700],
              )),
      onTap: onTap,
    ).animate().fadeIn(delay: (200 * index).ms).slideX(begin: 0.3);
  }
}
