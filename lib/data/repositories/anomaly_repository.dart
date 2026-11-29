import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';
import '../models/anomaly_event.dart';
import '../models/daily_summary.dart';

/// Persistência SQLite dos eventos do detector inteligente.
class AnomalyRepository {
  AnomalyRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  static const table = 'anomaly_events';

  /// Insere o evento somente se o candle ainda não foi registrado.
  /// Retorna o evento com `id`, ou `null` se já existia (deduplicação).
  Future<AnomalyEvent?> insertIfNew(AnomalyEvent event) async {
    final db = await _appDatabase.database;
    try {
      return await db.transaction((txn) async {
        final existing = await txn.query(
          table,
          columns: ['id'],
          where: 'symbol = ? AND candle_open_time = ?',
          whereArgs: [event.symbol, event.candleOpenTime.millisecondsSinceEpoch],
          limit: 1,
        );
        if (existing.isNotEmpty) return null;

        final map = event.toMap()..remove('id');
        final id = await txn.insert(table, map);
        return event.copyWith(id: id);
      });
    } on DatabaseException catch (error) {
      // A restrição UNIQUE é a segunda barreira contra duplicatas.
      if (error.isUniqueConstraintError()) return null;
      rethrow;
    }
  }

  Future<AnomalyEvent?> getById(int id) async {
    final db = await _appDatabase.database;
    final rows =
        await db.query(table, where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : AnomalyEvent.fromMap(rows.first);
  }

  /// Todos os eventos, do mais recente para o mais antigo (sem limite fixo).
  Future<List<AnomalyEvent>> listAll() async {
    final db = await _appDatabase.database;
    final rows = await db.query(table, orderBy: 'detected_at DESC, id DESC');
    return rows.map(AnomalyEvent.fromMap).toList();
  }

  Future<List<AnomalyEvent>> listForDay(DateTime day) async {
    final (start, end) = _dayRange(day);
    final db = await _appDatabase.database;
    final rows = await db.query(
      table,
      where: 'detected_at >= ? AND detected_at < ?',
      whereArgs: [start, end],
      orderBy: 'detected_at DESC, id DESC',
    );
    return rows.map(AnomalyEvent.fromMap).toList();
  }

  Future<int> count() async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery('SELECT COUNT(*) AS c FROM $table');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Evento registrado para um candle específico (usado pela política de
  /// notificação para identificar continuação do mesmo episódio).
  Future<AnomalyEvent?> findByCandle(String symbol, DateTime openTime) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      table,
      where: 'symbol = ? AND candle_open_time = ?',
      whereArgs: [symbol, openTime.millisecondsSinceEpoch],
      limit: 1,
    );
    return rows.isEmpty ? null : AnomalyEvent.fromMap(rows.first);
  }

  /// Último evento notificado na direção informada.
  Future<AnomalyEvent?> lastNotified(AnomalyDirection direction) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      table,
      where: 'notified = 1 AND direction = ?',
      whereArgs: [direction.name],
      orderBy: 'notified_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : AnomalyEvent.fromMap(rows.first);
  }

  Future<void> markNotified(int id, DateTime at) async {
    final db = await _appDatabase.database;
    await db.update(
      table,
      {'notified': 1, 'notified_at': at.millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteById(int id) async {
    final db = await _appDatabase.database;
    await db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  /// Resumo do dia calculado por consulta SQL. A pontuação principal é o
  /// MAX(ais_score); a quantidade de eventos é apresentada separadamente.
  Future<DailySummary> dailySummary(DateTime day) async {
    final (start, end) = _dayRange(day);
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        MAX(ais_score) AS max_ais,
        COUNT(*) AS total,
        SUM(CASE WHEN classification = 'critical' THEN 1 ELSE 0 END) AS critical,
        SUM(CASE WHEN classification = 'strong' THEN 1 ELSE 0 END) AS strong,
        SUM(CASE WHEN classification = 'attention' THEN 1 ELSE 0 END) AS attention,
        SUM(CASE WHEN direction = 'up' THEN 1 ELSE 0 END) AS up,
        SUM(CASE WHEN direction = 'down' THEN 1 ELSE 0 END) AS down,
        SUM(CASE WHEN direction = 'neutral' THEN 1 ELSE 0 END) AS neutral
      FROM $table
      WHERE detected_at >= ? AND detected_at < ?
      ''',
      [start, end],
    );
    final row = rows.first;
    int n(String key) => (row[key] as num?)?.toInt() ?? 0;

    return DailySummary(
      day: DateTime(day.year, day.month, day.day),
      maxAis: (row['max_ais'] as num?)?.toInt(),
      total: n('total'),
      critical: n('critical'),
      strong: n('strong'),
      attention: n('attention'),
      up: n('up'),
      down: n('down'),
      neutral: n('neutral'),
    );
  }

  (int, int) _dayRange(DateTime day) {
    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day + 1);
    return (start.millisecondsSinceEpoch, end.millisecondsSinceEpoch);
  }
}

final anomalyRepositoryProvider = Provider<AnomalyRepository>((ref) {
  return AnomalyRepository(ref.watch(appDatabaseProvider));
});
