import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/database/data_revision.dart';
import '../anomaly/anomaly_hunter_controller.dart';
import 'anomaly_detail_screen.dart';
import 'history_providers.dart';
import 'widgets/anomaly_history_tile.dart';
import 'widgets/daily_summary_card.dart';
import 'widgets/performance_card.dart';

/// Histórico de análises IA (aba Analista IA): resumo diário, desempenho da IA
/// e eventos do dia lidos do SQLite.
class HistoryView extends ConsumerWidget {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = ref.watch(totalEventsProvider);
    final summary = ref.watch(dailySummaryProvider);
    final stats = ref.watch(performanceStatsProvider);
    final events = ref.watch(dayEventsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.read(dataRevisionProvider.notifier).bump();
        await ref.read(dayEventsProvider.future);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(
                    colors: [appAccentStart, appAccentEnd],
                  ),
                ),
                child: const Icon(Icons.history_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Histórico de análises IA',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                tooltip: 'Atualizar',
                onPressed: () =>
                    ref.read(dataRevisionProvider.notifier).bump(),
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            total.when(
              data: (count) => 'Total: $count '
                  '${count == 1 ? 'evento registrado' : 'eventos registrados'}'
                  ' · dados locais',
              loading: () => 'Carregando…',
              error: (_, _) => 'Não foi possível ler o total.',
            ),
            style: const TextStyle(color: appTextSecondary, fontSize: 13),
          ),
          const SizedBox(height: 16),
          summary.when(
            data: (value) => DailySummaryCard(summary: value),
            loading: () => const _LoadingBox(height: 170),
            error: (_, _) => const _ErrorBox('Não foi possível ler o resumo.'),
          ),
          const SizedBox(height: 16),
          stats.when(
            data: (value) => PerformanceCard(stats: value),
            loading: () => const _LoadingBox(height: 120),
            error: (_, _) =>
                const _ErrorBox('Não foi possível ler o desempenho.'),
          ),
          const SizedBox(height: 20),
          const Text(
            'Eventos do dia',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          events.when(
            data: (list) {
              if (list.isEmpty) return const _EmptyDay();
              return Column(
                children: [
                  for (final event in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AnomalyHistoryTile(
                        event: event,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => AnomalyDetailScreen(event: event),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
            loading: () => const _LoadingBox(height: 120),
            error: (_, _) =>
                const _ErrorBox('Não foi possível ler os eventos.'),
          ),
        ],
      ),
    );
  }
}

class _EmptyDay extends ConsumerWidget {
  const _EmptyDay();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(
      anomalyHunterControllerProvider.select((s) => s.enabled),
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: appBorder),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: appAccentStart.withValues(alpha: 0.16),
            ),
            child: const Icon(Icons.radar_rounded, color: appAccentStart),
          ),
          const SizedBox(height: 12),
          const Text(
            'Nenhuma anomalia registrada neste dia',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            enabled
                ? 'O Modo Caçador está ativo. Os eventos aparecem aqui '
                    'assim que o detector encontrar anomalias.'
                : 'Ative o Modo Caçador de Anomalias na aba Mercado para '
                    'começar a registrar eventos.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: appTextSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _LoadingBox extends StatelessWidget {
  const _LoadingBox({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: const Center(child: CircularProgressIndicator()),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appDanger.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: appDanger.withValues(alpha: 0.4)),
      ),
      child: Text(message, style: const TextStyle(color: appDanger)),
    );
  }
}
