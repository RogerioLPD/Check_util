import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/New/models/checklist_item_model.dart';
import 'package:checkutil/New/widgets/status_button.dart';
import 'package:flutter/material.dart';

class ChecklistCard extends StatelessWidget {
  final ChecklistItemModel item;
  final Function(ChecklistStatus) onStatusChanged;

  const ChecklistCard({
    super.key,
    required this.item,
    required this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? DarkModeColors.darkCard : LightModeColors.lightCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? DarkModeColors.darkBorder : LightModeColors.lightBorder,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// Cabeçalho
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        isDark ? DarkModeColors.darkPrimary : LightModeColors.lightPrimary,
                        isDark ? DarkModeColors.darkSecondary : LightModeColors.lightSecondary,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      '${item.number}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    item.title,
                    style: Theme.of(context).textTheme.titleLarge,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            /// Descrição
            Text(
              item.description,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: (isDark ? DarkModeColors.darkOnSurface : LightModeColors.lightOnSurface)
                        .withValues(alpha: 0.7),
                  ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: 16),

            /// Miniatura da imagem (somente se "Não Conforme")
            if (item.status == ChecklistStatus.naoConforme &&
                item.photoPath != null &&
                item.photoPath!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 220,
                  width: 220,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: isDark ? DarkModeColors.darkBorder : LightModeColors.lightBorder,
                    ),
                  ),
                  child: Image.network(
                    item.photoPath!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: Colors.grey.withOpacity(0.2),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.broken_image,
                        size: 40,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 20),

            /// Botões de status
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch, // opcional: ocupa a largura
              children: [
                StatusButton(
                  currentStatus: item.status,
                  buttonStatus: ChecklistStatus.conforme,
                  label: ' Conforme',
                  onTap: () => onStatusChanged(ChecklistStatus.conforme),
                ),
                const SizedBox(height: 8),
                StatusButton(
                  currentStatus: item.status,
                  buttonStatus: ChecklistStatus.naoConforme,
                  label: ' Não Conforme',
                  onTap: () => onStatusChanged(ChecklistStatus.naoConforme),
                ),
                const SizedBox(height: 8),
                StatusButton(
                  currentStatus: item.status,
                  buttonStatus: ChecklistStatus.inexistente,
                  label: ' Inexistente',
                  onTap: () => onStatusChanged(ChecklistStatus.inexistente),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
