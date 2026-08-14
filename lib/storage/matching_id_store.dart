import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../matching_id/matching_id.dart';

/// Encrypted on-device store for the active Matching ID only.
abstract class MatchingIdStore {
  Future<String?> read();
  Future<void> write(String matchingId);
  Future<void> clear();
}

class MemoryMatchingIdStore implements MatchingIdStore {
  MemoryMatchingIdStore([this._value]);

  String? _value;

  @override
  Future<String?> read() async => _value;

  @override
  Future<void> write(String matchingId) async {
    _value = _requireNormalized(matchingId);
  }

  @override
  Future<void> clear() async {
    _value = null;
  }
}

class SecureMatchingIdStore implements MatchingIdStore {
  SecureMatchingIdStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(
                encryptedSharedPreferences: true,
                resetOnError: true,
              ),
            );

  static const _key = 'active_matching_id';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() async {
    final raw = await _storage.read(key: _key);
    return normalizeMatchingId(raw);
  }

  @override
  Future<void> write(String matchingId) async {
    await _storage.write(key: _key, value: _requireNormalized(matchingId));
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _key);
  }
}

String _requireNormalized(String matchingId) {
  final normalized = normalizeMatchingId(matchingId);
  if (normalized == null || normalized.contains('LPA:')) {
    throw ArgumentError('Refusing to persist a non-Matching-ID value');
  }
  return normalized;
}
