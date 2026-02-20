import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/New/models/checklist_item_model.dart';
import 'package:flutter/material.dart';

class StatusButton extends StatelessWidget {
  final ChecklistStatus currentStatus;
  final ChecklistStatus buttonStatus;
  final String label;
  final VoidCallback onTap;

  const StatusButton({
    super.key,
    required this.currentStatus,
    required this.buttonStatus,
    required this.label,
    required this.onTap,
  });

  Color _getColor(bool isDark) {
    if (currentStatus != buttonStatus) {
      return isDark ? DarkModeColors.darkBorder : LightModeColors.lightBorder;
    }

    switch (buttonStatus) {
      case ChecklistStatus.conforme:
        return isDark ? DarkModeColors.darkSuccess : LightModeColors.lightSuccess;
      case ChecklistStatus.naoConforme:
        return LightModeColors.lightError;
      case ChecklistStatus.inexistente:
        return isDark ? DarkModeColors.darkNeutral : LightModeColors.lightNeutral;
      default:
        return isDark ? DarkModeColors.darkBorder : LightModeColors.lightBorder;
    }
  }

  Color _getTextColor(bool isDark) {
    if (currentStatus != buttonStatus) {
      return isDark ? DarkModeColors.darkOnSurface : LightModeColors.lightOnSurface;
    }
    return Colors.white;
  }

  String _getEmoji() {
    switch (buttonStatus) {
      case ChecklistStatus.conforme:
        return '🙂';
      case ChecklistStatus.naoConforme:
        return '☹️';
      case ChecklistStatus.inexistente:
        return '😶';
      default:
        return '⭕';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSelected = currentStatus == buttonStatus;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        width: double.infinity, // ocupa largura sem Expanded
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? _getColor(isDark) : (isDark ? DarkModeColors.darkCard : Colors.white),
          border: Border.all(
            color: _getColor(isDark),
            width: 2,
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: _getColor(isDark).withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            Text(
              _getEmoji(),
              style: TextStyle(
                color: _getTextColor(isDark),
                fontSize: 25,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: _getTextColor(isDark),
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    fontSize: 18,
                  ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
