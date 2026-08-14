class ExpiryCountdown {
  const ExpiryCountdown({
    required this.dateLine,
    required this.remainingLine,
    required this.isExpired,
    required this.isToday,
    required this.startsOnFirstUse,
  });

  final String dateLine;
  final String remainingLine;
  final bool isExpired;
  final bool isToday;
  final bool startsOnFirstUse;
}

ExpiryCountdown buildExpiryCountdown({
  required DateTime? expiresAt,
  required DateTime now,
  required bool notYetInUse,
}) {
  if (expiresAt == null) {
    if (notYetInUse) {
      return const ExpiryCountdown(
        dateLine: '—',
        remainingLine: 'Starts on first use',
        isExpired: false,
        isToday: false,
        startsOnFirstUse: true,
      );
    }
    return const ExpiryCountdown(
      dateLine: '—',
      remainingLine: '—',
      isExpired: false,
      isToday: false,
      startsOnFirstUse: false,
    );
  }

  final dateLine = formatExpiresDisplay(expiresAt);
  final delta = expiresAt.difference(now);

  if (delta.isNegative || delta == Duration.zero) {
    final elapsed = now.difference(expiresAt);
    return ExpiryCountdown(
      dateLine: dateLine,
      remainingLine: _expiredLine(elapsed),
      isExpired: true,
      isToday: false,
      startsOnFirstUse: false,
    );
  }

  if (delta <= const Duration(hours: 24)) {
    return ExpiryCountdown(
      dateLine: dateLine,
      remainingLine: 'Expires today',
      isExpired: false,
      isToday: true,
      startsOnFirstUse: false,
    );
  }

  final days = delta.inDays;
  return ExpiryCountdown(
    dateLine: dateLine,
    remainingLine: days == 1 ? '1 day remaining' : '$days days remaining',
    isExpired: false,
    isToday: false,
    startsOnFirstUse: false,
  );
}

bool esimNotYetInUse(String? esimStatus) {
  final key = (esimStatus ?? '').trim().toLowerCase();
  return key != 'in_use' && key != 'expired' && key != 'exhausted';
}

String formatExpiresDisplay(DateTime? expiresAt) {
  if (expiresAt == null) {
    return '—';
  }
  const months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final local = expiresAt.toLocal();
  return '${local.day} ${months[local.month - 1]} ${local.year}';
}

String formatUpdatedCaption(DateTime? checkedAt) {
  if (checkedAt == null) {
    return 'Updated —';
  }
  final local = checkedAt.toLocal();
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  return 'Updated $hh:$mm';
}

String _expiredLine(Duration elapsed) {
  if (elapsed <= const Duration(hours: 24)) {
    return 'Expired today';
  }
  final days = elapsed.inDays;
  if (days <= 1) {
    return 'Expired 1 day ago';
  }
  return 'Expired $days days ago';
}
