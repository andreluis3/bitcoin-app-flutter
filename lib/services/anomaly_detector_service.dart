import 'dart:math' as math;

import '../data/models/anomaly_event.dart';
import '../data/models/bitcoin_candle.dart';
import 'indicators.dart';

/// Parâmetros do Anomaly Intelligence Score (candles de 5 minutos).
abstract final class AisParams {
  /// Versão do modelo de pontuação (gravada em details_json de cada evento).
  static const int modelVersion = 2;

  /// Janela de referência (48 candles de 5 min = 4 horas).
  static const int window = 48;
  static const int minCandles = 60;

  /// Os candles mais recentes (o evento) ficam FORA da linha de base, para que
  /// o próprio movimento não infle o "normal" contra o qual ele é medido.
  static const int baselineSkip = 3;

  /// Fração dos maiores valores descartada na média de volume e amplitude.
  static const double trimTop = 0.1;

  /// Limites do RSI usados só como contexto (não alteram a pontuação).
  static const double rsiOversold = 30, rsiOverbought = 70;

  /// Movimentos menores que isto (0,03%) não têm direção.
  static const double minMove = 0.0003;

  /// Piso do desvio-padrão dos retornos (evita z-score explosivo em mercado
  /// quase parado).
  static const double minReturnStd = 0.0005;

  // Limiares (1 ponto / 2 pontos).
  static const double priceZ1 = 2.0, priceZ2 = 3.0;
  static const double volume1 = 2.0, volume2 = 3.0;
  static const double trRatio1 = 1.5, trRatio2 = 2.5;
  static const double accelGrowth = 1.5;

  /// Rompimento que excede 25% do true range médio vale 2 pontos.
  static const double breakAtrFraction = 0.25;

  /// Volume abaixo da média confirma "rompimento sem volume" (divergência).
  static const double divergenceVolume = 1.0;
}

class AnomalyAnalysis {
  const AnomalyAnalysis({
    required this.candleOpenTime,
    required this.price,
    required this.scoreUp,
    required this.scoreDown,
    required this.scoreVolatility,
    required this.aisScore,
    required this.classification,
    required this.direction,
    required this.indicators,
    required this.contradictory,
    required this.details,
    this.volumeRelative,
    this.rsi,
  });

  final DateTime candleOpenTime;
  final double price;
  final int scoreUp;
  final int scoreDown;
  final int scoreVolatility;
  final int aisScore;
  final AnomalyClassification classification;
  final AnomalyDirection direction;

  /// Pontos efetivamente contabilizados no AIS por indicador.
  /// A soma dos valores é igual a [aisScore].
  final Map<String, int> indicators;
  final bool contradictory;
  final Map<String, dynamic> details;
  final double? volumeRelative;
  final double? rsi;

  AnomalyEvent toEvent({required String symbol, required DateTime detectedAt}) {
    return AnomalyEvent(
      symbol: symbol,
      candleOpenTime: candleOpenTime,
      detectedAt: detectedAt,
      price: price,
      scoreUp: scoreUp,
      scoreDown: scoreDown,
      scoreVolatility: scoreVolatility,
      aisScore: aisScore,
      classification: classification,
      direction: direction,
      indicators: indicators,
      volumeRelative: volumeRelative,
      rsi: rsi,
      details: details,
    );
  }
}

/// Detector AIS (0–11). Independente dos limites manuais UP/DOWN.
///
/// Os indicadores são avaliados no último candle FECHADO contra uma linha de
/// base robusta (48 candles anteriores aos 3 mais recentes; mediana/MAD para
/// retornos e média aparada para volume e amplitude). Composição:
///  * Preço (0–2): |retorno| / desvio-padrão robusto (MAD) dos retornos.
///  * Volume (0–2): volume / média aparada do volume da linha de base.
///  * Aceleração (0–2): retorno cresce candle após candle na mesma direção.
///  * Volatilidade (0–2): true range / true range médio aparado. Sem direção.
///  * Rompimento (0–2): fechamento além da máxima/mínima da janela.
///  * Divergência (0–1): rompimento sem confirmação de volume.
///
/// Preço, volume, aceleração e rompimento pertencem a um lado (alta/baixa).
/// score_up e score_down somam cada lado separadamente. O AIS usa SOMENTE o
/// lado dominante (sinais contraditórios nunca são somados; em empate o lado
/// direcional vale 0) mais volatilidade e divergência.
class AnomalyDetector {
  const AnomalyDetector();

  /// Eventos com AIS abaixo disto são considerados "Normal" e não são salvos.
  static const int minScoreToRecord = 2;

  /// Retorna `null` quando os dados são insuficientes ou inválidos.
  AnomalyAnalysis? analyze(List<BitcoinCandle> candles) {
    const w = AisParams.window;
    final n = candles.length;
    if (n < AisParams.minCandles) return null;

    for (final c in candles) {
      final valid = c.open.isFinite &&
          c.high.isFinite &&
          c.low.isFinite &&
          c.close.isFinite &&
          c.volume.isFinite &&
          c.close > 0 &&
          c.high > 0 &&
          c.low > 0 &&
          c.volume >= 0;
      if (!valid) return null;
    }

    double ret(int i) => candles[i].close / candles[i - 1].close - 1;
    double trueRange(int i) {
      final c = candles[i];
      final prevClose = candles[i - 1].close;
      return math.max(
        c.high - c.low,
        math.max((c.high - prevClose).abs(), (c.low - prevClose).abs()),
      );
    }

    int sign(double r) => r.abs() < AisParams.minMove ? 0 : (r > 0 ? 1 : -1);

    int tier(double? value, double t1, double t2) {
      if (value == null) return 0;
      if (value >= t2) return 2;
      if (value >= t1) return 1;
      return 0;
    }

    final last = candles[n - 1];

    // Linha de base ROBUSTA: 48 candles anteriores aos 3 mais recentes.
    final bFirst = n - AisParams.baselineSkip - w;
    final bLast = n - 1 - AisParams.baselineSkip;
    final baseReturns = [for (var i = bFirst; i <= bLast; i++) ret(i)];
    final centre = median(baseReturns);
    final sigma = math.max(
      robustSigma(baseReturns, centre: centre),
      AisParams.minReturnStd,
    );

    final baseVolumes = [
      for (var i = bFirst; i <= bLast; i++) candles[i].volume,
    ];
    final avgVolume = trimmedMean(baseVolumes, trimTop: AisParams.trimTop);
    final double? relVolume = avgVolume > 0 ? last.volume / avgVolume : null;

    final baseRanges = [for (var i = bFirst; i <= bLast; i++) trueRange(i)];
    final meanTr = trimmedMean(baseRanges, trimTop: AisParams.trimTop);
    final double? trRatio = meanTr > 0 ? trueRange(n - 1) / meanTr : null;

    // Suporte/resistência: extremos dos 48 candles anteriores ao último
    // (inclui os recentes, pois um rompimento é um NOVO extremo).
    final rFirst = n - 1 - w;
    final priorHigh =
        candles.sublist(rFirst, n - 1).map((c) => c.high).reduce(math.max);
    final priorLow =
        candles.sublist(rFirst, n - 1).map((c) => c.low).reduce(math.min);

    final r1 = ret(n - 1);
    final r2 = ret(n - 2);
    final r3 = ret(n - 3);
    final s1 = sign(r1), s2 = sign(r2), s3 = sign(r3);
    final z = (r1 - centre) / sigma;

    // Cada indicador direcional: (pontos, lado) com lado 1 = alta, -1 = baixa.
    final price = (tier(z.abs(), AisParams.priceZ1, AisParams.priceZ2), s1);
    final volume = (tier(relVolume, AisParams.volume1, AisParams.volume2), s1);

    var accelPoints = 0;
    if (s1 != 0 && s1 == s2 && r1.abs() >= AisParams.accelGrowth * r2.abs()) {
      accelPoints = 1;
      if (s3 == s1 && r2.abs() > r3.abs()) accelPoints = 2;
    }
    final accel = (accelPoints, s1);

    var breakSide = 0;
    var breakDistance = 0.0;
    if (last.close > priorHigh) {
      breakSide = 1;
      breakDistance = last.close - priorHigh;
    } else if (last.close < priorLow) {
      breakSide = -1;
      breakDistance = priorLow - last.close;
    }
    var breakPoints = 0;
    if (breakSide != 0) {
      breakPoints =
          breakDistance >= AisParams.breakAtrFraction * meanTr && meanTr > 0
              ? 2
              : 1;
    }
    final brk = (breakPoints, breakSide);

    final volatilityPoints =
        tier(trRatio, AisParams.trRatio1, AisParams.trRatio2);

    final divergence = breakSide != 0 &&
            relVolume != null &&
            relVolume < AisParams.divergenceVolume
        ? 1
        : 0;

    var up = 0;
    var down = 0;
    for (final (points, side) in [price, volume, accel, brk]) {
      if (side > 0) {
        up += points;
      } else if (side < 0) {
        down += points;
      }
    }

    final dominant = up > down ? 1 : (down > up ? -1 : 0);
    final contradictory = up == down && up > 0;

    int counted((int, int) indicator) =>
        dominant != 0 && indicator.$2 == dominant ? indicator.$1 : 0;

    final indicators = <String, int>{
      AisIndicator.abnormalPrice: counted(price),
      AisIndicator.highVolume: counted(volume),
      AisIndicator.acceleration: counted(accel),
      AisIndicator.volatility: volatilityPoints,
      AisIndicator.supportBreak: counted(brk),
      AisIndicator.volumeDivergence:
          dominant != 0 && breakSide == dominant ? divergence : 0,
    };
    final ais = indicators.values.fold<int>(0, (a, b) => a + b);

    final strength = math.max(up, down);
    final direction = (contradictory || strength < 2)
        ? AnomalyDirection.neutral
        : (dominant > 0 ? AnomalyDirection.up : AnomalyDirection.down);

    final rsiValue = computeRsi(candles.map((c) => c.close).toList());
    final rsiZone = rsiValue == null
        ? null
        : rsiValue < AisParams.rsiOversold
            ? 'oversold'
            : rsiValue > AisParams.rsiOverbought
                ? 'overbought'
                : 'neutral';

    return AnomalyAnalysis(
      candleOpenTime: last.time,
      price: last.close,
      scoreUp: up,
      scoreDown: down,
      scoreVolatility: volatilityPoints,
      aisScore: ais,
      classification: AnomalyClassification.fromScore(ais),
      direction: direction,
      indicators: indicators,
      contradictory: contradictory,
      volumeRelative: relVolume,
      rsi: rsiValue,
      details: {
        'model_version': AisParams.modelVersion,
        'interval': '5m',
        'window': w,
        'return_pct': r1 * 100,
        'return_z': z,
        'move_3c_pct': (last.close / candles[n - 4].close - 1) * 100,
        'true_range_ratio': trRatio,
        'mean_true_range': meanTr,
        'prior_high': priorHigh,
        'prior_low': priorLow,
        'break_side': breakSide,
        'contradictory': contradictory,
        'rsi_zone': rsiZone,
      },
    );
  }
}
