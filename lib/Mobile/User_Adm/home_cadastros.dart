import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/Web/Cadastros/add_empresaprincipal.dart';
import 'package:checkutil/Web/Cadastros/add_equipamento.dart';
import 'package:checkutil/Web/Cadastros/add_local.dart';
import 'package:checkutil/Web/Cadastros/add_unidades.dart';
import 'package:checkutil/Web/Veiculos/add_veiculos.dart';
import 'package:flutter/material.dart';

class HomeCadastrosMobile extends StatelessWidget {
  const HomeCadastrosMobile({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: Stack(
        children: [
          /// 🔹 Fundo com gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                //begin: Alignment.topLeft,
                //end: Alignment.bottomRight,
                colors: isDark
                    ? [const Color(0xFF0F172A), const Color(0xFF1E293B)]
                    : [const Color(0xFFF8FAFC), const Color(0xFFFFFFFF)],
              ),
            ),
          ),

          /// 🔹 Conteúdo
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// 🔸 Cabeçalho
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Cadastros',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              color: LightModeColors.lightPrimary,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Selecione uma opção',
                        style: Theme.of(context)
                            .textTheme
                            .bodyLarge
                            ?.copyWith(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),

                /// 🔹 Grid de ações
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
                          icon: Icons.precision_manufacturing_outlined,
                          title: 'Cadastrar\nEquipamentos',
                          gradient: const LinearGradient(
                            colors: [Color(0xFF6C63FF), Color(0xFF5F27CD)],
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const CadastrarEquipamentoScreen()),
                          ),
                        ),
                        _ActionCard(
                          icon: Icons.business_outlined,
                          title: 'Cadastrar\nEmpresa',
                          gradient: const LinearGradient(
                            colors: [Color(0xFF10AC84), Color(0xFF00D9C0)],
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const EmpresaPrincipalScreen()),
                          ),
                        ),
                        _ActionCard(
                          icon: Icons.place_outlined,
                          title: 'Cadastrar\nLocal',
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFF9F43), Color(0xFFF368E0)],
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const CadastrarLocalScreen()),
                          ),
                        ),
                        _ActionCard(
                          icon: Icons.apartment_outlined,
                          title: 'Cadastrar\nUnidade',
                          gradient: const LinearGradient(
                            colors: [Color(0xFF54A0FF), Color(0xFF2E86DE)],
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const CadastrarUnidadeScreen()),
                          ),
                        ),
                        _ActionCard(
                          icon: Icons.directions_car_outlined,
                          title: 'Cadastrar\nVeículo',
                          gradient: const LinearGradient(
                            colors: [Color(0xFFEE5253), Color(0xFFFF6B6B)],
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const CadastrarVeiculoScreen()),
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
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        height: 1.2,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
