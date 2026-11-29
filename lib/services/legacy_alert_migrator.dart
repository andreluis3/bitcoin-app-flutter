import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/models/market_alert.dart';
import '../data/repositories/alert_repository.dart';

/// Copia o histórico antigo (SharedPreferences) para o SQLite.
///
/// A cópia é idempotente e não apaga a chave antiga, que permanece como
/// backup. Se a gravação falhar, a flag não é marcada e a migração será
/// tentada novamente na próxima abertura.
class LegacyAlertMigrator {
  LegacyAlertMigrator(this._repository);

  static const legacyKey = 'btc_market_alert_history_v1';
  static const doneKey = 'btc_alert_history_migrated_to_sqlite_v1';

  final AlertRepository _repository;

  /// Retorna a quantidade de alertas copiados.
  Future<int> migrate() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(doneKey) ?? false) return 0;

    final alerts = _readLegacy(prefs.getString(legacyKey));
    if (alerts.isNotEmpty) {
      await _repository.insertAll(alerts);
    }
    await prefs.setBool(doneKey, true);
    return alerts.length;
  }

  List<MarketAlert> _readLegacy(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((item) => MarketAlert.fromJson(Map<String, dynamic>.from(item)))
          .where((alert) => alert.id.isNotEmpty)
          .toList();
    } catch (_) {
      // JSON inválido: não há o que migrar.
      return const [];
    }
  }
}
