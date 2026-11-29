import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/data_revision.dart';
import '../data/repositories/alert_repository.dart';

import '../data/models/market_alert.dart';
import '../data/models/bitcoin_price.dart';

class AlertService {
  AlertService(this._repository, {void Function()? onChanged})
      : _onChanged = onChanged;

  final AlertRepository _repository;
  final void Function()? _onChanged;

  /// Histórico completo (sem limite fixo), do mais recente ao mais antigo.
  Future<List<MarketAlert>> getAlertHistory() => _repository.getAll();

  Future<List<MarketAlert>> checkThresholds({
    required double previousPrice,
    required double currentPrice,
    required double upperLimit,
    required double lowerLimit,
    required MarketCurrency currency,
  }) async {
    final currencyCode = currency == MarketCurrency.usd ? 'USD' : 'BRL';
    final events = <MarketAlert>[];

    // Dispara apenas no cruzamento do limite.
    if (previousPrice < upperLimit && currentPrice >= upperLimit) {
      events.add(
        _createAlert(
          direction: AlertDirection.up,
          price: currentPrice,
          threshold: upperLimit,
          currency: currencyCode,
        ),
      );
    }

    if (previousPrice > lowerLimit && currentPrice <= lowerLimit) {
      events.add(
        _createAlert(
          direction: AlertDirection.down,
          price: currentPrice,
          threshold: lowerLimit,
          currency: currencyCode,
        ),
      );
    }

    if (events.isNotEmpty) {
      await _repository.insertAll(events);
      _onChanged?.call();
    }

    return events;
  }

  MarketAlert _createAlert({
    required AlertDirection direction,
    required double price,
    required double threshold,
    required String currency,
  }) {
    final now = DateTime.now();
    return MarketAlert(
      id: '${now.microsecondsSinceEpoch}_${direction.name}',
      direction: direction,
      price: price,
      threshold: threshold,
      createdAt: now,
      currency: currency,
    );
  }

  bool validateThresholds({
    required double upperLimit,
    required double lowerLimit,
  }) =>
      upperLimit > lowerLimit && lowerLimit > 0;
}

final alertServiceProvider = Provider<AlertService>((ref) {
  return AlertService(
    ref.watch(alertRepositoryProvider),
    onChanged: () => ref.read(dataRevisionProvider.notifier).bump(),
  );
});
