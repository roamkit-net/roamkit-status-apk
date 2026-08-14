/// Fail-closed data-remaining parser. Pure Dart — never throws.
enum RemainingUsability { usable, unusable }

class RemainingParseResult {
  const RemainingParseResult({
    required this.usability,
    required this.display,
  });

  final RemainingUsability usability;
  final String? display;

  bool get isUsable => usability == RemainingUsability.usable;
}

final _quantityUnit = RegExp(
  r'^\s*([+-]?(?:\d+(?:\.\d+)?|\.\d+))\s*(MB|GB)\s*$',
  caseSensitive: false,
);

RemainingParseResult parseDataRemaining(String? raw) {
  if (raw == null) {
    return const RemainingParseResult(
      usability: RemainingUsability.unusable,
      display: null,
    );
  }
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return const RemainingParseResult(
      usability: RemainingUsability.unusable,
      display: null,
    );
  }

  if (trimmed.toLowerCase() == 'unlimited') {
    return const RemainingParseResult(
      usability: RemainingUsability.usable,
      display: 'Unlimited',
    );
  }

  final match = _quantityUnit.firstMatch(trimmed);
  if (match == null) {
    return RemainingParseResult(
      usability: RemainingUsability.unusable,
      display: trimmed,
    );
  }

  final amount = double.tryParse(match.group(1)!);
  if (amount == null || amount <= 0) {
    return RemainingParseResult(
      usability: RemainingUsability.unusable,
      display: trimmed,
    );
  }

  final unit = match.group(2)!.toUpperCase();
  return RemainingParseResult(
    usability: RemainingUsability.usable,
    display: '${_formatAmount(amount)} $unit',
  );
}

String _formatAmount(double amount) {
  if (amount == amount.roundToDouble()) {
    return amount.round().toString();
  }
  final fixed = amount.toStringAsFixed(2);
  return fixed.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}
