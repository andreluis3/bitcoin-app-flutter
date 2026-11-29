import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/database/data_revision.dart';
import '../history/anomaly_detail_screen.dart';
import 'alerts_feed.dart';
import 'widgets/alert_history_tile.dart';
import 'widgets/anomaly_feed_tile.dart';

class AlertsScreen extends ConsumerWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feedAsync = ref.watch(alertFeedProvider);
    final filter = ref.watch(alertFilterProvider);

    return Scaffold(
      backgroundColor: appBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Histórico de alertas',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Atualizar histórico',
                    onPressed: () =>
                        ref.read(dataRevisionProvider.notifier).bump(),
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: appSurface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: appBorder),
                    ),
                    child: Text(
                      '${feedAsync.value?.length ?? 0}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Alertas manuais (limites UP/DOWN) e eventos do detector '
                'inteligente, salvos neste aparelho.',
                style: TextStyle(color: appTextSecondary),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final option in AlertFilter.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(option.label),
                          selected: filter == option,
                          onSelected: (_) => ref
                              .read(alertFilterProvider.notifier)
                              .set(option),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: feedAsync.when(
                  data: (items) {
                    final visible =
                        items.where((item) => item.matches(filter)).toList();
                    if (visible.isEmpty) {
                      return _EmptyState(
                        filtered: items.isNotEmpty,
                        filter: filter,
                      );
                    }
                    return ListView.separated(
                      itemCount: visible.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = visible[index];
                        final anomaly = item.anomaly;
                        if (anomaly != null) {
                          return AnomalyFeedTile(
                            event: anomaly,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    AnomalyDetailScreen(event: anomaly),
                              ),
                            ),
                          );
                        }
                        return AlertHistoryTile(alert: item.manual!);
                      },
                    );
                  },
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, stackTrace) => Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Não foi possível carregar o histórico.'),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () =>
                              ref.read(dataRevisionProvider.notifier).bump(),
                          child: const Text('Tentar novamente'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.filtered, required this.filter});

  final bool filtered;
  final AlertFilter filter;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    appAccentStart.withValues(alpha: 0.28),
                    appAccentEnd.withValues(alpha: 0.12),
                  ],
                ),
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                size: 34,
                color: appAccentStart,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              filtered
                  ? 'Nenhum evento em "${filter.label}"'
                  : 'Nenhum evento registrado ainda',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              filtered
                  ? 'Escolha outro filtro para ver os demais registros.'
                  : 'Os alertas aparecem aqui quando o preço cruzar um limite '
                      'UP/DOWN ou quando o Modo Caçador de Anomalias detectar '
                      'um evento.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: appTextSecondary, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
