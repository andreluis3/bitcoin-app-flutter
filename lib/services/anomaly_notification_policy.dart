import '../data/models/anomaly_event.dart';

/// Decide se um evento recém-registrado deve gerar notificação.
///
/// Regras:
///  * Somente anomalias críticas (AIS >= [minScore]) notificam.
///  * Mesmo candle nunca notifica duas vezes (garantido pela deduplicação do
///    banco antes desta política ser consultada).
///  * Continuação do episódio: se o candle anterior já foi crítico na mesma
///    direção, não notifica de novo.
///  * Cooldown: não notifica a mesma direção dentro de [cooldown] depois da
///    última notificação.
class AnomalyNotificationPolicy {
  const AnomalyNotificationPolicy({
    this.minScore = 7,
    this.cooldown = const Duration(minutes: 60),
  });

  final int minScore;
  final Duration cooldown;

  bool shouldNotify({
    required AnomalyEvent candidate,
    AnomalyEvent? lastNotified,
    AnomalyEvent? previousCandleEvent,
  }) {
    if (candidate.aisScore < minScore) return false;

    if (previousCandleEvent != null &&
        previousCandleEvent.direction == candidate.direction &&
        previousCandleEvent.aisScore >= minScore) {
      return false;
    }

    final lastAt = lastNotified?.notifiedAt;
    if (lastNotified != null &&
        lastAt != null &&
        lastNotified.direction == candidate.direction &&
        candidate.detectedAt.difference(lastAt) < cooldown) {
      return false;
    }

    return true;
  }
}
