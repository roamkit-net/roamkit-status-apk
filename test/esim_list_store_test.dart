import 'package:flutter_test/flutter_test.dart';
import 'package:roamkit_status/storage/esim_list.dart';
import 'package:roamkit_status/storage/matching_id_store.dart';

const _id = 'TN2026060518450826EE68B1';
const _other = 'TN2026060518450826EE68B2';

EsimListBlob _fullList() {
  return EsimListBlob(
    activeMatchingId: 'TN0001',
    esims: [
      for (var i = 1; i <= maxSavedEsims; i++)
        EsimRecord(matchingId: 'TN${i.toString().padLeft(4, '0')}'),
    ],
  );
}

void main() {
  test(
    'legacy single-key migrates into the v1 blob then drops the old key',
    () async {
      final store = MemoryMatchingIdStore.raw(legacy: _id);
      final blob = await store.load();
      expect(blob.activeMatchingId, _id);
      expect(blob.esims.single.matchingId, _id);
      expect(await store.read(), _id);

      final again = MemoryMatchingIdStore.raw(
        blob: blob.toJson(),
        legacy: 'TNSHOULDNOTWIN',
      );
      final healed = await again.load();
      expect(healed.activeMatchingId, _id);
      expect(
        healed.esims.map((row) => row.matchingId),
        isNot(contains('TNSHOULDNOTWIN')),
      );
    },
  );

  test('constructor legacy value is readable as the active id', () async {
    final store = MemoryMatchingIdStore(_id);
    expect(await store.read(), _id);
    expect((await store.load()).esims.single.matchingId, _id);
  });

  test('corrupt JSON does not throw and opens an empty list', () async {
    final store = MemoryMatchingIdStore.raw(blob: '{not-json');
    expect(await store.read(), isNull);
    expect((await store.load()).isEmpty, isTrue);
  });

  test('orphan active id is inserted into esims', () async {
    final store = MemoryMatchingIdStore.raw(
      blob: '{"version":1,"active_matching_id":"$_id","esims":[]}',
    );
    final blob = await store.load();
    expect(blob.activeMatchingId, _id);
    expect(blob.esims.single.matchingId, _id);
  });

  test('inconsistent blob with a non-list esims self-heals', () async {
    final store = MemoryMatchingIdStore.raw(
      blob: '{"version":1,"active_matching_id":"$_id","esims":"interrupted"}',
    );
    final blob = await store.load();
    expect(blob.activeMatchingId, _id);
    expect(blob.esims.single.matchingId, _id);
  });

  test('invalid rows are dropped and first valid becomes active', () async {
    final store = MemoryMatchingIdStore.raw(
      blob:
          '{"version":1,"active_matching_id":"LPA:1\$x\$y","esims":['
          '{"matching_id":""},'
          '{"matching_id":"$_other","iccid":"8944","plan_title":"Asia"}'
          ']}',
    );
    final blob = await store.load();
    expect(blob.activeMatchingId, _other);
    expect(blob.esims.single.planTitle, 'Asia');
  });

  test('applyFetchSuccess is a no-op when the generation is stale', () async {
    final store = MemoryMatchingIdStore(_id);
    await store.load();
    final generation = store.generation;
    await store.select(_id);
    expect(store.generation, isNot(generation));

    final applied = await store.applyFetchSuccess(
      matchingId: _id,
      generation: generation,
      iccid: '8944STALE',
      planTitle: 'Stale',
    );
    expect(applied, isFalse);
    expect((await store.load()).esims.single.iccid, isNull);
  });

  test('stale 200 after delete does not resurrect the row', () async {
    final store = MemoryMatchingIdStore.raw(
      blob: const EsimListBlob(
        activeMatchingId: _id,
        esims: [
          EsimRecord(matchingId: _id, iccid: '111'),
          EsimRecord(matchingId: _other, iccid: '222'),
        ],
      ).toJson(),
    );
    final generation = store.generation;
    await store.delete(_id);
    expect(await store.read(), _other);

    final applied = await store.applyFetchSuccess(
      matchingId: _id,
      generation: generation,
      iccid: 'RESURRECT',
      planTitle: 'No',
    );
    expect(applied, isFalse);
    final blob = await store.load();
    expect(blob.esims.map((row) => row.matchingId), [_other]);
    expect(blob.activeMatchingId, _other);
  });

  test('duplicate on a full list upserts; 21st unique id is blocked', () async {
    final store = MemoryMatchingIdStore.raw(blob: _fullList().toJson());
    expect(await store.canAdd('TN0003'), isTrue);
    expect(await store.canAdd('TN0021'), isFalse);

    final upserted = await store.applyFetchSuccess(
      matchingId: 'TN0003',
      generation: store.generation,
      iccid: '8944DUP',
      planTitle: 'Refreshed',
    );
    expect(upserted, isTrue);
    final blob = await store.load();
    expect(blob.esims, hasLength(maxSavedEsims));
    expect(blob.activeMatchingId, 'TN0001');
    final row = blob.esims.firstWhere((item) => item.matchingId == 'TN0003');
    expect(row.iccid, '8944DUP');
    expect(row.planTitle, 'Refreshed');

    expect(
      () => blob.upsert(matchingId: 'TN0021'),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          esimListFullError,
        ),
      ),
    );
    expect(
      await store.applyFetchSuccess(
        matchingId: 'TN0021',
        generation: store.generation,
        iccid: 'nope',
      ),
      isFalse,
    );
    expect((await store.load()).esims, hasLength(maxSavedEsims));
  });

  test('partial 200 does not wipe last-good display cache', () async {
    final store = MemoryMatchingIdStore();
    expect(
      await store.applyFetchSuccess(
        matchingId: _id,
        generation: store.generation,
        iccid: '8944GOOD',
        planTitle: 'Europe 5GB',
      ),
      isTrue,
    );
    expect(
      await store.applyFetchSuccess(
        matchingId: _id,
        generation: store.generation,
        iccid: '  ',
        planTitle: null,
      ),
      isTrue,
    );
    final row = (await store.load()).esims.single;
    expect(row.iccid, '8944GOOD');
    expect(row.planTitle, 'Europe 5GB');
  });

  test('write refuses a raw LPA string', () async {
    final store = MemoryMatchingIdStore();
    expect(
      () => store.write('LPA:1\$consumer.e-sim.global\$$_id'),
      throwsArgumentError,
    );
    expect(await store.read(), isNull);
  });

  test('list labels never use the Matching ID', () {
    const empty = EsimRecord(matchingId: _id);
    expect(empty.listPrimaryLabel, esimListPlaceholder);
    expect(empty.listSecondaryLabel, isNull);
    expect(empty.listPrimaryLabel, isNot(_id));

    const cached = EsimRecord(
      matchingId: _id,
      iccid: '8944',
      planTitle: 'Europe 5GB',
    );
    expect(cached.listPrimaryLabel, '8944');
    expect(cached.listSecondaryLabel, 'Europe 5GB');
  });

  test('trimmed duplicate is treated as the same Matching ID', () {
    final blob = const EsimListBlob(
      activeMatchingId: _id,
      esims: [EsimRecord(matchingId: _id)],
    );
    expect(blob.canAdd('  $_id  '), isTrue);
    expect(blob.contains('  $_id  '), isTrue);
    final next = blob.upsert(matchingId: '  $_id  ', iccid: '1');
    expect(next.esims, hasLength(1));
  });
}
