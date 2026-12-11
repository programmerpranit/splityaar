/// Money helpers. Every amount in SplitYaar is an integer number of paise
/// (1 rupee = 100 paise), so sums never drift the way doubles do.
library;

/// Formats paise as an Indian-grouped rupee string, e.g. 4115000 -> "₹41,150".
/// Whole rupees drop the decimals; anything else shows two.
String formatPaise(int paise, {String symbol = '₹', bool showPlus = false}) {
  final negative = paise < 0;
  final abs = paise.abs();
  final rupees = abs ~/ 100;
  final rest = abs % 100;
  final grouped = _indianGrouping(rupees.toString());
  final decimals = rest == 0 ? '' : '.${rest.toString().padLeft(2, '0')}';
  final sign = negative ? '-' : (showPlus && paise > 0 ? '+' : '');
  return '$sign$symbol$grouped$decimals';
}

/// Plain amount with no symbol or grouping, for pasting into a UPI app.
/// 218000 -> "2180", 218050 -> "2180.50".
String plainAmount(int paise) {
  final rupees = paise ~/ 100;
  final rest = paise % 100;
  return rest == 0 ? '$rupees' : '$rupees.${rest.toString().padLeft(2, '0')}';
}

String _indianGrouping(String digits) {
  if (digits.length <= 3) return digits;
  final last3 = digits.substring(digits.length - 3);
  var head = digits.substring(0, digits.length - 3);
  final parts = <String>[];
  while (head.length > 2) {
    parts.insert(0, head.substring(head.length - 2));
    head = head.substring(0, head.length - 2);
  }
  if (head.isNotEmpty) parts.insert(0, head);
  return '${parts.join(',')},$last3';
}

/// Parses what a person types ("2,180", "2180.5", "₹ 99") into paise.
/// Returns null for anything that is not a positive amount with at most
/// two decimals.
int? parseToPaise(String input) {
  final cleaned = input.replaceAll(RegExp(r'[₹,\s]'), '');
  if (cleaned.isEmpty) return null;
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(cleaned);
  if (match == null) return null;
  final rupees = int.parse(match.group(1)!);
  final frac = (match.group(2) ?? '').padRight(2, '0');
  final paise = rupees * 100 + (frac.isEmpty ? 0 : int.parse(frac));
  return paise > 0 ? paise : null;
}

/// Splits [total] equally among [ids]. Leftover paise go one each to the
/// first ids, so the parts always add up to exactly [total].
Map<String, int> splitEqually(int total, List<String> ids) {
  if (ids.isEmpty) return {};
  final base = total ~/ ids.length;
  var leftover = total - base * ids.length;
  final out = <String, int>{};
  for (final id in ids) {
    out[id] = base + (leftover > 0 ? 1 : 0);
    if (leftover > 0) leftover--;
  }
  return out;
}

/// Splits [total] by integer weights (shares, or basis points for percent)
/// using the largest-remainder method, so parts add up to exactly [total].
Map<String, int> splitByWeights(int total, Map<String, int> weights) {
  final active = {
    for (final e in weights.entries)
      if (e.value > 0) e.key: e.value,
  };
  final sum = active.values.fold<int>(0, (a, b) => a + b);
  if (sum == 0) return {};
  final out = <String, int>{};
  final remainders = <String, int>{};
  var allocated = 0;
  for (final e in active.entries) {
    final exact = total * e.value;
    out[e.key] = exact ~/ sum;
    remainders[e.key] = exact % sum;
    allocated += out[e.key]!;
  }
  final order = remainders.keys.toList()
    ..sort((a, b) => remainders[b]!.compareTo(remainders[a]!));
  var left = total - allocated;
  for (final id in order) {
    if (left == 0) break;
    out[id] = out[id]! + 1;
    left--;
  }
  return out;
}

/// Converts a foreign amount to INR paise with a rate given as
/// "1 unit of foreign currency = [rate] rupees".
int convertToInrPaise(int foreignMinorUnits, double rate) =>
    (foreignMinorUnits * rate).round();

/// The text inside a UPI QR code, the same format shops print.
///
/// Scanning a QR in a UPI app still works for paying a person; it is only
/// app-to-app payment links that NPCI blocked. The payer's app shows the
/// payee's bank name before any money moves.
String upiQrPayload({
  required String upiId,
  required String name,
  required int amountPaise,
  String note = 'SplitYaar',
}) {
  final am = '${amountPaise ~/ 100}.${(amountPaise % 100).toString().padLeft(2, '0')}';
  final q = {
    'pa': upiId.trim(),
    'pn': name.trim(),
    'am': am,
    'cu': 'INR',
    'tn': note,
  };
  return 'upi://pay?${q.entries.map((e) => '${e.key}=${Uri.encodeComponent(e.value).replaceAll('%40', '@')}').join('&')}';
}
