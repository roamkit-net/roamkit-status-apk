import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roamkit_status/api/public_status.dart';
import 'package:roamkit_status/api/public_status_client.dart';
import 'package:roamkit_status/api/public_status_errors.dart';
import 'package:roamkit_status/main.dart';
import 'package:roamkit_status/storage/matching_id_store.dart';
import 'package:roamkit_status/ui/status_page.dart';

const _typedId = 'TNINVALID01';
const _fullIccid = '89445012345678901234';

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

PublicEsimStatus _ok() {
  return PublicEsimStatus(
    esim: const PublicEsim(iccid: _fullIccid, status: 'in_use'),
    usage: PublicUsage(
      dataRemaining: '1200 MB',
      dataUsed: '800 MB',
      expiresAt: DateTime.utc(2026, 9, 1),
      syncedAt: DateTime.utc(2026, 8, 14, 12),
    ),
    autoTopup: const PublicAutoTopup(enabled: true),
    plan: const PublicPlan(title: 'Europe 5GB'),
    packages: null,
    coverage: null,
    checkedAt: DateTime.utc(2026, 8, 14, 12, 5),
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
    expect(tester.widget<TextField>(find.byType(TextField)).controller?.text, _typedId);
    expect(find.text('Nastavi'), findsOneWidget);
    expect(await store.read(), isNull);
  });

  testWidgets('confirmed change eSIM opens an empty entry field', (
    tester,
  ) async {
    final store = MemoryMatchingIdStore('TN2026060518450826EE68B1');
    await tester.pumpWidget(
      RoamKitStatusApp(
        store: store,
        client: _ScriptedClient([_ok()]),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Europe 5GB'), findsOneWidget);
    expect(find.text(_fullIccid), findsOneWidget);

    await tester.tap(find.byTooltip(changeEsimTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.text(changeEsimConfirmLabel));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller?.text, isEmpty);
    expect(await store.read(), isNull);
  });
}
