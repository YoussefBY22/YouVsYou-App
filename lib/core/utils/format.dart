/// Money & number formatting (TND by default, 3 decimals in Tunisia but we show 2 max).
String money(num v, {String currency = 'TND', bool compact = false, bool sign = false}) {
  final neg = v < 0;
  final a = v.abs();
  String body;
  if (compact && a >= 1000) {
    body = '${(a / 1000).toStringAsFixed(a >= 10000 ? 0 : 1)}k';
  } else {
    final fixed = a == a.roundToDouble() ? a.toStringAsFixed(0) : a.toStringAsFixed(2);
    final parts = fixed.split('.');
    final intPart = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
    body = parts.length > 1 ? '$intPart.${parts[1]}' : intPart;
  }
  final sym = currencySymbol(currency);
  final s = neg ? '−' : (sign ? '+' : '');
  return sym.isEmpty ? '$s$body' : (currency == 'TND' ? '$s$body $sym' : '$s$sym$body');
}

String currencySymbol(String c) => switch (c) {
      'TND' => 'DT',
      'EUR' => '€',
      'USD' => r'$',
      'GBP' => '£',
      _ => c,
    };

String pct(num ratio) => '${(ratio * 100).round()}%';

double clamp01(num v) => v.isNaN ? 0 : v.clamp(0, 1).toDouble();
