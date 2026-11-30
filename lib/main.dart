
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import 'app/app.dart';
import 'core/database/app_database.dart';
import 'core/widgets/safe_error_widget.dart';
import 'data/repositories/ai_health_repository.dart';
import 'data/repositories/alert_repository.dart';
import 'services/legacy_alert_migrator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Nunca mostrar a tela vermelha de erro ao usuário: o erro segue sendo
  // registrado no console, mas a interface exibe um aviso discreto.
  ErrorWidget.builder = (details) => SafeErrorWidget(details: details);

  // Inicializa o Hive
  await Hive.initFlutter();

  // Abre as caixas utilizadas pelo chatbot
  await Hive.openBox<dynamic>('btc_chat_messages');
  await Hive.openBox<dynamic>('btc_chat_metadata');
  // Telemetria de saúde da IA (indicadores de recuperação do Gemini).
  try {
    await Hive.openBox<dynamic>(AiHealthRepository.boxName);
  } catch (error) {
    debugPrint('Falha ao abrir o histórico de saúde da IA: $error');
  }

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
