import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:monitor_btc_ai/core/database/app_database.dart';
import 'package:monitor_btc_ai/data/models/bitcoin_price.dart';
import 'package:monitor_btc_ai/data/models/market_alert.dart';
import 'package:monitor_btc_ai/data/repositories/alert_repository.dart';
import 'package:monitor_btc_ai/services/alert_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late AlertRepository repository;
  late AlertService service;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
  database = AppDatabase(path: inMemoryDatabasePath);
  repository = AlertRepository(database);
  service = AlertService(repository);
});

  tearDown(() async {
  await database.close();
});

  test('registra o primeiro alerta quando o histórico está vazio', () async {
    final events = await service.checkThresholds(
      previousPrice: 99,
      currentPrice: 101,
      upperLimit: 100,
      lowerLimit: 90,
      currency: MarketCurrency.usd,
    );

    expect(events, hasLength(1));
    expect(events.single.direction, AlertDirection.up);

    final history = await service.getAlertHistory();

    expect(history, hasLength(1));
    expect(history.single.id, events.single.id);
  });

  test('mantém os alertas mais recentes primeiro', () async {
    await service.checkThresholds(
      previousPrice: 99,
      currentPrice: 101,
      upperLimit: 100,
      lowerLimit: 90,
      currency: MarketCurrency.usd,
    );

    await Future<void>.delayed(const Duration(milliseconds: 2));

    final secondEvents = await service.checkThresholds(
      previousPrice: 91,
      currentPrice: 89,
      upperLimit: 110,
      lowerLimit: 90,
      currency: MarketCurrency.brl,
    );

    expect(secondEvents, hasLength(1));

    final history = await service.getAlertHistory();

    expect(history, hasLength(2));
    expect(history.first.id, secondEvents.single.id);
    expect(history.first.currency, 'BRL');
  });

  test('não registra alerta quando não há cruzamento de limite', () async {
    final events = await service.checkThresholds(
      previousPrice: 95,
      currentPrice: 98,
      upperLimit: 100,
      lowerLimit: 90,
      currency: MarketCurrency.usd,
    );

    expect(events, isEmpty);
    expect(await service.getAlertHistory(), isEmpty);
  });
}