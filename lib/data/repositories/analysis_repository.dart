import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';
import '../models/performance_stats.dart';

/// Leitura das previsões e avaliações. Hoje as tabelas ficam vazias porque as
/// previsões automáticas do Gemini ainda não foram implementadas.
class AnalysisRepository {
  AnalysisRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<PerformanceStats> getStats() async {
    final db = await _appDatabase.database;

    final total = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM ai_market_analysis'),
        ) ??
        0;
    final pending = Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM ai_market_analysis WHERE status = 'pending'",
          ),
        ) ??
        0;

    final rows = await db.rawQuery(
      'SELECT result, COUNT(*) AS c FROM anomaly_evaluations GROUP BY result',
    );
    int countOf(String result) {
      for (final row in rows) {
        if (row['result'] == result) return (row['c'] as num).toInt();
      }
      return 0;
    }

    return PerformanceStats(
      totalAnalyses: total,
      pending: pending,
      correct: countOf('correct'),
      incorrect: countOf('incorrect'),
      inconclusive: countOf('inconclusive'),
    );
  }
}

final analysisRepositoryProvider = Provider<AnalysisRepository>((ref) {
  return AnalysisRepository(ref.watch(appDatabaseProvider));
});
