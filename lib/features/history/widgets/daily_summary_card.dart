import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/anomaly_event.dart';
import '../../../data/models/daily_summary.dart';
import '../history_providers.dart';
import 'ais_style.dart';

class DailySummaryCard extends ConsumerWidget {
  const DailySummaryCard({required this.summary, super.key});

  final DailySummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedDayProvider);
    final notifier = ref.read(selectedDayProvider.notifier);
    final today = DateTime.now();
    final isToday = selected ==
        DateTime(today.year, today.month, today.day);
    final maxAis = summary.maxAis;
    final maxColor = maxAis == null
        ? appTextSecondary
        : classificationColor(AnomalyClassification.fromScore(maxAis));

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: appBorder),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [appAccentStart.withValues(alpha: 0.14), appSurface],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isToday ? 'Resumo do Dia' : 'Resumo do mercado',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      formatFullDate(selected),
                      style: const TextStyle(
                        color: appTextSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Dia anterior',
                onPressed: () => notifier.shift(-1),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              IconButton(
                tooltip: 'Escolher dia',
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: selected,
                    firstDate: DateTime(2024),
                    lastDate: today,
                  );
                  if (picked != null) notifier.set(picked);
                },
                icon: const Icon(Icons.calendar_month_rounded),
              ),
              IconButton(
                tooltip: 'Próximo dia',
                onPressed: isToday ? null : () => notifier.shift(1),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _Stat(
                icon: Icons.emoji_events_rounded,
                color: maxColor,
                value: maxAis == null ? '—' : '$maxAis/${AisIndicator.maxScore}',
                label: 'Maior AIS\ndo dia',
              ),
              _Stat(
                icon: Icons.bar_chart_rounded,
                color: appAccentEnd,
                value: '${summary.total}',
                label: 'Eventos\nregistrados',
              ),
              _Stat(
                icon: Icons.arrow_drop_up_rounded,
                color: appSuccess,
                value: '${summary.up}',
                label: 'Anomalias\nde alta',
              ),
              _Stat(
                icon: Icons.arrow_drop_down_rounded,
                color: appDanger,
                value: '${summary.down}',
                label: 'Anomalias\nde baixa',
              ),
            ],
          ),
          if (!summary.isEmpty) ...[
            const SizedBox(height: 14),
            _DistributionBar(summary: summary),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                _Legend('Críticas', summary.critical, appDanger),
                _Legend('Fortes', summary.strong, appCaution),
                _Legend('Atenção', summary.attention, appWarning),
                if (summary.neutral > 0)
                  _Legend('Volatilidade/neutro', summary.neutral, appTextSecondary),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 22),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: appTextSecondary, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _DistributionBar extends StatelessWidget {
  const _DistributionBar({required this.summary});

  final DailySummary summary;

  @override
  Widget build(BuildContext context) {
    final parts = [
      (summary.critical, appDanger),
      (summary.strong, appCaution),
      (summary.attention, appWarning),
    ].where((p) => p.$1 > 0).toList();

    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        height: 8,
        child: Row(
          children: [
            for (final part in parts)
              Expanded(flex: part.$1, child: Container(color: part.$2)),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.label, this.count, this.color);

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          '$label: $count',
          style: const TextStyle(color: appTextSecondary, fontSize: 12),
        ),
      ],
    );
  }
}
