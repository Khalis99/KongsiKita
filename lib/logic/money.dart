/// Formats sen as "RM1,234.50". Negative values get a leading minus.
String formatRM(int sen, {bool showSign = false}) {
  final negative = sen < 0;
  final abs = sen.abs();
  final ringgit = abs ~/ 100;
  final cents = (abs % 100).toString().padLeft(2, '0');
  final digits = ringgit.toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
    buf.write(digits[i]);
  }
  final sign = negative ? '−' : (showSign && sen > 0 ? '+' : '');
  return '${sign}RM$buf.$cents';
}

/// Parses user input such as "12", "12.5", "RM 1,200.50" into sen.
/// Returns null if the text is not a valid non-negative amount.
int? parseRM(String input) {
  var t = input.trim().toUpperCase().replaceAll('RM', '').replaceAll(',', '').trim();
  if (t.isEmpty) return null;
  final match = RegExp(r'^(\d+)(?:\.(\d{0,2}))?$').firstMatch(t);
  if (match == null) return null;
  final ringgit = int.parse(match.group(1)!);
  final centsText = (match.group(2) ?? '').padRight(2, '0');
  return ringgit * 100 + int.parse(centsText);
}
