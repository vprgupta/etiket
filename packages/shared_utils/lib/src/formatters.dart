import 'package:intl/intl.dart';

class RsFormatters {
  RsFormatters._();

  static final NumberFormat _nprWholeFormat = NumberFormat('#,##0');
  static final NumberFormat _decimalFormat = NumberFormat('#,##0.00');

  static String currency(num amount, {String currencyCode = 'NPR'}) {
    final code = currencyCode.toUpperCase();
    if (code == 'NPR') {
      final isWhole = amount % 1 == 0;
      return 'NPR ${isWhole ? _nprWholeFormat.format(amount) : _decimalFormat.format(amount)}';
    }
    final symbol = switch (code) {
      'USD' => '\$',
      'EUR' => '€',
      'GBP' => '£',
      'INR' => '₹',
      _ => '$code ',
    };
    return '$symbol${_decimalFormat.format(amount)}';
  }

  static String timeHm(DateTime dt) => DateFormat('HH:mm').format(dt.toLocal());

  static String dateShort(DateTime dt) =>
      DateFormat('EEE, MMM d').format(dt.toLocal());

  static String dateTimeShort(DateTime dt) =>
      DateFormat('MMM d, HH:mm').format(dt.toLocal());

  static String durationMinutes(int totalMinutes) {
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    if (hours == 0) return '${mins}m';
    if (mins == 0) return '${hours}h';
    return '${hours}h ${mins}m';
  }

  static String countdown(Duration d) {
    if (d.isNegative) return '00:00';
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }
}
