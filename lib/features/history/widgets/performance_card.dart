import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../data/models/performance_stats.dart';
import '../../../services/performance_score_service.dart';

class PerformanceCard extends StatelessWidget {
  const PerformanceCard({required this.stats, super.key});

  final PerformanceStats stats;

  @override
  Widget build(BuildContext context) {
    const service = PerformanceScoreService();
    final score = service.score(stats);
    final hitRate = stats.hitRate;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: appBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.trending_up_rounded, color: appAccentStart),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Performance da IA',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (score == null) ...[
            const Text(
              PerformanceScoreService.insufficientMessage,
              style: TextStyle(color: appWarning, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              stats.totalAnalyses == 0
                  ? 'Nenhuma previsão registrada ainda. A nota aparece quando '
                      'houver previsões reais avaliadas (mínimo de '
                      '${PerformanceScoreService.minDecided}).'
                  : 'São necessárias ao menos '
                      '${PerformanceScoreService.minDecided} previsões '
                      'avaliadas como corretas ou incorretas.',
              style: const TextStyle(color: appTextSecondary, fontSize: 12),
            ),
          ] else ...[
            Text(
              '${score.toStringAsFixed(0)}/100',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: appAccentStart,
              ),
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: score / 100,
                minHeight: 8,
                color: appAccentStart,
                backgroundColor: appBorder,
              ),
            ),
            if (hitRate != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Taxa de acerto: ${(hitRate * 100).toStringAsFixed(1)}%',
                  style: const TextStyle(color: appTextSecondary, fontSize: 12),
                ),
              ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              _Count('Análises', stats.totalAnalyses),
              _Count('Avaliadas', stats.evaluated),
              _Count('Corretas', stats.correct),
              _Count('Incorretas', stats.incorrect),
            ],
          ),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.label, this.value);

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            '$value',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
          Text(
            label,
            style: const TextStyle(color: appTextSecondary, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
