import 'package:intl/intl.dart';

class CurrencyFormatter {
  static final NumberFormat _standardFormatter = NumberFormat('#,###', 'fr_FR');
  static final NumberFormat _compactFormatter = NumberFormat.compact(locale: 'en_US');

  /// Formats an integer amount to standard XAF format.
  /// Example: 5000000 -> "5 000 000 XAF"
  static String formatXAF(num? amount, {bool showSymbol = true}) {
    if (amount == null) return showSymbol ? '0 XAF' : '0';
    final formatted = _standardFormatter.format(amount.round());
    return showSymbol ? '$formatted XAF' : formatted;
  }

  /// Formats signed amount (e.g. +54 000 XAF or -12 500 XAF)
  static String formatSignedXAF(num? amount, {bool showSymbol = true}) {
    if (amount == null || amount == 0) return formatXAF(0, showSymbol: showSymbol);
    final sign = amount > 0 ? '+' : '';
    return '$sign${formatXAF(amount, showSymbol: showSymbol)}';
  }

  /// Compact format for charts or dense widgets (e.g., "5M XAF" or "250K XAF")
  static String formatCompactXAF(num? amount, {bool showSymbol = true}) {
    if (amount == null) return showSymbol ? '0 XAF' : '0';
    final formatted = _compactFormatter.format(amount);
    return showSymbol ? '$formatted XAF' : formatted;
  }

  /// Formats percentage (e.g., +2.45% or -1.12%)
  static String formatPercent(double? percent, {bool showSign = true}) {
    if (percent == null) return '0.00%';
    final sign = showSign && percent > 0 ? '+' : '';
    return '$sign${percent.toStringAsFixed(2)}%';
  }
}
