import 'package:flutter_test/flutter_test.dart';
import 'package:roamkit_status/api/mock_public_status_client.dart';
import 'package:roamkit_status/api/public_status_errors.dart';

void main() {
  test('mock Matching ID returns a full snapshot', () async {
    final snapshot = await const MockPublicStatusClient().fetch(
      matchingId: '  $mockMatchingId  ',
    );
    expect(snapshot.esim.iccid, '89445012345678901234');
    expect(snapshot.packages, isNull);
    expect(snapshot.autoTopup.enabled, isTrue);
    expect(snapshot.coverage?.countries, isNotEmpty);
  });

  test('unknown Matching ID is not found', () async {
    expect(
      () => const MockPublicStatusClient().fetch(matchingId: 'TNUNKNOWN'),
      throwsA(isA<MatchingIdNotFoundException>()),
    );
  });
}
