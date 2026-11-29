/// Resumo diário calculado a partir dos registros reais do SQLite.
///
/// A pontuação principal do dia é a MAIOR pontuação AIS (nunca a soma).
class DailySummary {
  const DailySummary({
    required this.day,
    required this.maxAis,
    required this.total,
    required this.critical,
    required this.strong,
    required this.attention,
    required this.up,
    required this.down,
    required this.neutral,
  });

  final DateTime day;
  final int? maxAis;
  final int total;
  final int critical;
  final int strong;
  final int attention;
  final int up;
  final int down;
  final int neutral;

  bool get isEmpty => total == 0;
}
