import 'package:checkutil/Componentes/theme.dart';
import 'package:flutter/material.dart';

class FilterChipButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const FilterChipButton({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [
                    isDark ? DarkModeColors.darkPrimary : LightModeColors.lightPrimary,
                    isDark ? DarkModeColors.darkSecondary : LightModeColors.lightSecondary,
                  ],
                )
              : null,
          color: isSelected ? null : (isDark ? DarkModeColors.darkCard : LightModeColors.lightCard),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : (isDark ? DarkModeColors.darkBorder : LightModeColors.lightBorder),
            width: 1,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: (isDark ? DarkModeColors.darkPrimary : LightModeColors.lightPrimary)
                        .withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: isSelected
                    ? Colors.white
                    : (isDark ? DarkModeColors.darkOnSurface : LightModeColors.lightOnSurface),
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
        ),
      ),
    );
  }
}
