import 'dart:ui';
import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/Test/screens/home_user.dart';
import 'package:checkutil/Test/screens/inspection_page.dart';
import 'package:checkutil/Test/screens/journey_page.dart';
import 'package:checkutil/Test/screens/occurrence_page.dart';
import 'package:checkutil/Test/screens/qr_scanner_page.dart';
import 'package:checkutil/Test/widgets/app_drawer.dart';
import 'package:flutter/material.dart';

enum AppTab { home, inspection, occurrence, journey }

class AppScaffold extends StatelessWidget {
  final Widget body;
  final AppTab currentTab;
  final String? appBarTitle;
  final bool showAppBar;
  final Widget? appBarBackground;

  const AppScaffold({
    super.key,
    required this.body,
    required this.currentTab,
    this.appBarTitle,
    this.showAppBar = false,
    this.appBarBackground,
  });

  void _navigateTo(BuildContext context, AppTab tab) {
    if (tab == currentTab) return;
    Widget page;
    switch (tab) {
      case AppTab.home:
        page = const HomePageUser();
        break;
      case AppTab.inspection:
        page = const InspectionPage();
        break;
      case AppTab.occurrence:
        page = const OccurrencePage();
        break;
      case AppTab.journey:
        page = const JourneyPage(
          placa: '',
          unidade: '',
          tipoVeiculo: '',
        );
        break;
    }
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => page,
        transitionsBuilder: (_, animation, __, child) {
          final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutQuart);
          return FadeTransition(opacity: curved, child: child);
        },
        transitionDuration: const Duration(milliseconds: 260),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 🔹 Fundo com gradiente que cobre TODA a tela, inclusive por trás do FAB e BottomBar
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          bottom: -50, // força o gradiente a cobrir a área do BottomBar
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                  Theme.of(context).colorScheme.surface,
                ],
              ),
            ),
          ),
        ),

        // 🔹 Scaffold transparente sobre o fundo
        Scaffold(
          extendBody: true, // essencial!
          backgroundColor: Colors.transparent,
          drawer: AppDrawer(),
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
          body: SafeArea(
            child: Container(
              color: Colors.transparent,
              child: body,
            ),
          ),
          floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
          floatingActionButton: const _CenterFab(),
          bottomNavigationBar: _GlassBottomBar(
            current: currentTab,
            onSelect: (t) => _navigateTo(context, t),
          ),
        ),
      ],
    );
  }
}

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

  late final Animation<double> _pulse = Tween(
    begin: 0.0,
    end: 6.0,
  ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () =>
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const QrScannerPage())),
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
            child: const Center(child: Icon(Icons.qr_code_scanner, color: Colors.white, size: 28)),
          );
        },
      ),
    );
  }
}

// BOTTOM APP BAR com glassmorphism
class _GlassBottomBar extends StatelessWidget {
  final AppTab current;
  final ValueChanged<AppTab> onSelect;

  const _GlassBottomBar({required this.current, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final items = [
      _BarItem(tab: AppTab.home, icon: Icons.home_outlined, label: 'Início'),
      _BarItem(tab: AppTab.inspection, icon: Icons.assignment_outlined, label: 'Inspeção'),
      _BarItem(tab: AppTab.occurrence, icon: Icons.report_problem_outlined, label: 'Ocorrência'),
      _BarItem(tab: AppTab.journey, icon: Icons.route_outlined, label: 'Jornada'),
    ];

    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    return ClipRRect(
      borderRadius: BorderRadius.circular(0),
      child: ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
          child: Padding(
            padding: const EdgeInsets.only(left: 10, right: 10, bottom: 10),
            child: Container(
              height: 72,
              decoration: BoxDecoration(
                // 🔹 Fundo translúcido estável (sem gradiente animado)
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                  width: 1,
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // 🔹 Overlay suave simulando reflexo de vidro (sem causar flicker)
                  Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      height: 72,
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(24),
                          topRight: Radius.circular(24),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.25),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  BottomAppBar(
                    height: 72,
                    color: Colors.transparent,
                    elevation: 4,
                    shape: const CircularNotchedRectangle(),
                    clipBehavior: Clip.antiAlias,
                    notchMargin: 8.0,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final availableWidth = constraints.maxWidth;
                        final spacing = availableWidth * 0.1;

                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            Flexible(
                              flex: 1,
                              child: _AnimatedItem(
                                item: items[0],
                                selected: current == AppTab.home,
                                onTap: () => onSelect(AppTab.home),
                                compact: isSmallScreen,
                              ),
                            ),
                            Flexible(
                              flex: 1,
                              child: _AnimatedItem(
                                item: items[1],
                                selected: current == AppTab.inspection,
                                onTap: () => onSelect(AppTab.inspection),
                                compact: isSmallScreen,
                              ),
                            ),
                            SizedBox(width: spacing),
                            Flexible(
                              flex: 1,
                              child: _AnimatedItem(
                                item: items[2],
                                selected: current == AppTab.occurrence,
                                onTap: () => onSelect(AppTab.occurrence),
                                compact: isSmallScreen,
                              ),
                            ),
                            Flexible(
                              flex: 1,
                              child: _AnimatedItem(
                                item: items[3],
                                selected: current == AppTab.journey,
                                onTap: () => onSelect(AppTab.journey),
                                compact: isSmallScreen,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BarItem {
  final AppTab tab;
  final IconData icon;
  final String label;
  const _BarItem({required this.tab, required this.icon, required this.label});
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
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? LightModeColors.lightPrimary : Colors.grey[600]!;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: compact ? 6 : 10),
        decoration: BoxDecoration(
          color:
              selected ? LightModeColors.lightPrimary.withValues(alpha: 0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(item.icon, color: color, size: compact ? 22 : 24),
              if (!compact)
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: selected
                      ? Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Text(
                            item.label,
                            key: ValueKey(item.label),
                            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: color,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
