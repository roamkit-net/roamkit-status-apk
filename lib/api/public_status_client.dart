import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../matching_id/matching_id.dart';
import 'public_status.dart';
import 'public_status_errors.dart';

/// POST /api/v1/public/esim/status/ — Matching ID only.
abstract class PublicStatusClient {
  Future<PublicEsimStatus> fetch({required String matchingId});
}

class HttpPublicStatusClient implements PublicStatusClient {
  HttpPublicStatusClient({
    http.Client? httpClient,
    String? apiBaseUrl,
  }) : _http = httpClient ?? http.Client(),
       _apiBaseUrl = apiBaseUrl ?? AppConfig.apiBaseUrl;

  final http.Client _http;
  final String _apiBaseUrl;

  Uri get _uri {
    final base = _apiBaseUrl.endsWith('/')
        ? _apiBaseUrl.substring(0, _apiBaseUrl.length - 1)
        : _apiBaseUrl;
    return Uri.parse('$base/api/v1/public/esim/status/');
  }

  @override
  Future<PublicEsimStatus> fetch({required String matchingId}) async {
    final normalized = normalizeMatchingId(matchingId);
    if (normalized == null) {
      throw const MatchingIdNotFoundException();
    }

    final http.Response response;
    try {
      response = await _http.post(
        _uri,
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'matching_id': normalized}),
      );
    } on SocketException {
      throw const NetworkException();
    } on http.ClientException {
      throw const NetworkException();
    }

    return _decode(response);
  }

  PublicEsimStatus _decode(http.Response response) {
    final code = response.statusCode;
    if (code == 200) {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) {
        throw const UnexpectedStatusException();
      }
      return PublicEsimStatus.fromJson(Map<String, dynamic>.from(decoded));
    }
    if (code == 404) {
      throw const MatchingIdNotFoundException();
    }
    if (code == 400) {
      throw const InvalidRequestException();
    }
    if (code == 429) {
      throw const RateLimitedException();
    }
    throw const UnexpectedStatusException();
  }
}
