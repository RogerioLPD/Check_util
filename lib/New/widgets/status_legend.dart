import 'package:checkutil/Componentes/theme.dart';
import 'package:flutter/material.dart';

class StatusLegend extends StatelessWidget {
  const StatusLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? DarkModeColors.darkCard : LightModeColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? DarkModeColors.darkBorder : LightModeColors.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Legenda de Status',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _LegendItem(
                  color: isDark ? DarkModeColors.darkError : LightModeColors.lightError,
                  label: 'Pendente',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _LegendItem(
                  color: isDark ? DarkModeColors.darkWarning : LightModeColors.lightWarning,
                  label: 'Analisada',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _LegendItem(
                  color: isDark ? DarkModeColors.darkSuccess : LightModeColors.lightSuccess,
                  label: 'Realizada',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
