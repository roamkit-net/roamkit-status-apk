enum UsageBarKind { metered, unlimited, unavailable }

class UsageBarView {
  const UsageBarView._({
    required this.kind,
    this.remainingMb,
    this.usedMb,
    this.totalMb,
    this.remainingPercent,
  });

  const UsageBarView.unlimited() : this._(kind: UsageBarKind.unlimited);

  const UsageBarView.unavailable() : this._(kind: UsageBarKind.unavailable);

  const UsageBarView.metered({
    required double remainingMb,
    required double usedMb,
    required double totalMb,
    required int remainingPercent,
  }) : this._(
          kind: UsageBarKind.metered,
          remainingMb: remainingMb,
          usedMb: usedMb,
          totalMb: totalMb,
          remainingPercent: remainingPercent,
        );

  final UsageBarKind kind;
  final double? remainingMb;
  final double? usedMb;
  final double? totalMb;
  final int? remainingPercent;

  bool get isLowRemaining =>
      kind == UsageBarKind.metered &&
      remainingPercent != null &&
      remainingPercent! < 10;
}

final _quantityUnit = RegExp(
  r'^\s*([+-]?(?:\d+(?:\.\d+)?|\.\d+))\s*(MB|GB)\s*$',
  caseSensitive: false,
);

UsageBarView buildUsageBarView({
  required String? dataRemaining,
  required String? dataUsed,
}) {
  if (_isUnlimited(dataRemaining)) {
    return const UsageBarView.unlimited();
  }

  final remainingMb = parseQuantityToMb(dataRemaining);
  final usedMb = parseQuantityToMb(dataUsed);
  if (remainingMb == null || usedMb == null) {
    return const UsageBarView.unavailable();
  }

  final totalMb = remainingMb + usedMb;
  if (totalMb <= 0) {
    return const UsageBarView.unavailable();
  }

  final remainingPercent = ((remainingMb / totalMb) * 100).round();
  return UsageBarView.metered(
    remainingMb: remainingMb,
    usedMb: usedMb,
    totalMb: totalMb,
    remainingPercent: remainingPercent,
  );
}

double? parseQuantityToMb(String? raw) {
  if (raw == null) {
    return null;
  }
  final trimmed = raw.trim();
  if (trimmed.isEmpty || trimmed.toLowerCase() == 'unlimited') {
    return null;
  }
  final match = _quantityUnit.firstMatch(trimmed);
  if (match == null) {
    return null;
  }
  final amount = double.tryParse(match.group(1)!);
  if (amount == null || amount < 0) {
    return null;
  }
  if (match.group(2)!.toUpperCase() == 'GB') {
    return amount * 1024;
  }
  return amount;
}

bool _isUnlimited(String? raw) {
  return raw != null && raw.trim().toLowerCase() == 'unlimited';
}

String formatDataMb(double mb) {
  if (!mb.isFinite) {
    return '—';
  }
  if (mb.abs() >= 1024) {
    return '${_formatAmount(mb / 1024)} GB';
  }
  return '${mb.round()} MB';
}

String usageUsedCaption(UsageBarView bar) {
  if (bar.kind != UsageBarKind.metered || bar.usedMb == null) {
    return '';
  }
  return '${formatDataMb(bar.usedMb!)} used';
}

String _formatAmount(double amount) {
  if (amount == amount.roundToDouble()) {
    return amount.round().toString();
  }
  final fixed = amount.toStringAsFixed(2);
  return fixed.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}
