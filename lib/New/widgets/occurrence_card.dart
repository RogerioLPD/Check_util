import 'dart:convert';
import 'dart:typed_data';

import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/New/models/occurrence_model.dart';
import 'package:flutter/material.dart';

class OccurrenceCard extends StatelessWidget {
  final OccurrenceModel occurrence;
  final Function(OccurrenceStatus) onStatusChanged;

  const OccurrenceCard({
    super.key,
    required this.occurrence,
    required this.onStatusChanged,
  });

  Color _getStatusColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (occurrence.status) {
      case OccurrenceStatus.pendente:
        return isDark ? DarkModeColors.darkError : LightModeColors.lightError;
      case OccurrenceStatus.analisada:
        return isDark ? DarkModeColors.darkWarning : LightModeColors.lightWarning;
      case OccurrenceStatus.realizada:
        return isDark ? DarkModeColors.darkSuccess : LightModeColors.lightSuccess;
    }
  }

  String _getStatusLabel() {
    switch (occurrence.status) {
      case OccurrenceStatus.pendente:
        return 'Pendente';
      case OccurrenceStatus.analisada:
        return 'Analisada';
      case OccurrenceStatus.realizada:
        return 'Realizada';
    }
  }

  IconData _getStatusIcon() {
    switch (occurrence.status) {
      case OccurrenceStatus.pendente:
        return Icons.error_outline;
      case OccurrenceStatus.analisada:
        return Icons.visibility;
      case OccurrenceStatus.realizada:
        return Icons.check_circle_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusColor = _getStatusColor(context);

    return GestureDetector(
      onTap: () => _showStatusChangeDialog(context),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: isDark ? DarkModeColors.darkCard : LightModeColors.lightCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: statusColor,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: statusColor.withValues(alpha: 0.2),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min, // previne overflow vertical
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // STATUS BADGE
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Icon(_getStatusIcon(), size: 16, color: Colors.white),
                        const SizedBox(width: 6),
                        Text(
                          _getStatusLabel(),
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // ITEM / NÚMERO DA OCORRÊNCIA (se existir)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: (isDark ? DarkModeColors.darkPrimary : LightModeColors.lightPrimary)
                          .withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Item ${occurrence.vendaNumero ?? ""}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color:
                                isDark ? DarkModeColors.darkPrimary : LightModeColors.lightPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // TÍTULO
              Text(
                occurrence.ocorrencia,
                style: Theme.of(context).textTheme.titleLarge,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              const SizedBox(height: 8),

              // DESCRIÇÃO
              Text(
                occurrence.observacoes,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color:
                          (isDark ? DarkModeColors.darkOnSurface : LightModeColors.lightOnSurface)
                              .withValues(alpha: 0.7),
                    ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              const SizedBox(height: 8), // espaço final
            ],
          ),
        ),
      ),
    );
  }

  void _showStatusChangeDialog(BuildContext context, [Uint8List? signatureBytes]) {
    // se assinatura estiver como base64 no model, decodifica aqui (apenas se assinatura não foi passada)
    Uint8List? assinaturaBytes = signatureBytes;
    if (assinaturaBytes == null &&
        occurrence.assinatura != null &&
        occurrence.assinatura!.isNotEmpty) {
      try {
        assinaturaBytes = base64Decode(occurrence.assinatura!);
      } catch (_) {
        assinaturaBytes = null;
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? DarkModeColors.darkCard
              : LightModeColors.lightCard,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? DarkModeColors.darkBorder
                        : LightModeColors.lightBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Título
              Text(
                "Detalhes da Ocorrência",
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),

              // Detalhes (usando somente campos do model)
              Text("Unidade: ${occurrence.unidade}"),
              Text("Nº da Ocorrência: ${occurrence.vendaNumero ?? '-'}"),
              Text(
                  "Problema: ${occurrence.ocorrencia.isEmpty ? 'Nenhuma' : occurrence.ocorrencia}"),
              // nomeLocal não existe no model - mostramos '-' (se precisar, adicione ao model)
              Text("Local: -"),
              Text("Status: ${_getStatusLabel()}"),
              Text("Status Equipamento: ${occurrence.statusEquipamento ?? '-'}"),
              Text("Data Início: ${occurrence.dataInicio}"),
              Text("Hora Início: ${occurrence.horaInicio}"),
              Text("Data Término: ${occurrence.dataTermino}"),
              Text("Hora Término: ${occurrence.horaTermino}"),
              Text(
                  "Observações: ${occurrence.observacoes.isEmpty ? 'Nenhuma' : occurrence.observacoes}"),
              const SizedBox(height: 12),

              // Imagem + assinatura (se houver)
              if (occurrence.imageUrl.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      flex: 2,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          occurrence.imageUrl,
                          height: 200,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (assinaturaBytes != null)
                      Flexible(
                        flex: 1,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Nome: ${occurrence.nomeUsuario}"),
                            const SizedBox(height: 6),
                            const Text("Assinatura:",
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            Container(
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey),
                              ),
                              child: Image.memory(
                                assinaturaBytes,
                                height: 100,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],

              const SizedBox(height: 24),

              // Alterar status
              Text(
                "Alterar Status",
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),

              _StatusOption(
                label: 'Pendente',
                icon: Icons.error_outline,
                color: Theme.of(context).brightness == Brightness.dark
                    ? DarkModeColors.darkError
                    : LightModeColors.lightError,
                isSelected: occurrence.status == OccurrenceStatus.pendente,
                onTap: () {
                  Navigator.pop(context);
                  onStatusChanged(OccurrenceStatus.pendente);
                },
              ),
              const SizedBox(height: 12),

              _StatusOption(
                label: 'Analisada',
                icon: Icons.visibility,
                color: Theme.of(context).brightness == Brightness.dark
                    ? DarkModeColors.darkWarning
                    : LightModeColors.lightWarning,
                isSelected: occurrence.status == OccurrenceStatus.analisada,
                onTap: () {
                  Navigator.pop(context);
                  onStatusChanged(OccurrenceStatus.analisada);
                },
              ),
              const SizedBox(height: 12),

              _StatusOption(
                label: 'Realizada',
                icon: Icons.check_circle_outline,
                color: Theme.of(context).brightness == Brightness.dark
                    ? DarkModeColors.darkSuccess
                    : LightModeColors.lightSuccess,
                isSelected: occurrence.status == OccurrenceStatus.realizada,
                onTap: () {
                  Navigator.pop(context);
                  onStatusChanged(OccurrenceStatus.realizada);
                },
              ),

              const SizedBox(height: 20),

              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Fechar"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _StatusOption({
    required this.label,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.1)
              : (isDark ? DarkModeColors.darkSurface : LightModeColors.lightSurface),
          border: Border.all(
            color: isSelected
                ? color
                : (isDark ? DarkModeColors.darkBorder : LightModeColors.lightBorder),
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
              ),
            ),
            if (isSelected) Icon(Icons.check, color: color),
          ],
        ),
      ),
    );
  }
}
