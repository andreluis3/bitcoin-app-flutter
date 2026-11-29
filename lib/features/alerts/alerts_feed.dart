import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/data_revision.dart';
import '../../data/models/anomaly_event.dart';
import '../../data/models/market_alert.dart';
import '../../data/repositories/alert_repository.dart';
import '../../data/repositories/anomaly_repository.dart';

enum AlertFilter {
  all('Todos'),
  manual('Manuais'),
  anomaly('Anomalias'),
  up('Alta'),
  down('Baixa');

  const AlertFilter(this.label);
  final String label;
}

/// Item unificado da linha do tempo: alerta manual OU evento do detector.
class AlertFeedItem {
  const AlertFeedItem.manual(MarketAlert this.manual) : anomaly = null;
  const AlertFeedItem.anomaly(AnomalyEvent this.anomaly) : manual = null;

  final MarketAlert? manual;
  final AnomalyEvent? anomaly;

  DateTime get time => manual?.createdAt ?? anomaly!.detectedAt;

  bool get isUp => manual != null
      ? manual!.direction == AlertDirection.up
      : anomaly!.direction == AnomalyDirection.up;

  bool get isDown => manual != null
      ? manual!.direction == AlertDirection.down
      : anomaly!.direction == AnomalyDirection.down;

  bool matches(AlertFilter filter) => switch (filter) {
        AlertFilter.all => true,
        AlertFilter.manual => manual != null,
        AlertFilter.anomaly => anomaly != null,
        AlertFilter.up => isUp,
        AlertFilter.down => isDown,
      };
}

class AlertFilterNotifier extends Notifier<AlertFilter> {
  @override
  AlertFilter build() => AlertFilter.all;

  void set(AlertFilter filter) => state = filter;
}

final alertFilterProvider = NotifierProvider<AlertFilterNotifier, AlertFilter>(
  AlertFilterNotifier.new,
);

/// Todos os eventos lidos do SQLite (sem limite fixo), mais recentes primeiro.
final alertFeedProvider = FutureProvider<List<AlertFeedItem>>((ref) async {
  ref.watch(dataRevisionProvider);
  final manual = await ref.watch(alertRepositoryProvider).getAll();
  final anomalies = await ref.watch(anomalyRepositoryProvider).listAll();

  final items = <AlertFeedItem>[
    for (final alert in manual) AlertFeedItem.manual(alert),
    for (final event in anomalies) AlertFeedItem.anomaly(event),
  ]..sort((a, b) => b.time.compareTo(a.time));
  return items;
});
