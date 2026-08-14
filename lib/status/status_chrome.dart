import '../api/public_status.dart';
import 'remaining_parser.dart';

enum StatusKind { active, inactive, expired, unavailable }

class StatusChrome {
  const StatusChrome({
    required this.kind,
    required this.glyph,
    required this.label,
    required this.semantics,
    this.secondary,
  });

  final StatusKind kind;
  final String glyph;
  final String label;
  final String semantics;
  final String? secondary;

  String get badge => '$glyph $label';
}

const _aliveStatuses = {'activated', 'in_use'};

StatusChrome evaluateStatusChrome(
  PublicEsimStatus status, {
  required DateTime now,
}) {
  if (status.usage?.expiryMalformed == true) {
    return const StatusChrome(
      kind: StatusKind.unavailable,
      glyph: '↻',
      label: 'UNAVAILABLE',
      secondary: 'Status is temporarily unavailable',
      semantics: 'Status: Unavailable',
    );
  }

  final remaining = parseDataRemaining(status.usage?.dataRemaining);
  final expiresAt = status.usage?.expiresAt;
  final expired = expiresAt != null && !expiresAt.isAfter(now);
  final statusKey = status.esim.status.trim().toLowerCase();

  if (expired) {
    return const StatusChrome(
      kind: StatusKind.expired,
      glyph: '!',
      label: 'EXPIRED',
      secondary: 'Data package expired',
      semantics: 'Status: Expired',
    );
  }
  if (status.usage == null || !remaining.isUsable) {
    return const StatusChrome(
      kind: StatusKind.inactive,
      glyph: '○',
      label: 'INACTIVE',
      secondary: 'No active data package',
      semantics: 'Status: Inactive',
    );
  }
  if (_aliveStatuses.contains(statusKey) || statusKey == 'expired') {
    return const StatusChrome(
      kind: StatusKind.active,
      glyph: '✓',
      label: 'ACTIVE',
      semantics: 'Status: Active',
    );
  }
  if (statusKey == 'exhausted') {
    return const StatusChrome(
      kind: StatusKind.inactive,
      glyph: '○',
      label: 'INACTIVE',
      secondary: 'No active data package',
      semantics: 'Status: Inactive',
    );
  }
  return const StatusChrome(
    kind: StatusKind.inactive,
    glyph: '○',
    label: 'INACTIVE',
    secondary: 'No active data package',
    semantics: 'Status: Inactive',
  );
}

String? formatPlanSubtitle({
  String? dataAllowance,
  int? validityDays,
}) {
  final parts = <String>[];
  final allowance = (dataAllowance ?? '').trim();
  if (allowance.isNotEmpty) {
    parts.add(allowance);
  }
  if (validityDays != null && validityDays > 0) {
    parts.add(validityDays == 1 ? '1 day' : '$validityDays days');
  }
  if (parts.isEmpty) {
    return null;
  }
  return parts.join(' · ');
}
