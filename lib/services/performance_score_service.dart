import 'dart:math' as math;

import '../data/models/performance_stats.dart';

/// AI Performance Score (0–100).
///
/// Fórmula: limite inferior do intervalo de Wilson (95%) da taxa de acerto
/// entre previsões corretas + incorretas, multiplicado por 100.
/// Justificativa: penaliza amostras pequenas (10/10 acertos vale menos que
/// 100/100), nunca superestima o desempenho, e ignora previsões pendentes e
/// inconclusivas. Abaixo de [minDecided] previsões decididas, não há nota.
class PerformanceScoreService {
  const PerformanceScoreService();

  static const int minDecided = 30;
  static const double _z = 1.96;
  static const insufficientMessage =
      'Dados insuficientes para calcular o desempenho.';

  double? score(PerformanceStats stats) {
    final n = stats.decided;
    if (n < minDecided) return null;

    final p = stats.correct / n;
    const z2 = _z * _z;
    final denominator = 1 + z2 / n;
    final centre = p + z2 / (2 * n);
    final margin = _z * math.sqrt((p * (1 - p) + z2 / (4 * n)) / n);
    final lower = (centre - margin) / denominator;
    return (lower * 100).clamp(0, 100).toDouble();
  }
}
