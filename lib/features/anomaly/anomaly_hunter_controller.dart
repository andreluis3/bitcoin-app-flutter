import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/database/data_revision.dart';
import '../../data/repositories/anomaly_repository.dart';
import '../../data/repositories/bitcoin_repository.dart';
import '../../services/anomaly_detector_service.dart';
import '../../services/anomaly_notification_policy.dart';
import '../../services/notification_service.dart';

class HunterState {
  const HunterState({
    this.loaded = false,
    this.enabled = false,
    this.lastScanAt,
    this.lastAnalysis,
    this.insufficientData = false,
    this.errorMessage,
  });

  final bool loaded;
  final bool enabled;
  final DateTime? lastScanAt;
  final AnomalyAnalysis? lastAnalysis;
  final bool insufficientData;
  final String? errorMessage;

  HunterState copyWith({
    bool? loaded,
    bool? enabled,
    DateTime? lastScanAt,
    AnomalyAnalysis? lastAnalysis,
    bool? insufficientData,
    String? errorMessage,
    bool clearError = false,
  }) {
    return HunterState(
      loaded: loaded ?? this.loaded,
      enabled: enabled ?? this.enabled,
      lastScanAt: lastScanAt ?? this.lastScanAt,
      lastAnalysis: lastAnalysis ?? this.lastAnalysis,
      insufficientData: insufficientData ?? this.insufficientData,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Modo Caçador de Anomalias: varre os candles de 5 min da Binance enquanto o
/// app está aberto (qualquer aba) e registra os eventos no SQLite.
/// Não há monitoramento em segundo plano.
class AnomalyHunterController extends Notifier<HunterState>
    with WidgetsBindingObserver {
  static const prefsKey = 'anomaly_hunter_enabled_v1';
  static const symbol = 'BTCUSDT';
  static const interval = '5m';
  static const candleDuration = Duration(minutes: 5);
  static const scanPeriod = Duration(seconds: 30);
  static const candleLimit = 100;

  static const _detector = AnomalyDetector();
  static const _policy = AnomalyNotificationPolicy();

  Timer? _timer;
  bool _scanning = false;
  int? _lastProcessedOpenMs;

  @override
  HunterState build() {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(this);
      _timer?.cancel();
    });
    Future.microtask(_load);
    return const HunterState();
  }

  Future<void> _load() async {
    var enabled = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      enabled = prefs.getBool(prefsKey) ?? false;
    } catch (_) {
      enabled = false;
    }
    state = state.copyWith(loaded: true, enabled: enabled);
    if (enabled) _start();
  }

  Future<void> setEnabled(bool value) async {
    state = state.copyWith(enabled: value, clearError: true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(prefsKey, value);
    } catch (_) {
      state = state.copyWith(
        errorMessage: 'Não foi possível salvar a preferência do Modo Caçador.',
      );
    }
    if (value) {
      _start();
    } else {
      _stop();
    }
  }

  void _start() {
    _timer?.cancel();
    unawaited(scan());
    _timer = Timer.periodic(scanPeriod, (_) => unawaited(scan()));
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (!state.enabled) return;
    if (lifecycle == AppLifecycleState.resumed) {
      _start();
    } else {
      _stop();
    }
  }

  Future<void> scan() async {
    if (!state.enabled || _scanning) return;
    _scanning = true;
    try {
      final candles = await ref
          .read(bitcoinRepositoryProvider)
          .getRecentCandles(interval: interval, limit: candleLimit);
      if (!state.enabled) return;

      // O último candle da Binance está em formação: descartá-lo evita
      // analisar dados incompletos e não depende do relógio do aparelho.
      final closed = [...candles]..sort((a, b) => a.time.compareTo(b.time));
      if (closed.isNotEmpty) closed.removeLast();

      final now = DateTime.now();
      final analysis = _detector.analyze(closed);
      if (analysis == null) {
        state = state.copyWith(
          lastScanAt: now,
          insufficientData: true,
          clearError: true,
        );
        return;
      }

      state = state.copyWith(
        lastScanAt: now,
        lastAnalysis: analysis,
        insufficientData: false,
        clearError: true,
      );

      final openMs = analysis.candleOpenTime.millisecondsSinceEpoch;
      if (_lastProcessedOpenMs == openMs) return;
      _lastProcessedOpenMs = openMs;

      if (analysis.aisScore < AnomalyDetector.minScoreToRecord) return;
      await _record(analysis, now);
    } catch (_) {
      state = state.copyWith(
        errorMessage: 'Falha na varredura: sem dados da Binance no momento.',
      );
    } finally {
      _scanning = false;
    }
  }

  Future<void> _record(AnomalyAnalysis analysis, DateTime now) async {
    final repository = ref.read(anomalyRepositoryProvider);
    final event = analysis.toEvent(symbol: symbol, detectedAt: now);

    final inserted = await repository.insertIfNew(event);
    if (inserted == null) return; // candle já registrado
    ref.read(dataRevisionProvider.notifier).bump();

    if (!state.enabled) return;

    final lastNotified = await repository.lastNotified(inserted.direction);
    final previous = await repository.findByCandle(
      symbol,
      inserted.candleOpenTime.subtract(candleDuration),
    );

    final notify = _policy.shouldNotify(
      candidate: inserted,
      lastNotified: lastNotified,
      previousCandleEvent: previous,
    );
    if (!notify) return;

    try {
      await ref.read(notificationServiceProvider).showAnomalyAlert(inserted);
      await repository.markNotified(inserted.id!, now);
      ref.read(dataRevisionProvider.notifier).bump();
    } catch (_) {
      // Falha ao notificar não pode perder o evento já registrado.
    }
  }
}

final anomalyHunterControllerProvider =
    NotifierProvider<AnomalyHunterController, HunterState>(
      AnomalyHunterController.new,
    );
