import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roamkit_status/api/public_status.dart';
import 'package:roamkit_status/api/public_status_client.dart';
import 'package:roamkit_status/api/public_status_errors.dart';
import 'package:roamkit_status/main.dart';
import 'package:roamkit_status/storage/esim_list.dart';
import 'package:roamkit_status/storage/matching_id_store.dart';
import 'package:roamkit_status/ui/esim_list_page.dart';
import 'package:roamkit_status/ui/status_page.dart';

const _typedId = 'TNINVALID01';
const _savedId = 'TN2026060518450826EE68B1';
const _otherId = 'TN2026060518450826EE68B2';
const _fullIccid = '89445012345678901234';
const _otherIccid = '89445012345678905678';

class _ScriptedClient implements PublicStatusClient {
  _ScriptedClient(this._results);

  final List<Object> _results;
  int _index = 0;

  @override
  Future<PublicEsimStatus> fetch({required String matchingId}) async {
    final result = _results[_index.clamp(0, _results.length - 1)];
    _index += 1;
    if (result is PublicStatusException) {
      throw result;
    }
    return result as PublicEsimStatus;
  }
}

class _GatedClient implements PublicStatusClient {
  final Map<String, Completer<PublicEsimStatus>> gates = {};

  @override
  Future<PublicEsimStatus> fetch({required String matchingId}) {
    return gates
        .putIfAbsent(matchingId, Completer<PublicEsimStatus>.new)
        .future;
  }
}

PublicEsimStatus _ok({String iccid = _fullIccid, String title = 'Europe 5GB'}) {
  return PublicEsimStatus(
    esim: PublicEsim(iccid: iccid, status: 'in_use'),
    usage: PublicUsage(
      dataRemaining: '1200 MB',
      dataUsed: '800 MB',
      expiresAt: DateTime.utc(2026, 9, 1),
      syncedAt: DateTime.utc(2026, 8, 14, 12),
    ),
    autoTopup: const PublicAutoTopup(enabled: true),
    plan: PublicPlan(title: title),
    packages: null,
    coverage: null,
    checkedAt: DateTime.utc(2026, 8, 14, 12, 5),
  );
}

MemoryMatchingIdStore _twoEsims() {
  return MemoryMatchingIdStore.raw(
    blob: const EsimListBlob(
      activeMatchingId: _savedId,
      esims: [
        EsimRecord(
          matchingId: _savedId,
          iccid: _fullIccid,
          planTitle: 'Europe 5GB',
        ),
        EsimRecord(
          matchingId: _otherId,
          iccid: _otherIccid,
          planTitle: 'Asia 3GB',
        ),
      ],
    ).toJson(),
  );
}

void main() {
  testWidgets('not-found CTA returns to entry with the typed id', (
    tester,
  ) async {
    final store = MemoryMatchingIdStore();
    await tester.pumpWidget(
      RoamKitStatusApp(
        store: store,
        client: _ScriptedClient(const [MatchingIdNotFoundException()]),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), _typedId);
    await tester.tap(find.text('Nastavi'));
    await tester.pumpAndSettle();

    expect(find.text('Matching ID not found.'), findsOneWidget);
    expect(find.text(enterDifferentMatchingIdLabel), findsOneWidget);
    expect(await store.read(), isNull);

    await tester.tap(find.text(enterDifferentMatchingIdLabel));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      _typedId,
    );
    expect(find.text('Nastavi'), findsOneWidget);
    expect(await store.read(), isNull);
  });

  testWidgets('delete last eSIM opens empty entry and back stays there', (
    tester,
  ) async {
    final store = MemoryMatchingIdStore(_savedId);
    await tester.pumpWidget(
      RoamKitStatusApp(store: store, client: _ScriptedClient([_ok()])),
    );
    await tester.pumpAndSettle();
    expect(find.text('Europe 5GB'), findsOneWidget);
    expect(find.text(_fullIccid), findsOneWidget);

    await tester.tap(find.byTooltip(esimListTitle));
    await tester.pumpAndSettle();
    expect(find.text(esimListTitle), findsWidgets);
    expect(find.text(_savedId), findsNothing);

    await tester.tap(find.byTooltip(esimListDeleteTooltip));
    await tester.pumpAndSettle();
    await tester.tap(find.text(deleteEsimConfirmLabel));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      isEmpty,
    );
    expect(await store.read(), isNull);
    expect(
      tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
      isFalse,
    );
    expect(find.text('Europe 5GB'), findsNothing);
  });

  testWidgets('list never shows the full Matching ID', (tester) async {
    final store = _twoEsims();
    await tester.pumpWidget(
      RoamKitStatusApp(
        store: store,
        client: _ScriptedClient([
          _ok(),
          _ok(iccid: _otherIccid, title: 'Asia 3GB'),
        ]),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(esimListTitle));
    await tester.pumpAndSettle();

    expect(find.text(_savedId), findsNothing);
    expect(find.text(_otherId), findsNothing);
    expect(find.text(_fullIccid), findsOneWidget);
    expect(find.text(_otherIccid), findsOneWidget);
    expect(find.text('Europe 5GB'), findsOneWidget);
    expect(find.text('Asia 3GB'), findsOneWidget);
    expect(find.text('Dodaj eSIM'), findsNothing);
    expect(find.text('Obriši eSIM'), findsNothing);
  });

  testWidgets('stale 200 after select does not reactivate the old eSIM', (
    tester,
  ) async {
    final store = _twoEsims();
    final client = _GatedClient();
    await tester.pumpWidget(RoamKitStatusApp(store: store, client: client));
    await tester.pump();
    await tester.pump();
    expect(client.gates.containsKey(_savedId), isTrue);

    await tester.tap(find.byTooltip(esimListTitle));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text(_otherIccid));
    await tester.pump();
    await tester.pump();

    client.gates[_savedId]!.complete(_ok());
    await tester.pump();
    await tester.pump();

    expect(await store.read(), _otherId);
    final blob = await store.load();
    expect(blob.esims.map((row) => row.matchingId), contains(_savedId));
    expect(blob.activeMatchingId, _otherId);

    client.gates[_otherId]!.complete(
      _ok(iccid: _otherIccid, title: 'Asia 3GB'),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Asia 3GB'), findsOneWidget);
    expect(await store.read(), _otherId);
  });

  testWidgets('stale 200 after delete does not resurrect the row', (
    tester,
  ) async {
    final store = _twoEsims();
    final client = _GatedClient();
    await tester.pumpWidget(RoamKitStatusApp(store: store, client: client));
    await tester.pump();
    await tester.pump();
    expect(client.gates.containsKey(_savedId), isTrue);

    await tester.tap(find.byTooltip(esimListTitle));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byTooltip(esimListDeleteTooltip).first);
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text(deleteEsimConfirmLabel));
    await tester.pump();
    await tester.pump();

    client.gates[_savedId]!.complete(_ok());
    await tester.pump();
    await tester.pump();

    final blob = await store.load();
    expect(blob.esims.map((row) => row.matchingId), [_otherId]);
    expect(blob.activeMatchingId, _otherId);
  });
}
