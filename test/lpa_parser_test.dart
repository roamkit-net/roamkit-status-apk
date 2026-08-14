import 'package:flutter_test/flutter_test.dart';
import 'package:roamkit_status/matching_id/lpa_parser.dart';
import 'package:roamkit_status/matching_id/matching_id.dart';
import 'package:roamkit_status/storage/matching_id_store.dart';

void main() {
  const matchingId = 'TN2026060518450826EE68B1';
  const host = 'consumer.e-sim.global';

  test('valid LPA QR yields the third segment', () {
    expect(
      parseMatchingIdFromQr('LPA:1\$$host\$$matchingId'),
      matchingId,
    );
  });

  test('leading and trailing whitespace is trimmed', () {
    expect(
      parseMatchingIdFromQr('  LPA:1\$$host\$$matchingId  \n'),
      matchingId,
    );
  });

  test('extra \$ segment still uses the third segment', () {
    expect(
      parseMatchingIdFromQr('LPA:1\$$host\$$matchingId\$CONFIRM'),
      matchingId,
    );
  });

  test('wrong prefix is rejected', () {
    expect(parseMatchingIdFromQr('LPA:2\$$host\$$matchingId'), isNull);
    expect(parseMatchingIdFromQr('lpa:1\$$host\$$matchingId'), isNull);
  });

  test('missing matching id including LPA:1\$host\$ is rejected', () {
    expect(parseMatchingIdFromQr('LPA:1\$$host\$'), isNull);
  });

  test('empty SM-DP+ is rejected', () {
    expect(parseMatchingIdFromQr('LPA:1\$\$$matchingId'), isNull);
  });

  test('matching id longer than 128 is rejected', () {
    final tooLong = 'T' * 129;
    expect(parseMatchingIdFromQr('LPA:1\$$host\$$tooLong'), isNull);
  });

  test('ordinary URL or text QR is rejected', () {
    expect(parseMatchingIdFromQr('https://example.com/qr'), isNull);
    expect(parseMatchingIdFromQr(matchingId), isNull);
  });

  test('successful parse never stores the full LPA', () async {
    final store = MemoryMatchingIdStore();
    final parsed = parseMatchingIdFromQr('LPA:1\$$host\$$matchingId\$extra');
    expect(parsed, matchingId);
    await store.write(parsed!);
    final stored = await store.read();
    expect(stored, matchingId);
    expect(stored!.contains('LPA:'), isFalse);
    expect(stored.contains(host), isFalse);
  });

  test('store refuses a raw LPA string', () async {
    final store = MemoryMatchingIdStore();
    expect(
      () => store.write('LPA:1\$$host\$$matchingId'),
      throwsArgumentError,
    );
    expect(await store.read(), isNull);
  });

  test('manual validator matches QR third-segment rules', () {
    expect(normalizeMatchingId('  $matchingId  '), matchingId);
    expect(normalizeMatchingId(''), isNull);
    expect(normalizeMatchingId('T' * 129), isNull);
  });

  test('redaction never returns the full Matching ID', () {
    final redacted = redactMatchingId(matchingId);
    expect(redacted, isNot(matchingId));
    expect(redacted.contains('••••'), isTrue);
  });
}
