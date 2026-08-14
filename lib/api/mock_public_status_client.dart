import '../matching_id/matching_id.dart';
import 'public_status.dart';
import 'public_status_client.dart';
import 'public_status_errors.dart';

/// Preview Matching ID for `--dart-define=ROAMKIT_STATUS_MOCK=true`.
const mockMatchingId = 'TN20260814STATUS01';

class MockPublicStatusClient implements PublicStatusClient {
  const MockPublicStatusClient();

  @override
  Future<PublicEsimStatus> fetch({required String matchingId}) async {
    final normalized = normalizeMatchingId(matchingId);
    if (normalized != mockMatchingId) {
      throw const MatchingIdNotFoundException();
    }
    return PublicEsimStatus(
      esim: const PublicEsim(iccid: '89445012345678901234', status: 'in_use'),
      usage: PublicUsage(
        dataRemaining: '1200 MB',
        dataUsed: '800 MB',
        expiresAt: DateTime.utc(2026, 9, 1),
        syncedAt: DateTime.utc(2026, 8, 14, 12),
      ),
      autoTopup: const PublicAutoTopup(enabled: true),
      plan: const PublicPlan(
        title: 'Europe 5GB',
        dataAllowance: '5 GB',
        validityDays: 30,
        countryCode: null,
        coverageType: 'regional',
        locationTitle: 'Europe',
        coverageSummary: PublicCoverageSummary(
          available: true,
          countryCount: 5,
        ),
      ),
      packages: null,
      coverage: const PublicCoverage(
        coverageType: 'regional',
        countries: [
          PublicCoverageCountry(
            countryCode: 'HR',
            countryName: 'Croatia',
            operators: ['A1', 'Telemach'],
          ),
          PublicCoverageCountry(
            countryCode: 'DE',
            countryName: 'Germany',
            operators: ['Telekom', 'Vodafone'],
          ),
          PublicCoverageCountry(
            countryCode: 'IT',
            countryName: 'Italy',
            operators: ['TIM'],
          ),
          PublicCoverageCountry(
            countryCode: 'FR',
            countryName: 'France',
            operators: ['Orange'],
          ),
          PublicCoverageCountry(
            countryCode: 'ES',
            countryName: 'Spain',
            operators: ['Movistar'],
          ),
        ],
      ),
      checkedAt: DateTime.utc(2026, 8, 14, 12, 5),
    );
  }
}
