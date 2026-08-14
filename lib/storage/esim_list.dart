import 'dart:convert';

import '../matching_id/matching_id.dart';

const int maxSavedEsims = 20;
const int esimListBlobVersion = 1;
const String esimListPlaceholder = 'eSIM';
const String esimListFullError = 'esim_list_full';

class EsimRecord {
  const EsimRecord({required this.matchingId, this.iccid, this.planTitle});

  final String matchingId;
  final String? iccid;
  final String? planTitle;

  String get listPrimaryLabel {
    final value = (iccid ?? '').trim();
    return value.isEmpty ? esimListPlaceholder : value;
  }

  String? get listSecondaryLabel {
    final value = (planTitle ?? '').trim();
    return value.isEmpty ? null : value;
  }

  EsimRecord withDisplayCache({String? iccid, String? planTitle}) {
    return EsimRecord(
      matchingId: matchingId,
      iccid: preferNonEmptyDisplay(iccid, this.iccid),
      planTitle: preferNonEmptyDisplay(planTitle, this.planTitle),
    );
  }

  Map<String, Object?> toJson() {
    return {'matching_id': matchingId, 'iccid': iccid, 'plan_title': planTitle};
  }

  static EsimRecord? tryParse(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    final id = persistableMatchingId(raw['matching_id']);
    if (id == null) {
      return null;
    }
    return EsimRecord(
      matchingId: id,
      iccid: optionalTrimmed(raw['iccid']),
      planTitle: optionalTrimmed(raw['plan_title']),
    );
  }
}

class EsimListBlob {
  const EsimListBlob({this.activeMatchingId, this.esims = const []});

  final String? activeMatchingId;
  final List<EsimRecord> esims;

  static const EsimListBlob empty = EsimListBlob();

  bool get isEmpty => esims.isEmpty;

  bool contains(String matchingId) {
    final id = persistableMatchingId(matchingId);
    if (id == null) {
      return false;
    }
    return esims.any((row) => row.matchingId == id);
  }

  bool canAdd(String matchingId) {
    final id = persistableMatchingId(matchingId);
    if (id == null) {
      return false;
    }
    if (contains(id)) {
      return true;
    }
    return esims.length < maxSavedEsims;
  }

  String toJson() {
    return jsonEncode({
      'version': esimListBlobVersion,
      'active_matching_id': activeMatchingId,
      'esims': [for (final row in esims) row.toJson()],
    });
  }

  static EsimListBlob heal({String? rawJson, String? legacyActive}) {
    var parsed = empty;
    var usedExistingBlob = false;
    final trimmed = (rawJson ?? '').trim();
    if (trimmed.isNotEmpty) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map) {
          parsed = _fromMap(decoded);
          usedExistingBlob = true;
        }
      } catch (_) {
        parsed = empty;
      }
    }

    var rows = _dedupe(parsed.esims);
    final legacy = persistableMatchingId(legacyActive);
    var active = persistableMatchingId(parsed.activeMatchingId);
    if (!usedExistingBlob) {
      active ??= legacy;
    }

    if (active != null && !_has(rows, active)) {
      if (rows.length < maxSavedEsims) {
        rows = [...rows, EsimRecord(matchingId: active)];
      } else {
        active = rows.first.matchingId;
      }
    }

    if (!usedExistingBlob &&
        legacy != null &&
        !_has(rows, legacy) &&
        rows.length < maxSavedEsims) {
      rows = [...rows, EsimRecord(matchingId: legacy)];
      active ??= legacy;
    }

    if (rows.isEmpty) {
      return empty;
    }
    if (active == null || !_has(rows, active)) {
      active = rows.first.matchingId;
    }
    return EsimListBlob(
      activeMatchingId: active,
      esims: List<EsimRecord>.unmodifiable(rows),
    );
  }

  EsimListBlob upsert({
    required String matchingId,
    String? iccid,
    String? planTitle,
    bool setActive = true,
  }) {
    final id = persistableMatchingId(matchingId);
    if (id == null) {
      throw ArgumentError('Refusing to persist a non-Matching-ID value');
    }
    final next = [...esims];
    final index = next.indexWhere((row) => row.matchingId == id);
    if (index >= 0) {
      next[index] = next[index].withDisplayCache(
        iccid: iccid,
        planTitle: planTitle,
      );
    } else {
      if (next.length >= maxSavedEsims) {
        throw StateError(esimListFullError);
      }
      next.add(
        EsimRecord(
          matchingId: id,
          iccid: optionalTrimmed(iccid),
          planTitle: optionalTrimmed(planTitle),
        ),
      );
    }
    return EsimListBlob(
      activeMatchingId: setActive ? id : activeMatchingId,
      esims: List<EsimRecord>.unmodifiable(next),
    );
  }

  EsimListBlob select(String matchingId) {
    final id = persistableMatchingId(matchingId);
    if (id == null || !contains(id)) {
      return this;
    }
    return EsimListBlob(activeMatchingId: id, esims: esims);
  }

  EsimListBlob delete(String matchingId) {
    final id = persistableMatchingId(matchingId);
    if (id == null) {
      return this;
    }
    final next = [
      for (final row in esims)
        if (row.matchingId != id) row,
    ];
    if (next.isEmpty) {
      return empty;
    }
    var active = activeMatchingId;
    if (active == id) {
      active = next.first.matchingId;
    }
    return EsimListBlob(
      activeMatchingId: active,
      esims: List<EsimRecord>.unmodifiable(next),
    );
  }

  static bool _has(List<EsimRecord> rows, String matchingId) {
    return rows.any((row) => row.matchingId == matchingId);
  }

  static List<EsimRecord> _dedupe(List<EsimRecord> rows) {
    final seen = <String>{};
    final out = <EsimRecord>[];
    for (final row in rows) {
      if (!seen.add(row.matchingId)) {
        final index = out.indexWhere(
          (item) => item.matchingId == row.matchingId,
        );
        out[index] = out[index].withDisplayCache(
          iccid: row.iccid,
          planTitle: row.planTitle,
        );
        continue;
      }
      out.add(row);
    }
    return out;
  }

  static EsimListBlob _fromMap(Map<dynamic, dynamic> map) {
    final rawList = map['esims'];
    final rows = <EsimRecord>[];
    if (rawList is List) {
      for (final item in rawList) {
        final row = EsimRecord.tryParse(item);
        if (row != null) {
          rows.add(row);
        }
      }
    }
    return EsimListBlob(
      activeMatchingId: persistableMatchingId(map['active_matching_id']),
      esims: rows,
    );
  }
}

String? persistableMatchingId(Object? raw) {
  if (raw is! String) {
    return null;
  }
  final normalized = normalizeMatchingId(raw);
  if (normalized == null || normalized.contains('LPA:')) {
    return null;
  }
  return normalized;
}

String? optionalTrimmed(Object? raw) {
  if (raw is! String) {
    return null;
  }
  final trimmed = raw.trim();
  return trimmed.isEmpty ? null : trimmed;
}

String? preferNonEmptyDisplay(String? incoming, String? current) {
  final next = (incoming ?? '').trim();
  if (next.isEmpty) {
    return optionalTrimmed(current);
  }
  return next;
}
