import '../utils/currency_formatter.dart';

extension DoubleExtensions on double {
  String toIndianCurrency() {
    return CurrencyFormatter.formatAmount(this);
  }

  String toIndianCurrencyShort() {
    return CurrencyFormatter.formatAmountShort(this);
  }
}
