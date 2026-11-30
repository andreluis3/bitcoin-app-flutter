import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/widgets/pill_selector.dart';
import '../../data/models/bitcoin_price.dart';
import 'market_controller.dart';
import 'widgets/alert_threshold_form.dart';
import 'widgets/anomaly_hunter_card.dart';
import 'widgets/bitcoin_chart.dart';
import 'widgets/bitcoin_price_card.dart';
import 'widgets/market_header.dart';
import 'widgets/market_metrics.dart';

class MarketScreen extends ConsumerStatefulWidget {
  const MarketScreen({super.key});

  @override
  ConsumerState<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends ConsumerState<MarketScreen> {
  final TextEditingController upperController = TextEditingController();
  final TextEditingController lowerController = TextEditingController();

  // Rascunhos independentes para cada moeda.
  final Map<MarketCurrency, String> _upperDrafts = {};
  final Map<MarketCurrency, String> _lowerDrafts = {};

  MarketCurrency? _lastCurrency;
  double? _lastUpperLimit;
  double? _lastLowerLimit;

  bool _isEditingUpper = false;
  bool _isEditingLower = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    upperController.addListener(_onUpperChanged);
    lowerController.addListener(_onLowerChanged);
  }

  void _onUpperChanged() {
    final currency = _lastCurrency;
    if (currency == null) return;

    _upperDrafts[currency] = upperController.text;

    if (!_isEditingUpper && upperController.text.isNotEmpty) {
      _isEditingUpper = true;
    }
  }

  void _onLowerChanged() {
    final currency = _lastCurrency;
    if (currency == null) return;

    _lowerDrafts[currency] = lowerController.text;

    if (!_isEditingLower && lowerController.text.isNotEmpty) {
      _isEditingLower = true;
    }
  }

  String _formatLimit(double value) {
    return value > 0 ? value.toStringAsFixed(2) : '';
  }

  void _setControllerText(
    TextEditingController controller,
    String text,
  ) {
    if (controller.text == text) return;

    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _syncLimitFields({
    required MarketCurrency currency,
    required double upper,
    required double lower,
  }) {
    final currencyChanged = _lastCurrency != currency;
    final limitsChanged =
        _lastUpperLimit != upper || _lastLowerLimit != lower;

    if (!currencyChanged && !limitsChanged) return;

    if (currencyChanged) {
      // Guarda o que estava sendo digitado na moeda anterior.
      final previousCurrency = _lastCurrency;
      if (previousCurrency != null) {
        _upperDrafts[previousCurrency] = upperController.text;
        _lowerDrafts[previousCurrency] = lowerController.text;
      }

      _lastCurrency = currency;
      _isEditingUpper = false;
      _isEditingLower = false;

      // Restaura o rascunho da moeda selecionada, se existir.
      final upperDraft = _upperDrafts[currency];
      final lowerDraft = _lowerDrafts[currency];

      _setControllerText(
        upperController,
        upperDraft ?? _formatLimit(upper),
      );
      _setControllerText(
        lowerController,
        lowerDraft ?? _formatLimit(lower),
      );
    } else {
      // Atualizações periódicas de preço não alteram os campos.
      // Só sincroniza limites realmente alterados externamente
      // quando o respectivo campo não está em edição.
      if (!_isEditingUpper) {
        _setControllerText(
          upperController,
          _formatLimit(upper),
        );
      }

      if (!_isEditingLower) {
        _setControllerText(
          lowerController,
          _formatLimit(lower),
        );
      }
    }

    _lastUpperLimit = upper;
    _lastLowerLimit = lower;
  }

  @override
  void dispose() {
    upperController.removeListener(_onUpperChanged);
    lowerController.removeListener(_onLowerChanged);
    upperController.dispose();
    lowerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(marketControllerProvider);
    final controller = ref.read(marketControllerProvider.notifier);

    _syncLimitFields(
      currency: state.currency,
      upper: state.upperLimit,
      lower: state.lowerLimit,
    );

    final currentPrice = state.price;

    return Scaffold(
      backgroundColor: appBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Center(
            // Em telas largas (tablet) o conteúdo não se estica demais.
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MarketHeader(
                    connecting: state.isLoading && currentPrice.price == 0,
                    refreshing: state.isLoading,
                    onRefresh: () => controller.refresh(),
                  ),
                  if (state.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: appDanger.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: appDanger.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Text(
                        state.errorMessage!,
                        style: const TextStyle(color: appDanger, fontSize: 12),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  PillSelector<MarketCurrency>(
                    options: const [
                      PillOption(MarketCurrency.usd, 'USD'),
                      PillOption(MarketCurrency.brl, 'BRL'),
                    ],
                    selected: state.currency,
                    onChanged: controller.setCurrency,
                  ),
                  const SizedBox(height: 16),
                  const AnomalyHunterCard(),
                  const SizedBox(height: 16),
                  BitcoinPriceCard(
                    price: currentPrice,
                    currency: state.currency,
                    changePercent24h: currentPrice.changePercent24h,
                    isLoading: state.isLoading && currentPrice.price == 0,
                  ),
                  const SizedBox(height: 16),
                  PillSelector<String>(
                    options: const [
                      PillOption('1H', '1H'),
                      PillOption('24H', '24H'),
                      PillOption('7D', '7D'),
                      PillOption('1M', '1M'),
                      PillOption('1Y', '1Y'),
                    ],
                    selected: state.selectedPeriod,
                    onChanged: controller.setPeriod,
                  ),
                  const SizedBox(height: 16),
                  // Mantém o gráfico visível durante atualizações silenciosas.
                  if (state.chartData.isEmpty && state.isLoading)
                    const SizedBox(
                      height: 210,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else
                    BitcoinChart(
                      candles: state.chartData,
                      currency: state.currency,
                    ),
                  const SizedBox(height: 16),
                  MarketMetrics(
                    maxPrice: state.chartData.isEmpty
                        ? 0
                        : state.chartData
                            .map((c) => c.high)
                            .reduce((a, b) => a > b ? a : b),
                    minPrice: state.chartData.isEmpty
                        ? 0
                        : state.chartData
                            .map((c) => c.low)
                            .reduce((a, b) => a < b ? a : b),
                    volume: state.chartData.fold(
                      0.0,
                      (sum, candle) => sum + candle.volume,
                    ),
                    currency: state.currency,
                  ),
                  const SizedBox(height: 16),
                  AlertThresholdForm(
                    upperController: upperController,
                    lowerController: lowerController,
                    upperLimit: state.upperLimit,
                    lowerLimit: state.lowerLimit,
                    onSave: () {
                      if (!_isSaving) {
                        _saveLimits(controller);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _saveLimits(MarketController controller) async {
    if (_isSaving) return;

    final upper = double.tryParse(
      upperController.text.trim().replaceAll(',', '.'),
    );
    final lower = double.tryParse(
      lowerController.text.trim().replaceAll(',', '.'),
    );

    if (upper == null ||
        lower == null ||
        !upper.isFinite ||
        !lower.isFinite ||
        upper <= 0 ||
        lower <= 0) {
      _showMessage('Informe limites numéricos maiores que zero.');
      return;
    }

    if (upper <= lower) {
      _showMessage(
        'O limite superior deve ser maior que o inferior.',
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final saved = await controller.updateThresholds(
        upperLimit: upper,
        lowerLimit: lower,
      );

      if (!mounted) return;

      if (saved) {
        final currency = ref.read(marketControllerProvider).currency;

        _upperDrafts[currency] = _formatLimit(upper);
        _lowerDrafts[currency] = _formatLimit(lower);

        _isEditingUpper = false;
        _isEditingLower = false;

        _setControllerText(upperController, _formatLimit(upper));
        _setControllerText(lowerController, _formatLimit(lower));

        _showMessage('Limites salvos neste dispositivo.');
      } else {
        _showMessage('Não foi possível salvar os limites.');
      }
    } catch (error) {
      if (mounted) {
        _showMessage('Erro ao salvar os limites: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }
}
