abstract final class CurrencyFormatter {
  static String formatRupiah(int amount, {bool withSign = false}) {
    final isNegative = amount < 0;
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write('.');
      }
    }
    final prefix = isNegative
        ? '-Rp '
        : (withSign && amount > 0 ? '+Rp ' : 'Rp ');
    return '$prefix${buffer.toString()}';
  }
}
