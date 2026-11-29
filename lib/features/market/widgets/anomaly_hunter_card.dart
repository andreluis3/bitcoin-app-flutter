import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../anomaly/anomaly_hunter_controller.dart';

/// Interruptor do Modo Caçador de Anomalias (tela Mercado).
class AnomalyHunterCard extends ConsumerWidget {
  const AnomalyHunterCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(anomalyHunterControllerProvider);
    final controller = ref.read(anomalyHunterControllerProvider.notifier);
    final enabled = state.enabled;
    final accent = enabled ? appSuccess : appTextSecondary;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: enabled ? appAccentStart.withValues(alpha: 0.7) : appBorder,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            enabled ? appAccentStart.withValues(alpha: 0.18) : appSurface,
            appSurface,
          ],
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: appAccentStart.withValues(alpha: enabled ? 0.28 : 0.12),
            ),
            child: const Icon(Icons.radar_rounded, color: appAccentStart),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Flexible(
                      child: Text(
                        'Modo Caçador de Anomalias',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        enabled ? 'ATIVADO' : 'DESATIVADO',
                        style: TextStyle(
                          color: accent,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _statusText(state),
                  style: const TextStyle(
                    color: appTextSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: enabled,
            onChanged: state.loaded ? controller.setEnabled : null,
          ),
        ],
      ),
    );
  }

  String _statusText(HunterState state) {
    if (!state.enabled) {
      return 'Detector desligado. Os alertas manuais UP/DOWN continuam '
          'funcionando.';
    }
    if (state.errorMessage != null) return state.errorMessage!;
    if (state.insufficientData) {
      return 'Candles insuficientes para calcular o AIS.';
    }
    final analysis = state.lastAnalysis;
    final scanAt = state.lastScanAt;
    if (analysis == null || scanAt == null) return 'Aguardando a primeira varredura…';
    return 'Última varredura ${formatTime(scanAt)} · AIS '
        '${analysis.aisScore}/11 · ${analysis.classification.label}';
  }
}
