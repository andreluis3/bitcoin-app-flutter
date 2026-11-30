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

/// Mediana. Retorna 0 para lista vazia.
double median(List<double> values) {
  if (values.isEmpty) return 0;
  final sorted = [...values]..sort();
  final mid = sorted.length ~/ 2;
  return sorted.length.isOdd ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2;
}

/// Desvio-padrão robusto: 1,4826 x MAD (desvio absoluto mediano).
/// Equivale ao desvio-padrão em dados normais, mas um candle extremo na
/// janela quase não o afeta.
double robustSigma(List<double> values, {double? centre}) {
  if (values.length < 2) return 0;
  final c = centre ?? median(values);
  final deviations = [for (final v in values) (v - c).abs()];
  return 1.4826 * median(deviations);
}

/// Média descartando a fração [trimTop] dos maiores valores, para que um
/// pico antigo de volume/amplitude não "esconda" uma anomalia nova.
double trimmedMean(List<double> values, {double trimTop = 0.1}) {
  if (values.isEmpty) return 0;
  final sorted = [...values]..sort();
  final drop = (sorted.length * trimTop).ceil();
  final keep = sorted.length - drop;
  final used = keep >= 1 ? sorted.sublist(0, keep) : sorted;
  return used.reduce((a, b) => a + b) / used.length;
}
