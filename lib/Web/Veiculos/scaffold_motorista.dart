import 'dart:ui';
import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/Ocorrencias/Novaocorrencia/nova_ocorrencia.dart';
import 'package:checkutil/Test/screens/journey_page.dart';
import 'package:checkutil/Test/screens/occurrence_page.dart';
import 'package:checkutil/Test/screens/qr_scanner_page.dart';
import 'package:checkutil/Web/Veiculos/checklist_veiculos.dart';
import 'package:checkutil/Web/Veiculos/drawer_motorista.dart';
import 'package:checkutil/Web/Veiculos/user_motorista.dart';
import 'package:flutter/material.dart';

enum TabMotorista { home, inspection, occurrence, journey }

class ScaffoldMotorista extends StatelessWidget {
  final Widget body;
  final TabMotorista currentTab;
  final String? appBarTitle;
  final bool showAppBar;
  final Widget? appBarBackground;
  final String placa;
  final String unidade;
  final String tipoVeiculo;

  const ScaffoldMotorista({
    super.key,
    required this.body,
    required this.currentTab,
    this.appBarTitle,
    this.showAppBar = false,
    this.appBarBackground,
    required this.placa,
    required this.unidade,
    required this.tipoVeiculo,
  });

  void _navigateTo(BuildContext context, TabMotorista tab) {
    if (tab == currentTab) return;

    Widget page;
    switch (tab) {
      case TabMotorista.home:
        page = const UserMotorista(
          placa: '',
          unidade: '',
          tipoVeiculo: '',
        );
        break;
      case TabMotorista.inspection:
        page = ChecklistPlacaScreen(
          placa: placa,
          tipoVeiculo: tipoVeiculo,
          unidade: unidade,
        );
        break;
      case TabMotorista.occurrence:
        page = const CadastrarOcorrenciaScreen(
          placa: '',
          unidade: '',
          tipoVeiculo: '',
          tag: '',
        );
        break;
      case TabMotorista.journey:
        page = const JourneyPage(
          placa: '',
          unidade: '',
          tipoVeiculo: '',
        );
        break;
    }

    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => page,
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutQuart,
            ),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 260),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgGradient = isDark
        ? const LinearGradient(
            //begin: Alignment.topLeft,
            //end: Alignment.bottomRight,
            colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF8FAFC), Color(0xFFFFFFFF)],
          );

    return Stack(
      children: [
        /// 🔹 FUNDO COM GRADIENTE

        Positioned.fill(
          child: RepaintBoundary(
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: bgGradient),
            ),
          ),
        ),

        /// ---------- CONTEÚDO + APPBAR + DRAWER ----------
        Scaffold(
          extendBody: true, // ESSENCIAL para permitir blur real
          backgroundColor: Colors.transparent,
          drawer: DrawerMotorista(
            placa: placa,
            unidade: unidade,
            tipoVeiculo: tipoVeiculo,
          ),

          appBar: showAppBar
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(kToolbarHeight),
                  child: Stack(
                    children: [
                      if (appBarBackground != null) SizedBox.expand(child: appBarBackground!),
                      AppBar(
                        title: Text(
                          appBarTitle ?? '',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                        backgroundColor: Colors.transparent,
                        elevation: 0,
                        iconTheme: const IconThemeData(color: LightModeColors.lightPrimary),
                      ),
                    ],
                  ),
                )
              : null,

          body: body,

          // ❌ Remover floatingActionButton e location daqui
        ),

        // Glass Bottom Bar — FULL WIDTH, COLADO NO FUNDO
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _GlassBottomBar(
            current: currentTab,
            onSelect: (t) => _navigateTo(context, t),
          ),
        ),

        // ⭐ Agora o FAB fica por cima do Glass Bar
        /*Positioned(
          left: 0,
          right: 0,
          bottom: 60, // ajuste fino para encaixar perfeitamente
          child: const _CenterFab(),
        ),*/
      ],
    );
  }
}

// ======================================================================
//   FAB (Scanner QR com animação pulsante)
// ======================================================================

class _CenterFab extends StatefulWidget {
  const _CenterFab();

  @override
  State<_CenterFab> createState() => _CenterFabState();
}

class _CenterFabState extends State<_CenterFab> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  late final Animation<double> _pulse = Tween(begin: 0.0, end: 6.0).animate(
    CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const QrScannerPage()),
      ),
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (_, __) {
          return Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [LightModeColors.lightPrimary, LightModeColors.lightTertiary],
              ),
              boxShadow: [
                BoxShadow(
                  color: LightModeColors.lightPrimary.withValues(alpha: 0.35),
                  blurRadius: 18 + _pulse.value,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Center(
              child: Icon(Icons.qr_code_scanner, color: Colors.white, size: 28),
            ),
          );
        },
      ),
    );
  }
}

// ======================================================================
//   GLASS BOTTOM BAR — BLUR REAL + FLUTUANTE
// ======================================================================

class _GlassBottomBar extends StatelessWidget {
  final TabMotorista current;
  final ValueChanged<TabMotorista> onSelect;

  const _GlassBottomBar({
    required this.current,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final tabs = const [
      {
        'tab': TabMotorista.home,
        'icon': Icons.home_outlined,
        'selectedIcon': Icons.home,
        'label': 'Início',
      },
      {
        'tab': TabMotorista.inspection,
        'icon': Icons.assignment_outlined,
        'selectedIcon': Icons.assignment,
        'label': 'Inspeção',
      },
      {
        'tab': TabMotorista.occurrence,
        'icon': Icons.report_problem_outlined,
        'selectedIcon': Icons.report_problem,
        'label': 'Ocorrência',
      },
      {
        'tab': TabMotorista.journey,
        'icon': Icons.route_outlined,
        'selectedIcon': Icons.route,
        'label': 'Jornada',
      },
    ];

    return RepaintBoundary(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.xs),
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF0F172A).withValues(alpha: 0.94)
              : Colors.white.withValues(alpha: 0.96),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.08),
              blurRadius: 24,
              offset: const Offset(0, -8),
            ),
          ],
        ),
        child: Row(
          children: List.generate(tabs.length, (index) {
            final tab = tabs[index];
            final isSelected = current == tab['tab'];

            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(tab['tab'] as TabMotorista),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? LinearGradient(
                            colors: [
                              Theme.of(context).colorScheme.primary,
                              Theme.of(context).colorScheme.secondary,
                            ],
                          )
                        : null,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isSelected ? tab['selectedIcon'] as IconData : tab['icon'] as IconData,
                        color: isSelected
                            ? Colors.white
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                        size: 24,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        tab['label'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textStyles.labelSmall?.withColor(
                          isSelected
                              ? Colors.white
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _CenterGlassButton extends StatelessWidget {
  final VoidCallback onTap;
  final bool selected;

  const _CenterGlassButton({
    required this.onTap,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: 70,
        height: 70,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          shape: BoxShape.circle,

          // 👉 Fundo só aparece quando selecionado
          color: selected ? Colors.white.withOpacity(0.18) : Colors.transparent,

          // 👉 Borda também só aparece quando selecionado
          border: Border.all(
            color: selected ? Colors.white.withOpacity(0.32) : Colors.transparent,
            width: 2,
          ),

          // Sombra suave quando selecionado (efeito premium)
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.white.withOpacity(0.18),
                    blurRadius: 12,
                    spreadRadius: 1,
                  ),
                ]
              : [],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: selected ? 20 : 0,
              sigmaY: selected ? 20 : 0,
            ),
            child: Center(
              child: Icon(
                Icons.qr_code_scanner,
                size: 32,
                color: selected ? Colors.white : Colors.white.withOpacity(0.55),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ======================================================================
// BOTTOM BAR ITEM COMPONENTS
// ======================================================================

class _BarItem {
  final TabMotorista tab;
  final IconData icon;
  final String label;
  const _BarItem({
    required this.tab,
    required this.icon,
    required this.label,
  });
}

class _AnimatedItem extends StatelessWidget {
  final _BarItem item;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  const _AnimatedItem({
    required this.item,
    required this.selected,
    required this.onTap,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = Colors.grey.shade300;
    final selectedColor = LightModeColors.lightPrimary;
    final effectiveColor = selected ? selectedColor : baseColor;

    return Material(
      // 👈 ADICIONADO - resolve o erro!
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: LightModeColors.lightPrimary.withOpacity(0.12),
        highlightColor: Colors.white.withOpacity(0.05),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 6 : 12,
            vertical: compact ? 6 : 10,
          ),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  item.icon,
                  color: effectiveColor,
                  size: compact ? 22 : 24,
                ),
                if (!compact)
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: selected
                        ? Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Text(
                              item.label,
                              key: ValueKey(item.label),
                              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: selectedColor,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.2,
                                  ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
