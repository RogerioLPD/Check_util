import 'dart:ui';
import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/Mobile/User%20Driver/drawer_driver.dart';
import 'package:checkutil/Test/screens/journey_page.dart';
import 'package:checkutil/Test/screens/occurrence_page.dart';
import 'package:checkutil/Test/screens/qr_scanner_page.dart';
import 'package:checkutil/Web/Veiculos/checklist_veiculos.dart';
import 'package:checkutil/Web/Veiculos/user_motorista.dart';
import 'package:flutter/material.dart';

enum TabDriver { home, inspection, occurrence, journey }

class ScaffoldDriver extends StatelessWidget {
  final Widget body;
  final TabDriver currentTab;
  final String? appBarTitle;
  final bool showAppBar;
  final Widget? appBarBackground;
  final String placa;
  final String unidade;
  final String tipoVeiculo;

  const ScaffoldDriver({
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

  void _navigateTo(BuildContext context, TabDriver tab) {
    if (tab == currentTab) return;
    Widget page;

    switch (tab) {
      case TabDriver.home:
        page = const UserMotorista(
          placa: '',
          unidade: '',
          tipoVeiculo: '',
        );
        break;

      case TabDriver.inspection:
        page = ChecklistPlacaScreen(
          placa: placa,
          tipoVeiculo: tipoVeiculo,
          unidade: unidade,
        );
        break;

      case TabDriver.occurrence:
        page = const OccurrencePage();
        break;

      case TabDriver.journey:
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
          drawer: DrawerDriver(
            placa: '',
            unidade: '',
            tipoVeiculo: '',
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
