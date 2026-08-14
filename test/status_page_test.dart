import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roamkit_status/api/public_status.dart';
import 'package:roamkit_status/api/public_status_client.dart';
import 'package:roamkit_status/api/public_status_errors.dart';
import 'package:roamkit_status/storage/matching_id_store.dart';
import 'package:roamkit_status/ui/status_page.dart';

class _FakeClient implements PublicStatusClient {
  _FakeClient(this._result);

  final Object _result;

  @override
  Future<PublicEsimStatus> fetch({required String matchingId}) async {
    final result = _result;
    if (result is PublicStatusException) {
      throw result;
    }
    return result as PublicEsimStatus;
  }
}

PublicEsimStatus _snapshot({Object? packages}) {
  return PublicEsimStatus(
    esim: const PublicEsim(iccid: '894450••••••1234', status: 'in_use'),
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
    ),
    packages: packages,
    coverage: null,
    checkedAt: DateTime.utc(2026, 8, 14, 12, 5),
  );
}

void main() {
  testWidgets('successful fetch persists matching_id only', (tester) async {
    final store = MemoryMatchingIdStore();
    await tester.pumpWidget(
      MaterialApp(
        home: StatusPage(
          matchingId: 'TN2026060518450826EE68B1',
          client: _FakeClient(_snapshot(packages: null)),
          store: store,
          onChangeEsim: () {},
          now: () => DateTime.utc(2026, 8, 14),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(await store.read(), 'TN2026060518450826EE68B1');
    expect(find.text('Europe 5GB'), findsOneWidget);
    expect(find.text('Auto top-up on'), findsOneWidget);
    expect(find.text('Usage not synced'), findsNothing);
  });

  testWidgets('missing usage cache is not treated as not found', (tester) async {
    final store = MemoryMatchingIdStore();
    final snapshot = PublicEsimStatus(
      esim: const PublicEsim(iccid: '894450••••••1234', status: 'activated'),
      usage: null,
      autoTopup: const PublicAutoTopup(enabled: false),
      plan: const PublicPlan(title: 'Europe 5GB'),
      packages: null,
      coverage: null,
      checkedAt: DateTime.utc(2026, 8, 14),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: StatusPage(
          matchingId: 'TN2026060518450826EE68B1',
          client: _FakeClient(snapshot),
          store: store,
          onChangeEsim: () {},
          now: () => DateTime.utc(2026, 8, 14),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Matching ID not found.'), findsNothing);
    expect(find.text('Usage not synced'), findsOneWidget);
    expect(find.text('Auto top-up off'), findsOneWidget);
  });

  testWidgets('not-found does not persist matching_id', (tester) async {
    final store = MemoryMatchingIdStore();
    await tester.pumpWidget(
      MaterialApp(
        home: StatusPage(
          matchingId: 'TN2026060518450826EE68B1',
          client: _FakeClient(const MatchingIdNotFoundException()),
          store: store,
          onChangeEsim: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(await store.read(), isNull);
    expect(find.text('Matching ID not found.'), findsOneWidget);
  });

  testWidgets('Promijeni eSIM clears storage', (tester) async {
    final store = MemoryMatchingIdStore();
    var changed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: StatusPage(
          matchingId: 'TN2026060518450826EE68B1',
          client: _FakeClient(_snapshot()),
          store: store,
          onChangeEsim: () => changed = true,
          now: () => DateTime.utc(2026, 8, 14),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(await store.read(), isNotNull);

    await tester.tap(find.byTooltip('Promijeni eSIM'));
    await tester.pumpAndSettle();
    expect(await store.read(), isNull);
    expect(changed, isTrue);
  });
}
