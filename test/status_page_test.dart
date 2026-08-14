import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roamkit_status/api/public_status.dart';
import 'package:roamkit_status/api/public_status_client.dart';
import 'package:roamkit_status/api/public_status_errors.dart';
import 'package:roamkit_status/storage/matching_id_store.dart';
import 'package:roamkit_status/ui/status_page.dart';

const _fullIccid = '89445012345678901234';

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
    esim: const PublicEsim(iccid: _fullIccid, status: 'in_use'),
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

Future<void> _pumpStatus(
  WidgetTester tester, {
  required Object result,
  required MatchingIdStore store,
  VoidCallback? onChangeEsim,
  VoidCallback? onEnterDifferentMatchingId,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: StatusPage(
        matchingId: 'TN2026060518450826EE68B1',
        client: _FakeClient(result),
        store: store,
        onChangeEsim: onChangeEsim ?? () {},
        onEnterDifferentMatchingId: onEnterDifferentMatchingId ?? () {},
        now: () => DateTime.utc(2026, 8, 14),
      ),
    ),
  );
}

void main() {
  testWidgets('successful fetch persists matching_id only', (tester) async {
    final store = MemoryMatchingIdStore();
    await _pumpStatus(tester, result: _snapshot(packages: null), store: store);
    await tester.pumpAndSettle();

    expect(await store.read(), 'TN2026060518450826EE68B1');
    expect(find.text('Europe 5GB'), findsOneWidget);
    expect(find.text('Auto top-up on'), findsOneWidget);
    expect(find.text(_fullIccid), findsOneWidget);
    expect(find.text('Usage not synced'), findsNothing);
    expect(find.widgetWithText(TextButton, changeEsimTitle), findsNothing);
  });

  testWidgets('missing usage cache is not treated as not found', (tester) async {
    final store = MemoryMatchingIdStore();
    final snapshot = PublicEsimStatus(
      esim: const PublicEsim(iccid: _fullIccid, status: 'activated'),
      usage: null,
      autoTopup: const PublicAutoTopup(enabled: false),
      plan: const PublicPlan(title: 'Europe 5GB'),
      packages: null,
      coverage: null,
      checkedAt: DateTime.utc(2026, 8, 14),
    );
    await _pumpStatus(tester, result: snapshot, store: store);
    await tester.pumpAndSettle();

    expect(find.text('Matching ID not found.'), findsNothing);
    expect(find.text('Usage not synced'), findsOneWidget);
    expect(find.text('Auto top-up off'), findsOneWidget);
  });

  testWidgets('not-found does not persist matching_id', (tester) async {
    final store = MemoryMatchingIdStore();
    await _pumpStatus(
      tester,
      result: const MatchingIdNotFoundException(),
      store: store,
    );
    await tester.pumpAndSettle();

    expect(await store.read(), isNull);
    expect(find.text('Matching ID not found.'), findsOneWidget);
    expect(find.text(enterDifferentMatchingIdLabel), findsOneWidget);
    expect(find.text(retryStatusLabel), findsNothing);
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets('not-found CTA clears storage without a confirm dialog', (
    tester,
  ) async {
    final store = MemoryMatchingIdStore();
    var enteredDifferent = false;
    var changed = false;
    await _pumpStatus(
      tester,
      result: const MatchingIdNotFoundException(),
      store: store,
      onChangeEsim: () => changed = true,
      onEnterDifferentMatchingId: () => enteredDifferent = true,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(enterDifferentMatchingIdLabel));
    await tester.pumpAndSettle();

    expect(find.text(changeEsimBody), findsNothing);
    expect(await store.read(), isNull);
    expect(enteredDifferent, isTrue);
    expect(changed, isFalse);
  });

  testWidgets('network error retries with Pokušaj ponovno', (tester) async {
    final store = MemoryMatchingIdStore();
    await _pumpStatus(
      tester,
      result: const NetworkException(),
      store: store,
    );
    await tester.pumpAndSettle();

    expect(find.text(retryStatusLabel), findsOneWidget);
    expect(find.text(enterDifferentMatchingIdLabel), findsNothing);
  });

  testWidgets('AppBar swap confirms before clearing storage', (tester) async {
    final store = MemoryMatchingIdStore();
    var changed = false;
    await _pumpStatus(
      tester,
      result: _snapshot(),
      store: store,
      onChangeEsim: () => changed = true,
    );
    await tester.pumpAndSettle();
    expect(await store.read(), isNotNull);
    expect(find.widgetWithText(TextButton, changeEsimTitle), findsNothing);

    await tester.tap(find.byTooltip(changeEsimTitle));
    await tester.pumpAndSettle();
    expect(find.text(changeEsimBody), findsOneWidget);
    expect(await store.read(), isNotNull);
    expect(changed, isFalse);

    await tester.tap(find.text(changeEsimCancelLabel));
    await tester.pumpAndSettle();
    expect(await store.read(), isNotNull);
    expect(changed, isFalse);
    expect(find.text('Europe 5GB'), findsOneWidget);

    await tester.tap(find.byTooltip(changeEsimTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.text(changeEsimConfirmLabel));
    await tester.pumpAndSettle();
    expect(await store.read(), isNull);
    expect(changed, isTrue);
  });
}
