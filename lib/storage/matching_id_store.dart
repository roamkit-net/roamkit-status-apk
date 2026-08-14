import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'esim_list.dart';

/// Encrypted on-device store for the atomic v1 eSIM list (ADR 022).
abstract class MatchingIdStore {
  int get generation;

  void bumpGeneration();

  Future<String?> read();

  Future<EsimListBlob> load();

  Future<void> write(String matchingId);

  Future<bool> applyFetchSuccess({
    required String matchingId,
    required int generation,
    String? iccid,
    String? planTitle,
  });

  Future<void> select(String matchingId);

  Future<void> delete(String matchingId);

  Future<void> clear();

  Future<bool> canAdd(String matchingId);
}

abstract class _KeyedMatchingIdStore implements MatchingIdStore {
  int _generation = 0;

  @override
  int get generation => _generation;

  @override
  void bumpGeneration() {
    _generation += 1;
  }

  Future<String?> readBlob();

  Future<String?> readLegacy();

  Future<void> writeBlob(String json);

  Future<void> deleteLegacyKey();

  Future<EsimListBlob> _healAndPersist() async {
    final blob = EsimListBlob.heal(
      rawJson: await readBlob(),
      legacyActive: await readLegacy(),
    );
    await writeBlob(blob.toJson());
    if (await readLegacy() != null) {
      await deleteLegacyKey();
    }
    return blob;
  }

  @override
  Future<EsimListBlob> load() => _healAndPersist();

  @override
  Future<String?> read() async {
    return (await _healAndPersist()).activeMatchingId;
  }

  @override
  Future<void> write(String matchingId) async {
    final current = await _healAndPersist();
    await writeBlob(current.upsert(matchingId: matchingId).toJson());
  }

  @override
  Future<bool> applyFetchSuccess({
    required String matchingId,
    required int generation,
    String? iccid,
    String? planTitle,
  }) async {
    if (generation != _generation) {
      return false;
    }
    final current = await _healAndPersist();
    if (current.contains(matchingId)) {
      await writeBlob(
        current
            .upsert(
              matchingId: matchingId,
              iccid: iccid,
              planTitle: planTitle,
              setActive: false,
            )
            .toJson(),
      );
      return true;
    }
    if (!current.canAdd(matchingId)) {
      return false;
    }
    await writeBlob(
      current
          .upsert(matchingId: matchingId, iccid: iccid, planTitle: planTitle)
          .toJson(),
    );
    return true;
  }

  @override
  Future<void> select(String matchingId) async {
    bumpGeneration();
    final current = await _healAndPersist();
    await writeBlob(current.select(matchingId).toJson());
  }

  @override
  Future<void> delete(String matchingId) async {
    bumpGeneration();
    final current = await _healAndPersist();
    await writeBlob(current.delete(matchingId).toJson());
  }

  @override
  Future<void> clear() async {
    bumpGeneration();
    await writeBlob(EsimListBlob.empty.toJson());
    if (await readLegacy() != null) {
      await deleteLegacyKey();
    }
  }

  @override
  Future<bool> canAdd(String matchingId) async {
    return (await _healAndPersist()).canAdd(matchingId);
  }
}

class MemoryMatchingIdStore extends _KeyedMatchingIdStore {
  MemoryMatchingIdStore([String? legacyActive]) : _legacy = legacyActive;

  MemoryMatchingIdStore.raw({String? blob, String? legacy})
    : _blob = blob,
      _legacy = legacy;

  String? _blob;
  String? _legacy;

  @override
  Future<String?> readBlob() async => _blob;

  @override
  Future<String?> readLegacy() async => _legacy;

  @override
  Future<void> writeBlob(String json) async {
    _blob = json;
  }

  @override
  Future<void> deleteLegacyKey() async {
    _legacy = null;
  }
}

class SecureMatchingIdStore extends _KeyedMatchingIdStore {
  SecureMatchingIdStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(
              encryptedSharedPreferences: true,
              resetOnError: true,
            ),
          );

  static const blobKey = 'esims_v1';
  static const legacyKey = 'active_matching_id';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readBlob() => _storage.read(key: blobKey);

  @override
  Future<String?> readLegacy() => _storage.read(key: legacyKey);

  @override
  Future<void> writeBlob(String json) {
    return _storage.write(key: blobKey, value: json);
  }

  @override
  Future<void> deleteLegacyKey() => _storage.delete(key: legacyKey);
}
