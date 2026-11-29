import 'dart:convert';

enum AnomalyClassification {
  normal,
  attention,
  strong,
  critical;

  static AnomalyClassification fromScore(int score) {
    if (score >= 7) return critical;
    if (score >= 4) return strong;
    if (score >= 2) return attention;
    return normal;
  }

  static AnomalyClassification fromName(String? name) {
    return values.firstWhere(
      (value) => value.name == name,
      orElse: () => normal,
    );
  }

  String get label => switch (this) {
        normal => 'Normal',
        attention => 'Atenção',
        strong => 'Anomalia forte',
        critical => 'Anomalia crítica',
      };
}

enum AnomalyDirection {
  up,
  down,
  neutral;

  static AnomalyDirection fromName(String? name) {
    return values.firstWhere(
      (value) => value.name == name,
      orElse: () => neutral,
    );
  }

  /// Rótulo curto de tendência.
  String get label => switch (this) {
        up => 'Alta',
        down => 'Baixa',
        neutral => 'Neutro',
      };

  /// Rótulo do tipo de evento.
  String get eventLabel => switch (this) {
        up => 'Anomalia de alta',
        down => 'Anomalia de baixa',
        neutral => 'Anomalia de volatilidade',
      };
}

enum EvaluationStatus {
  none,
  pending,
  correct,
  incorrect,
  inconclusive;

  static EvaluationStatus fromName(String? name) {
    return values.firstWhere(
      (value) => value.name == name,
      orElse: () => none,
    );
  }
}

/// Chaves e pesos dos seis indicadores do AIS (total 11).
abstract final class AisIndicator {
  static const abnormalPrice = 'abnormal_price';
  static const highVolume = 'high_volume';
  static const acceleration = 'acceleration';
  static const volatility = 'volatility';
  static const supportBreak = 'support_break';
  static const volumeDivergence = 'volume_divergence';

  static const order = [
    abnormalPrice,
    highVolume,
    acceleration,
    volatility,
    supportBreak,
    volumeDivergence,
  ];

  static const maxPoints = {
    abnormalPrice: 2,
    highVolume: 2,
    acceleration: 2,
    volatility: 2,
    supportBreak: 2,
    volumeDivergence: 1,
  };

  static const labels = {
    abnormalPrice: 'Oscilação anormal de preço',
    highVolume: 'Volume fora do padrão',
    acceleration: 'Aceleração do movimento',
    volatility: 'Volatilidade anormal',
    supportBreak: 'Rompimento de suporte/resistência',
    volumeDivergence: 'Divergência de volume',
  };

  static const maxScore = 11;
}

class AnomalyEvent {
  const AnomalyEvent({
    this.id,
    required this.symbol,
    required this.candleOpenTime,
    required this.detectedAt,
    required this.price,
    required this.scoreUp,
    required this.scoreDown,
    required this.scoreVolatility,
    required this.aisScore,
    required this.classification,
    required this.direction,
    required this.indicators,
    this.volumeRelative,
    this.rsi,
    this.details = const {},
    this.notified = false,
    this.notifiedAt,
    this.evaluationStatus = EvaluationStatus.none,
  });

  final int? id;
  final String symbol;
  final DateTime candleOpenTime;
  final DateTime detectedAt;
  final double price;
  final int scoreUp;
  final int scoreDown;
  final int scoreVolatility;
  final int aisScore;
  final AnomalyClassification classification;
  final AnomalyDirection direction;
  final Map<String, int> indicators;
  final double? volumeRelative;
  final double? rsi;
  final Map<String, dynamic> details;
  final bool notified;
  final DateTime? notifiedAt;
  final EvaluationStatus evaluationStatus;

  AnomalyEvent copyWith({
    int? id,
    bool? notified,
    DateTime? notifiedAt,
  }) {
    return AnomalyEvent(
      id: id ?? this.id,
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
      notified: notified ?? this.notified,
      notifiedAt: notifiedAt ?? this.notifiedAt,
      evaluationStatus: evaluationStatus,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'symbol': symbol,
      'candle_open_time': candleOpenTime.millisecondsSinceEpoch,
      'detected_at': detectedAt.millisecondsSinceEpoch,
      'price': price,
      'score_up': scoreUp,
      'score_down': scoreDown,
      'score_volatility': scoreVolatility,
      'ais_score': aisScore,
      'classification': classification.name,
      'direction': direction.name,
      'volume_relative': volumeRelative,
      'rsi': rsi,
      'indicators_json': jsonEncode(indicators),
      'details_json': jsonEncode(details),
      'notified': notified ? 1 : 0,
      'notified_at': notifiedAt?.millisecondsSinceEpoch,
      'evaluation_status': evaluationStatus.name,
    };
  }

  factory AnomalyEvent.fromMap(Map<String, Object?> map) {
    return AnomalyEvent(
      id: map['id'] as int?,
      symbol: map['symbol'] as String? ?? 'BTCUSDT',
      candleOpenTime: DateTime.fromMillisecondsSinceEpoch(
        (map['candle_open_time'] as num).toInt(),
      ),
      detectedAt: DateTime.fromMillisecondsSinceEpoch(
        (map['detected_at'] as num).toInt(),
      ),
      price: (map['price'] as num).toDouble(),
      scoreUp: (map['score_up'] as num?)?.toInt() ?? 0,
      scoreDown: (map['score_down'] as num?)?.toInt() ?? 0,
      scoreVolatility: (map['score_volatility'] as num?)?.toInt() ?? 0,
      aisScore: (map['ais_score'] as num?)?.toInt() ?? 0,
      classification:
          AnomalyClassification.fromName(map['classification'] as String?),
      direction: AnomalyDirection.fromName(map['direction'] as String?),
      volumeRelative: (map['volume_relative'] as num?)?.toDouble(),
      rsi: (map['rsi'] as num?)?.toDouble(),
      indicators: _decodeIndicators(map['indicators_json'] as String?),
      details: _decodeDetails(map['details_json'] as String?),
      notified: (map['notified'] as num?)?.toInt() == 1,
      notifiedAt: map['notified_at'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              (map['notified_at'] as num).toInt(),
            ),
      evaluationStatus:
          EvaluationStatus.fromName(map['evaluation_status'] as String?),
    );
  }

  static Map<String, int> _decodeIndicators(String? raw) {
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const {};
      return {
        for (final entry in decoded.entries)
          if (entry.value is num) '${entry.key}': (entry.value as num).toInt(),
      };
    } catch (_) {
      return const {};
    }
  }

  static Map<String, dynamic> _decodeDetails(String? raw) {
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : const {};
    } catch (_) {
      return const {};
    }
  }
}
