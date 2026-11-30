import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/anomaly_event.dart';
import '../../data/models/bitcoin_price.dart';
import '../../services/anomaly_interpreter.dart';
import 'widgets/ais_style.dart';

class AnomalyDetailScreen extends StatelessWidget {
  const AnomalyDetailScreen({required this.event, super.key});

  final AnomalyEvent event;

  @override
  Widget build(BuildContext context) {
    final color = classificationColor(event.classification);
    final idLabel = event.id == null
        ? 'Evento'
        : 'Evento #${event.id.toString().padLeft(6, '0')}';

    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        backgroundColor: appBackground,
        title: Text(idLabel),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        event.direction.eventLabel,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: appTextSecondary,
                        ),
                      ),
                    ),
                    _Chip(event.classification.label, color),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${event.aisScore}/${AisIndicator.maxScore} pontos',
                  style: TextStyle(
                    color: color,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatDateNumeric(event.detectedAt)} — '
                  '${formatTime(event.detectedAt)}',
                  style: const TextStyle(
                    color: appTextSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                _Bar(
                  value: event.aisScore / AisIndicator.maxScore,
                  color: color,
                  height: 10,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _Card(
            title: 'Leitura do detector',
            child: Text(
              AnomalyInterpreter.describe(event),
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
          ),
          const SizedBox(height: 14),
          _Card(
            title: 'Composição da pontuação',
            child: Column(
              children: [
                for (final key in AisIndicator.order)
                  _IndicatorRow(
                    label: AisIndicator.labels[key]!,
                    points: event.indicators[key] ?? 0,
                    max: AisIndicator.maxPoints[key]!,
                    color: color,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _Card(
            title: 'Registro',
            child: Column(
              children: [
                _InfoRow(
                  'Preço BTC',
                  formatPrice(event.price, currency: MarketCurrency.usd),
                ),
                _InfoRow(
                  'Direção',
                  event.direction.label,
                  valueColor: directionColor(event.direction),
                ),
                _InfoRow('Score de alta (UP)', '${event.scoreUp}'),
                _InfoRow('Score de baixa (DOWN)', '${event.scoreDown}'),
                _InfoRow('Score de volatilidade', '${event.scoreVolatility}'),
                _InfoRow(
                  'Volume relativo',
                  event.volumeRelative == null
                      ? 'Indisponível'
                      : '${event.volumeRelative!.toStringAsFixed(1)}x',
                ),
                _InfoRow(
                  'RSI (14)',
                  event.rsi == null
                      ? 'Indisponível'
                      : event.rsi!.toStringAsFixed(0),
                ),
                _InfoRow(
                  'Origem',
                  'Detector inteligente · ${event.symbol} · 5m',
                ),
                _InfoRow('Horizonte', 'Sem previsão associada'),
                _InfoRow('Confiança', 'Sem previsão associada'),
                _InfoRow('Gemini', 'Não solicitada'),
                _InfoRow(
                  'Notificação',
                  event.notified && event.notifiedAt != null
                      ? 'Enviada às ${formatTime(event.notifiedAt!)}'
                      : 'Não enviada',
                ),
              ],
            ),
          ),
          if (_metrics().isNotEmpty) ...[
            const SizedBox(height: 14),
            _Card(
              title: 'Métricas do candle (5m)',
              child: Column(
                children: [
                  for (final entry in _metrics()) _InfoRow(entry.$1, entry.$2),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          _Card(
            title: 'Resultado posterior',
            child: _EvaluationBlock(status: event.evaluationStatus),
          ),
        ],
      ),
    );
  }

  List<(String, String)> _metrics() {
    final d = event.details;
    String? fmt(String key, int digits, {String suffix = ''}) {
      final v = d[key];
      return v is num ? '${v.toStringAsFixed(digits)}$suffix' : null;
    }

    final rows = <(String, String?)>[
      ('Variação do candle', fmt('return_pct', 2, suffix: '%')),
      ('Z-score do retorno', fmt('return_z', 2)),
      ('True range vs. média', fmt('true_range_ratio', 2, suffix: 'x')),
      ('Máxima da janela (4h)', fmt('prior_high', 2)),
      ('Mínima da janela (4h)', fmt('prior_low', 2)),
    ];
    return [
      for (final row in rows)
        if (row.$2 != null) (row.$1, row.$2!),
    ];
  }
}

class _EvaluationBlock extends StatelessWidget {
  const _EvaluationBlock({required this.status});

  final EvaluationStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color, text) = switch (status) {
      EvaluationStatus.none => (
          'Sem previsão associada',
          appTextSecondary,
          'Este evento é apenas uma detecção de anomalia. Previsões e '
              'avaliações automáticas ainda não estão habilitadas.',
        ),
      EvaluationStatus.pending => (
          'Aguardando avaliação',
          appWarning,
          'O sistema verificará o comportamento do Bitcoin ao fim do '
              'horizonte definido.',
        ),
      EvaluationStatus.correct => (
          'Correta',
          appSuccess,
          'O preço se moveu na direção prevista acima da zona neutra.',
        ),
      EvaluationStatus.incorrect => (
          'Incorreta',
          appDanger,
          'O preço se moveu contra a direção prevista.',
        ),
      EvaluationStatus.inconclusive => (
          'Inconclusiva',
          appWarning,
          'A variação ficou dentro da zona neutra.',
        ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Chip(label, color),
        const SizedBox(height: 8),
        Text(
          text,
          style: const TextStyle(color: appTextSecondary, fontSize: 13),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.title});

  final Widget child;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: appBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 10),
          ],
          child,
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.value, required this.color, this.height = 6});

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: height,
        color: color,
        backgroundColor: appBorder,
      ),
    );
  }
}

class _IndicatorRow extends StatelessWidget {
  const _IndicatorRow({
    required this.label,
    required this.points,
    required this.max,
    required this.color,
  });

  final String label;
  final int points;
  final int max;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 13)),
              ),
              Text(
                '$points/$max pts',
                style: const TextStyle(color: appTextSecondary, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _Bar(value: points / max, color: color),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value, {this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: const TextStyle(color: appTextSecondary, fontSize: 13),
            ),
          ),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
