import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Banco SQLite local único do CryptoMega (fonte oficial dos históricos).
///
/// Funciona sem internet. As migrações são aditivas: nunca apagam registros.
class AppDatabase {
  AppDatabase({String? path}) : _path = path;

  static const int schemaVersion = 1;
  static const String fileName = 'cryptomega.db';

  static final AppDatabase instance = AppDatabase();

  final String? _path;
  Database? _db;
  Future<Database>? _opening;

  Future<Database> get database async {
    final existing = _db;
    if (existing != null && existing.isOpen) return existing;

    final pending = _opening;
    if (pending != null) return pending;

    final future = _open();
    _opening = future;
    try {
      final db = await future;
      _db = db;
      return db;
    } finally {
      _opening = null;
    }
  }

  Future<Database> _open() async {
    final path = _path ?? p.join(await getDatabasesPath(), fileName);
    return openDatabase(
      path,
      version: schemaVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        for (var v = 1; v <= version; v++) {
          await _migrate(db, v);
        }
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        for (var v = oldVersion + 1; v <= newVersion; v++) {
          await _migrate(db, v);
        }
      },
    );
  }

  /// Cada versão do esquema é aplicada em ordem e nunca remove dados.
  static Future<void> _migrate(Database db, int version) async {
    switch (version) {
      case 1:
        await db.transaction((txn) async {
          for (final statement in _schemaV1) {
            await txn.execute(statement);
          }
        });
    }
  }

  Future<void> close() async {
    final db = _db;
    _db = null;
    if (db != null && db.isOpen) await db.close();
  }

  static const List<String> _schemaV1 = [
    // Alertas manuais (limites UP/DOWN definidos pelo usuário).
    '''
    CREATE TABLE alert_events (
      id TEXT PRIMARY KEY,
      created_at INTEGER NOT NULL,
      direction TEXT NOT NULL,
      price REAL NOT NULL,
      threshold REAL NOT NULL,
      currency TEXT NOT NULL,
      source TEXT NOT NULL DEFAULT 'manual',
      extra_json TEXT
    )''',
    'CREATE INDEX idx_alert_events_created_at ON alert_events(created_at)',
    'CREATE INDEX idx_alert_events_direction ON alert_events(direction)',

    // Eventos do detector inteligente (AIS).
    '''
    CREATE TABLE anomaly_events (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      symbol TEXT NOT NULL,
      candle_open_time INTEGER NOT NULL,
      detected_at INTEGER NOT NULL,
      price REAL NOT NULL,
      score_up INTEGER NOT NULL,
      score_down INTEGER NOT NULL,
      score_volatility INTEGER NOT NULL,
      ais_score INTEGER NOT NULL,
      classification TEXT NOT NULL,
      direction TEXT NOT NULL,
      volume_relative REAL,
      rsi REAL,
      indicators_json TEXT NOT NULL,
      details_json TEXT,
      notified INTEGER NOT NULL DEFAULT 0,
      notified_at INTEGER,
      evaluation_status TEXT NOT NULL DEFAULT 'none',
      UNIQUE(symbol, candle_open_time)
    )''',
    'CREATE INDEX idx_anomaly_events_detected_at ON anomaly_events(detected_at)',
    'CREATE INDEX idx_anomaly_events_direction ON anomaly_events(direction)',
    'CREATE INDEX idx_anomaly_events_class_score '
        'ON anomaly_events(classification, ais_score)',

    // Estrutura para previsões futuras (ainda sem escrita pelo app).
    '''
    CREATE TABLE ai_market_analysis (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      created_at INTEGER NOT NULL,
      symbol TEXT NOT NULL,
      anomaly_event_id INTEGER REFERENCES anomaly_events(id) ON DELETE SET NULL,
      horizon TEXT NOT NULL,
      direction TEXT NOT NULL,
      confidence REAL,
      entry_price REAL NOT NULL,
      evaluate_after INTEGER NOT NULL,
      gemini_text TEXT,
      status TEXT NOT NULL DEFAULT 'pending',
      extra_json TEXT
    )''',
    'CREATE INDEX idx_ai_analysis_created_at ON ai_market_analysis(created_at)',
    'CREATE INDEX idx_ai_analysis_horizon ON ai_market_analysis(horizon)',
    'CREATE INDEX idx_ai_analysis_status '
        'ON ai_market_analysis(status, evaluate_after)',

    // Avaliações posteriores. UNIQUE(analysis_id) impede avaliação duplicada.
    '''
    CREATE TABLE anomaly_evaluations (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      analysis_id INTEGER NOT NULL UNIQUE
        REFERENCES ai_market_analysis(id) ON DELETE CASCADE,
      evaluated_at INTEGER NOT NULL,
      exit_price REAL NOT NULL,
      change_pct REAL NOT NULL,
      result TEXT NOT NULL,
      extra_json TEXT
    )''',
    'CREATE INDEX idx_anomaly_evaluations_result ON anomaly_evaluations(result)',
  ];
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase.instance;
});
