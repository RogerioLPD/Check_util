import 'dart:ui';
import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/Mobile/User%20Inspect/checklist_equipamento.dart';
import 'package:checkutil/Mobile/User%20Inspect/drawer_inspect.dart';
import 'package:checkutil/Mobile/User/homeuser_mobile.dart';
import 'package:checkutil/Test/screens/occurrence_page.dart';
import 'package:flutter/material.dart';

enum TabInspect { home, inspection, occurrence }

class ScaffoldInspect extends StatelessWidget {
  final Widget body;
  final TabInspect currentTab;
  final String? appBarTitle;
  final bool showAppBar;
  final Widget? appBarBackground;
  final String tag;
  final String unidade;
  final String agendamentoId;

  const ScaffoldInspect({
    super.key,
    required this.body,
    required this.currentTab,
    this.appBarTitle,
    this.showAppBar = false,
    this.appBarBackground,
    required this.tag,
    required this.unidade,
    required this.agendamentoId,
  });

  void _navigateTo(BuildContext context, TabInspect tab) {
    if (tab == currentTab) return;
    Widget page;

    switch (tab) {
      case TabInspect.home:
        page = const HomeUserMobile(
          tag: '',
          unidade: '',
          nomeLocal: '',
        );
        break;

      case TabInspect.inspection:
        page = ChecklistEquipamentoScreen(
          tag: tag,
          unidade: unidade,
          agendamentoId: '',
        );
        break;

      case TabInspect.occurrence:
        page = const OccurrencePage();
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgGradient = isDark
        ? const LinearGradient(
            // begin: Alignment.topLeft,
            //end: Alignment.bottomRight,
            colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          )
        : const LinearGradient(
            //begin: Alignment.topLeft,
            // end: Alignment.bottomRight,
            colors: [Color(0xFFF8FAFC), Color(0xFFFFFFFF)],
          );
    return Stack(
      children: [
        /// 🔹 FUNDO COM GRADIENTE
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(gradient: bgGradient),
          ),
        ),

        /// ---------- CONTEÚDO + APPBAR + DRAWER ----------
        Scaffold(
          extendBody: true,
          extendBodyBehindAppBar: true,
          backgroundColor: Colors.transparent,
          drawer: DrawerInspect(
            tag: tag,
            unidade: unidade,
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
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(color: Theme.of(context).colorScheme.primary),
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

          // ❌ Removido: floatingActionButton
          // ❌ Removido: floatingActionButtonLocation
          // ❌ Removido: bottomNavigationBar
        ),
      ],
    );
  }
}
