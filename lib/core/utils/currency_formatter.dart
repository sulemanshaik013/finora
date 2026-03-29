import 'package:intl/intl.dart';

class CurrencyFormatter {
  static final _indianFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final _compactFormat = NumberFormat.compact(locale: 'en_IN');

  static String formatAmount(double amount) {
    return _indianFormat.format(amount);
  }

  static String formatAmountShort(double amount) {
    if (amount >= 10000000) {
      return '₹${(amount / 10000000).toStringAsFixed(1)}Cr';
    } else if (amount >= 100000) {
      return '₹${(amount / 100000).toStringAsFixed(1)}L';
    } else if (amount >= 1000) {
      return '₹${(amount / 1000).toStringAsFixed(1)}k';
    }
    return formatAmount(amount);
  }

  static String formatAmountCompact(double amount) {
    return '₹${_compactFormat.format(amount)}';
  }
}
