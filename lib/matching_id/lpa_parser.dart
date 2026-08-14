import 'matching_id.dart';

/// Local GSMA Activation Code parser. Extracts Matching ID only.
///
/// `LPA:1$<SM-DP+>$<matching_id>[$optional…]`
///
/// Takes the **third** `$` segment (index 2), never the last.
String? parseMatchingIdFromQr(String raw) {
  final text = raw.trim();
  if (!text.startsWith('LPA:1\$')) {
    return null;
  }
  final parts = text.split('\$');
  if (parts.length < 3) {
    return null;
  }
  final smdp = parts[1];
  if (smdp.isEmpty) {
    return null;
  }
  return normalizeMatchingId(parts[2]);
}
