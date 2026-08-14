/// Cache snapshot from `POST /api/v1/public/esim/status/`.
class PublicEsimStatus {
  const PublicEsimStatus({
    required this.esim,
    required this.usage,
    required this.autoTopup,
    required this.plan,
    required this.packages,
    required this.coverage,
    required this.checkedAt,
  });

  final PublicEsim esim;
  final PublicUsage? usage;
  final PublicAutoTopup autoTopup;
  final PublicPlan? plan;
  final Object? packages;
  final PublicCoverage? coverage;
  final DateTime? checkedAt;

  factory PublicEsimStatus.fromJson(Map<String, dynamic> json) {
    final usageRaw = json['usage'];
    final planRaw = json['plan'];
    final coverageRaw = json['coverage'];
    return PublicEsimStatus(
      esim: PublicEsim.fromJson(
        Map<String, dynamic>.from(json['esim'] as Map? ?? const {}),
      ),
      usage: usageRaw is Map
          ? PublicUsage.fromJson(Map<String, dynamic>.from(usageRaw))
          : null,
      autoTopup: PublicAutoTopup.fromJson(
        Map<String, dynamic>.from(json['auto_topup'] as Map? ?? const {}),
      ),
      plan: planRaw is Map
          ? PublicPlan.fromJson(Map<String, dynamic>.from(planRaw))
          : null,
      packages: json['packages'],
      coverage: coverageRaw is Map
          ? PublicCoverage.fromJson(Map<String, dynamic>.from(coverageRaw))
          : null,
      checkedAt: parseApiDateTime(json['checked_at']),
    );
  }
}

class PublicEsim {
  const PublicEsim({required this.iccid, required this.status});

  final String iccid;
  final String status;

  factory PublicEsim.fromJson(Map<String, dynamic> json) {
    return PublicEsim(
      iccid: json['iccid'] as String? ?? '',
      status: json['status'] as String? ?? '',
    );
  }
}

class PublicUsage {
  const PublicUsage({
    required this.dataRemaining,
    required this.dataUsed,
    required this.expiresAt,
    required this.syncedAt,
    this.expiryMalformed = false,
  });

  final String? dataRemaining;
  final String? dataUsed;
  final DateTime? expiresAt;
  final DateTime? syncedAt;
  final bool expiryMalformed;

  factory PublicUsage.fromJson(Map<String, dynamic> json) {
    final expiresRaw = json['expires_at'];
    final parsed = parseApiDateTime(expiresRaw);
    return PublicUsage(
      dataRemaining: json['data_remaining'] as String?,
      dataUsed: json['data_used'] as String?,
      expiresAt: parsed,
      syncedAt: parseApiDateTime(json['synced_at']),
      expiryMalformed: expiresRaw != null && parsed == null,
    );
  }
}

class PublicAutoTopup {
  const PublicAutoTopup({required this.enabled});

  final bool enabled;

  factory PublicAutoTopup.fromJson(Map<String, dynamic> json) {
    return PublicAutoTopup(enabled: json['enabled'] == true);
  }
}

class PublicCoverageSummary {
  const PublicCoverageSummary({
    required this.available,
    required this.countryCount,
  });

  final bool available;
  final int countryCount;

  factory PublicCoverageSummary.fromJson(Map<String, dynamic> json) {
    return PublicCoverageSummary(
      available: json['available'] == true,
      countryCount: (json['country_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class PublicPlan {
  const PublicPlan({
    this.title,
    this.dataAllowance,
    this.validityDays,
    this.countryCode,
    this.coverageType,
    this.locationTitle,
    this.coverageSummary,
  });

  final String? title;
  final String? dataAllowance;
  final int? validityDays;
  final String? countryCode;
  final String? coverageType;
  final String? locationTitle;
  final PublicCoverageSummary? coverageSummary;

  factory PublicPlan.fromJson(Map<String, dynamic> json) {
    final summaryRaw = json['coverage_summary'];
    return PublicPlan(
      title: _asNullableString(json['title']),
      dataAllowance: _asNullableString(json['data_allowance']),
      validityDays: (json['validity_days'] as num?)?.toInt(),
      countryCode: _asNullableString(json['country_code']),
      coverageType: _asNullableString(json['coverage_type']),
      locationTitle: _asNullableString(json['location_title']),
      coverageSummary: summaryRaw is Map
          ? PublicCoverageSummary.fromJson(Map<String, dynamic>.from(summaryRaw))
          : null,
    );
  }
}

class PublicCoverageCountry {
  const PublicCoverageCountry({
    required this.countryCode,
    required this.countryName,
    required this.operators,
  });

  final String countryCode;
  final String? countryName;
  final List<String> operators;

  factory PublicCoverageCountry.fromJson(Map<String, dynamic> json) {
    final rawOps = json['operators'];
    return PublicCoverageCountry(
      countryCode: json['country_code'] as String? ?? '',
      countryName: _asNullableString(json['country_name']),
      operators: rawOps is List
          ? rawOps.whereType<String>().toList(growable: false)
          : const [],
    );
  }
}

class PublicCoverage {
  const PublicCoverage({required this.coverageType, required this.countries});

  final String? coverageType;
  final List<PublicCoverageCountry> countries;

  factory PublicCoverage.fromJson(Map<String, dynamic> json) {
    final raw = json['coverage'];
    return PublicCoverage(
      coverageType: _asNullableString(json['coverage_type']),
      countries: raw is List
          ? raw
                .whereType<Map>()
                .map(
                  (row) => PublicCoverageCountry.fromJson(
                    Map<String, dynamic>.from(row),
                  ),
                )
                .toList(growable: false)
          : const [],
    );
  }
}

String? _asNullableString(Object? raw) {
  if (raw is! String) {
    return null;
  }
  final trimmed = raw.trim();
  return trimmed.isEmpty ? null : trimmed;
}

DateTime? parseApiDateTime(Object? raw) {
  if (raw is! String) {
    return null;
  }
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return null;
  }
  return DateTime.tryParse(trimmed);
}
