/// Contagens reais de previsões e avaliações (hoje sempre zero até que as
/// previsões automáticas sejam implementadas).
class PerformanceStats {
  const PerformanceStats({
    this.totalAnalyses = 0,
    this.pending = 0,
    this.correct = 0,
    this.incorrect = 0,
    this.inconclusive = 0,
  });

  final int totalAnalyses;
  final int pending;
  final int correct;
  final int incorrect;
  final int inconclusive;

  int get evaluated => correct + incorrect + inconclusive;
  int get decided => correct + incorrect;

  /// Considera somente previsões corretas ou incorretas.
  double? get hitRate => decided == 0 ? null : correct / decided;
}
