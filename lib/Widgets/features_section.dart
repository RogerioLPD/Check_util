import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class FeaturesSection extends StatelessWidget {
  const FeaturesSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recursos Principais',
            style: Theme.of(context).textTheme.displaySmall!.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
          ).animate().slideY(begin: -1, duration: 800.ms).fadeIn(),
          const SizedBox(height: 16),
          Text(
            'Tudo que você precisa para uma gestão eficiente',
            style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                  color: Colors.grey[600],
                ),
          ).animate().slideY(begin: -1, duration: 800.ms, delay: 200.ms).fadeIn(),
          const SizedBox(height: 60),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth > 1000) {
                return Row(
                  children: [
                    Expanded(child: _buildFeatureCard(context, 0)),
                    const SizedBox(width: 20),
                    Expanded(child: _buildFeatureCard(context, 1)),
                    const SizedBox(width: 20),
                    Expanded(child: _buildFeatureCard(context, 2)),
                  ],
                );
              } else if (constraints.maxWidth > 600) {
                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: _buildFeatureCard(context, 0)),
                        const SizedBox(width: 20),
                        Expanded(child: _buildFeatureCard(context, 1)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _buildFeatureCard(context, 2),
                  ],
                );
              } else {
                return Column(
                  children: [
                    _buildFeatureCard(context, 0),
                    const SizedBox(height: 20),
                    _buildFeatureCard(context, 1),
                    const SizedBox(height: 20),
                    _buildFeatureCard(context, 2),
                  ],
                );
              }
            },
          ),
          const SizedBox(height: 40),
          Wrap(
            spacing: 20,
            runSpacing: 20,
            children: List.generate(3, (i) {
              final index = i + 3;
              return ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: _buildFeatureCard(context, index),
              );
            }),
          ).animate().slideY(begin: 1, duration: 800.ms, delay: 800.ms).fadeIn(),
        ],
      ),
    );
  }

  Widget _buildFeatureCard(BuildContext context, int index) {
    final features = [
      {
        'icon': Icons.qr_code_scanner,
        'title': 'QR Code Scanner',
        'description': 'Escaneie QR codes para acessar informações instantaneamente',
        'image': 'https://img.odcdn.com.br/wp-content/uploads/2023/12/Destaque-Golpes-QR-codes.jpg',
      },
      {
        'icon': Icons.build,
        'title': 'Gestão de Equipamentos',
        'description': 'Controle total sobre seus equipamentos e manutenções',
        'image':
            'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcSZF9_RkAwTSjpjRnUVSY_lLQ98ffmb2p3xVw&s',
      },
      {
        'icon': Icons.directions_car,
        'title': 'Controle de Veículos',
        'description': 'Gerencie sua frota com inspeções e controle de uso',
        'image':
            'https://frotacontrol.com.br/wp-content/uploads/2024/09/analise-de-desempenho-de-frotas.jpg',
      },
      {
        'icon': Icons.people,
        'title': 'Gestão de Equipes',
        'description': 'Organize e monitore suas equipes de trabalho',
        'image': 'https://blog.1doc.com.br/wp-content/uploads/2024/08/gestao-de-equipes.jpg',
      },
      {
        'icon': Icons.location_on,
        'title': 'Controle de Locais',
        'description': 'Monitore e gerencie todos os seus locais',
        'image':
            'https://alignops.com/hs-fs/hubfs/2024-Align-EHS-Inspections-collage.webp?width=1500&height=765&name=2024-Align-EHS-Inspections-collage.webp',
      },
      {
        'icon': Icons.checklist,
        'title': 'Checklists e Auditorias',
        'description': 'Crie e execute checklists personalizados',
        'image':
            'https://i0.wp.com/cdn-pt.checklistfacil.com/checklistfacil-checklist-para-auditoria.jpg?ssl=1',
      },
    ];

    final feature = features[index];
    final delay = (index * 200).ms;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: Image.network(
                feature['image'] as String,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                    child: Icon(
                      feature['icon'] as IconData,
                      size: 60,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  feature['title'] as String,
                  style: Theme.of(context).textTheme.titleMedium!.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                ),
                const SizedBox(height: 8),
                Flexible(
                  fit: FlexFit.loose,
                  child: Text(
                    feature['description'] as String,
                    style: Theme.of(context).textTheme.bodySmall!.copyWith(
                          color: Colors.grey[600],
                        ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().slideY(begin: 1, duration: 800.ms, delay: delay).fadeIn();
  }
}
