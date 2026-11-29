
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import 'app/app.dart';
import 'core/database/app_database.dart';
import 'data/repositories/alert_repository.dart';
import 'services/legacy_alert_migrator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa o Hive
  await Hive.initFlutter();

  // Abre as caixas utilizadas pelo chatbot
  await Hive.openBox<dynamic>('btc_chat_messages');
  await Hive.openBox<dynamic>('btc_chat_metadata');

  // Abre o SQLite local e migra o histórico antigo de alertas
  // (SharedPreferences). Falhas aqui não impedem o app de abrir.
  try {
    await AppDatabase.instance.database;
    await LegacyAlertMigrator(
      AlertRepository(AppDatabase.instance),
    ).migrate();
  } catch (error) {
    debugPrint('Falha ao preparar o banco local: $error');
  }

  // Inicializa o aplicativo com Riverpod
  runApp(
    const ProviderScope(
      child: BitcoinMonitorApp(),
    ),
  );
}
