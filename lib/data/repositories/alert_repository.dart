import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';
import '../models/market_alert.dart';

/// Persistência SQLite dos alertas manuais (limites UP/DOWN).
class AlertRepository {
  AlertRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  static const table = 'alert_events';

  /// Insere em transação. Registros com `id` já existente são ignorados.
  Future<void> insertAll(List<MarketAlert> alerts) async {
    if (alerts.isEmpty) return;
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final alert in alerts) {
        batch.insert(
          table,
          {
            'id': alert.id,
            'created_at': alert.createdAt.millisecondsSinceEpoch,
            'direction': alert.direction.name,
            'price': alert.price,
            'threshold': alert.threshold,
            'currency': alert.currency,
            'source': 'manual',
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<MarketAlert>> getAll() async {
    final db = await _appDatabase.database;
    final rows = await db.query(table, orderBy: 'created_at DESC');
    return rows.map(_fromRow).toList();
  }

  Future<int> count() async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery('SELECT COUNT(*) AS c FROM $table');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> deleteById(String id) async {
    final db = await _appDatabase.database;
    await db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  MarketAlert _fromRow(Map<String, Object?> row) {
    return MarketAlert(
      id: row['id'] as String,
      direction: AlertDirection.values.firstWhere(
        (value) => value.name == row['direction'],
        orElse: () => AlertDirection.up,
      ),
      price: (row['price'] as num).toDouble(),
      threshold: (row['threshold'] as num).toDouble(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (row['created_at'] as num).toInt(),
      ),
      currency: row['currency'] as String? ?? 'USD',
    );
  }
}

final alertRepositoryProvider = Provider<AlertRepository>((ref) {
  return AlertRepository(ref.watch(appDatabaseProvider));
});
