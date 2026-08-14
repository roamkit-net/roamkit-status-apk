import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:roamkit_status/api/public_status_client.dart';
import 'package:roamkit_status/api/public_status_errors.dart';

void main() {
  const matchingId = 'TN2026060518450826EE68B1';

  test('POST body contains only matching_id', () async {
    Map<String, dynamic>? body;
    final client = HttpPublicStatusClient(
      apiBaseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/public/esim/status/');
        body = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'esim': {'iccid': '89445012345678901234', 'status': 'in_use'},
            'usage': null,
            'auto_topup': {'enabled': false},
            'plan': null,
            'packages': null,
            'coverage': null,
            'checked_at': '2026-08-14T12:00:00Z',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final snapshot = await client.fetch(matchingId: '  $matchingId  ');
    expect(body, {'matching_id': matchingId});
    expect(snapshot.packages, isNull);
    expect(snapshot.usage, isNull);
    expect(snapshot.esim.iccid, '89445012345678901234');
  });

  test('404 maps to Matching ID not found without echoing the id', () async {
    final client = HttpPublicStatusClient(
      apiBaseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        return http.Response(
          jsonEncode({
            'detail': 'Matching ID not found.',
            'code': 'matching_id_not_found',
          }),
          404,
        );
      }),
    );

    try {
      await client.fetch(matchingId: matchingId);
      fail('expected MatchingIdNotFoundException');
    } on MatchingIdNotFoundException catch (error) {
      expect(error.message, 'Matching ID not found.');
      expect(error.message.contains(matchingId), isFalse);
    }
  });

  test('empty matching id is a not-found without a network call', () async {
    var called = false;
    final client = HttpPublicStatusClient(
      apiBaseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        called = true;
        return http.Response('nope', 500);
      }),
    );
    expect(
      () => client.fetch(matchingId: '   '),
      throwsA(isA<MatchingIdNotFoundException>()),
    );
    expect(called, isFalse);
  });
}
