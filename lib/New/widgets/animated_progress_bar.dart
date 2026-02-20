import 'package:checkutil/Componentes/theme.dart';
import 'package:flutter/material.dart';

class AnimatedProgressBar extends StatelessWidget {
  final double progress;

  const AnimatedProgressBar({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final percentage = (progress * 100).toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Progresso do Checklist',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              '$percentage%',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: isDark ? DarkModeColors.darkPrimary : LightModeColors.lightPrimary,
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          height: 12,
          decoration: BoxDecoration(
            color: isDark ? DarkModeColors.darkCard : LightModeColors.lightBorder,
            borderRadius: BorderRadius.circular(20),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeInOut,
              width: MediaQuery.of(context).size.width * progress,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    isDark ? DarkModeColors.darkPrimary : LightModeColors.lightPrimary,
                    isDark ? DarkModeColors.darkSecondary : LightModeColors.lightSecondary,
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
