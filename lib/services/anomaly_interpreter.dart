import '../data/models/anomaly_event.dart';

/// Gera, a partir dos números REAIS gravados no evento, uma leitura curta em
/// português do que o detector viu. Não usa IA nem inventa causas: só descreve
/// os indicadores que pontuaram.
abstract final class AnomalyInterpreter {
  static String describe(AnomalyEvent event) {
    final d = event.details;
    final pts = event.indicators;

    String pt(num value, int digits) =>
        value.toStringAsFixed(digits).replaceAll('.', ',');

    final parts = <String>[];

    final ret = d['return_pct'];
    if (ret is num && ret.abs() >= 0.03) {
      parts.add(
        '${ret < 0 ? 'queda' : 'alta'} de ${pt(ret.abs(), 2)}% no candle '
        'de 5 min',
      );
    }

    final z = d['return_z'];
    if ((pts[AisIndicator.abnormalPrice] ?? 0) > 0 && z is num) {
      parts.add('movimento ${pt(z.abs(), 1)}x maior que o desvio habitual');
    }

    if ((pts[AisIndicator.highVolume] ?? 0) > 0 &&
        event.volumeRelative != null) {
      parts.add('volume ${pt(event.volumeRelative!, 1)}x a média');
    }

    if ((pts[AisIndicator.acceleration] ?? 0) > 0) {
      parts.add('movimento acelerando');
    }

    if ((pts[AisIndicator.supportBreak] ?? 0) > 0) {
      final side = d['break_side'];
      if (side == 1) {
        parts.add('rompimento da máxima das últimas 4 horas');
      } else if (side == -1) {
        parts.add('rompimento da mínima das últimas 4 horas');
      }
    }

    final tr = d['true_range_ratio'];
    if ((pts[AisIndicator.volatility] ?? 0) > 0 && tr is num) {
      parts.add('amplitude ${pt(tr, 1)}x a média');
    }

    if ((pts[AisIndicator.volumeDivergence] ?? 0) > 0) {
      parts.add('rompimento sem confirmação de volume');
    }

    final headline = switch (event.direction) {
      AnomalyDirection.up => 'Sinais de pressão compradora anormal',
      AnomalyDirection.down => 'Sinais de pressão vendedora anormal',
      AnomalyDirection.neutral => event.scoreVolatility > 0
          ? 'Volatilidade anormal, sem direção definida'
          : 'Sinais fracos, sem direção definida',
    };

    final buffer = StringBuffer(headline);
    if (parts.isNotEmpty) buffer.write(': ${parts.join(', ')}');
    buffer.write('.');

    if (d['contradictory'] == true) {
      buffer.write(' Sinais de alta e de baixa se anularam.');
    }

    final zone = d['rsi_zone'];
    if (event.rsi != null && (zone == 'oversold' || zone == 'overbought')) {
      buffer.write(
        ' RSI em ${pt(event.rsi!, 0)} '
        '(${zone == 'oversold' ? 'sobrevendido' : 'sobrecomprado'}).',
      );
    }
    return buffer.toString();
  }
}
