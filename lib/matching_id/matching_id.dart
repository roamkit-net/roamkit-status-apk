/// Matching ID validation shared by manual entry and QR parse (ADR 022).
const int maxMatchingIdLength = 128;

/// Trim and accept only a non-empty value of length ≤ 128.
String? normalizeMatchingId(String? raw) {
  final trimmed = (raw ?? '').trim();
  if (trimmed.isEmpty || trimmed.length > maxMatchingIdLength) {
    return null;
  }
  return trimmed;
}

/// Redact for diagnostics. Never log the full value.
String redactMatchingId(String? raw) {
  final trimmed = (raw ?? '').trim();
  if (trimmed.length < 4) {
    return '••••';
  }
  return '${trimmed.substring(0, 2)}••••${trimmed.substring(trimmed.length - 2)}';
}
