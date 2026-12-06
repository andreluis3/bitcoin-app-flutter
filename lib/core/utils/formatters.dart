import 'dart:math' as math;

import 'package:intl/intl.dart';

import '../../data/models/bitcoin_price.dart';

// ============================================================
// FORMATAÇÃO DE PREÇOS
// ============================================================

String formatPrice(
  double price, {
  required MarketCurrency currency,
}) {
  final currencySymbol = currency == MarketCurrency.usd ? '\$' : 'R\$';

  final format = NumberFormat.currency(
    locale: 'en_US',
    symbol: currencySymbol,
    decimalDigits: 2,
  );

  return format.format(price);
}

// ============================================================
// FORMATAÇÃO DE PORCENTAGEM
// ============================================================

String formatPercent(double value) {
  final sign = value >= 0 ? '+' : '';
  return '$sign${value.toStringAsFixed(2)}%';
}

// ============================================================
// FORMATAÇÃO DE VOLUME
// ============================================================

String formatCompactVolume(double value) {
  if (value >= 1e9) {
    return '${(value / 1e9).toStringAsFixed(2)}B';
  }

  if (value >= 1e6) {
    return '${(value / 1e6).toStringAsFixed(2)}M';
  }

  if (value >= 1e3) {
    return '${(value / 1e3).toStringAsFixed(2)}K';
  }

  return value.toStringAsFixed(0);
}

// ============================================================
// FORMATAÇÃO DE DATA E HORA
// ============================================================

/// Exemplo: 30/11/2026
String formatDateNumeric(DateTime dateTime) {
  return DateFormat('dd/MM/yyyy').format(dateTime);
}

/// Exemplo: 30/11 14:30
String formatDateTime(DateTime dateTime) {
  return DateFormat('dd/MM HH:mm').format(dateTime);
}

/// Exemplo: 30/11
String formatDayMonth(DateTime dateTime) {
  return DateFormat('dd/MM').format(dateTime);
}

/// Exemplo: 30 nov.
String formatDayMonthShort(DateTime dateTime) {
  return DateFormat('dd MMM', 'pt_BR').format(dateTime);
}

/// Exemplo: 30/11/2026 às 14:30
String formatFullDateTime(DateTime dateTime) {
  return DateFormat("dd/MM/yyyy 'às' HH:mm").format(dateTime);
}

/// Exemplo: segunda-feira, 30 de novembro de 2026
String formatFullDate(DateTime dateTime) {
  return DateFormat(
    "EEEE, d 'de' MMMM 'de' y",
    'pt_BR',
  ).format(dateTime);
}

/// Exemplo: 14:30
String formatTime(DateTime dateTime) {
  return DateFormat('HH:mm').format(dateTime);
}

// ============================================================
// FORMATAÇÃO DE MOEDA
// ============================================================

String formatMarketLabel(MarketCurrency currency) {
  switch (currency) {
    case MarketCurrency.usd:
      return 'USD';

    case MarketCurrency.brl:
      return 'BRL';
  }
}

String formatAmount(double value) {
  return NumberFormat.decimalPattern().format(value);
}

// ============================================================
// UTILITÁRIOS MATEMÁTICOS
// ============================================================

double clampDouble(double value, double min, double max) {
  return math.min(math.max(value, min), max);
}