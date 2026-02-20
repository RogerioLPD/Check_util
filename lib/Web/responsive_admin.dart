import 'package:checkutil/Mobile/User_Adm/home_adm_mob.dart';
import 'package:checkutil/Web/home_empresa.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

class ResponsiveHomeAdmin extends StatelessWidget {
  const ResponsiveHomeAdmin({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isSmallScreen = constraints.maxWidth < 600;

        if (kIsWeb && !isSmallScreen) {
          return const HomeEmpresaPage(
            key: ValueKey('home_empresa'),
          );
        } else {
          return const HomeAdmMob(
            key: ValueKey('home_mobile'),
          );
        }
      },
    );
  }
}
