/// RSI de Wilder. Retorna `null` quando não há candles suficientes
/// (é necessário ao menos `period + 1` fechamentos).
double? computeRsi(List<double> closes, {int period = 14}) {
  if (period < 1 || closes.length < period + 1) return null;

  var gain = 0.0;
  var loss = 0.0;
  for (var i = 1; i <= period; i++) {
    final change = closes[i] - closes[i - 1];
    if (change >= 0) {
      gain += change;
    } else {
      loss -= change;
    }
  }
  var avgGain = gain / period;
  var avgLoss = loss / period;

  for (var i = period + 1; i < closes.length; i++) {
    final change = closes[i] - closes[i - 1];
    final g = change > 0 ? change : 0.0;
    final l = change < 0 ? -change : 0.0;
    avgGain = (avgGain * (period - 1) + g) / period;
    avgLoss = (avgLoss * (period - 1) + l) / period;
  }

  if (avgLoss == 0) return avgGain == 0 ? 50.0 : 100.0;
  final rs = avgGain / avgLoss;
  return 100 - 100 / (1 + rs);
}
