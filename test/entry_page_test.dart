import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roamkit_status/ui/entry_page.dart';
import 'package:roamkit_status/ui/qr_scanner_page.dart';

void main() {
  testWidgets('successful parse fills the input with matching_id only', (
    tester,
  ) async {
    String? continued;
    await tester.pumpWidget(
      MaterialApp(
        home: EntryPage(
          requestCamera: () async => true,
          openScanner: (_) async => 'TN2026060518450826EE68B1',
          onContinue: (value) {
            continued = value;
            return null;
          },
        ),
      ),
    );

    await tester.tap(find.byTooltip('QR camera'));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, 'TN2026060518450826EE68B1');
    expect(find.textContaining('LPA:'), findsNothing);
    expect(continued, isNull);

    await tester.tap(find.text('Nastavi'));
    await tester.pump();
    expect(continued, 'TN2026060518450826EE68B1');
  });

  testWidgets('invalid QR does not fill the input with the LPA string', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: EntryPage(
          requestCamera: () async => true,
          openScanner: (_) async => null,
          onContinue: (_) => null,
        ),
      ),
    );

    await tester.tap(find.byTooltip('QR camera'));
    await tester.pumpAndSettle();

    expect(find.textContaining('LPA:'), findsNothing);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, isEmpty);
  });

  testWidgets('camera denied keeps manual entry working', (tester) async {
    String? continued;
    await tester.pumpWidget(
      MaterialApp(
        home: EntryPage(
          requestCamera: () async => false,
          openScanner: (_) async => fail('scanner must not open'),
          onContinue: (value) {
            continued = value;
            return null;
          },
        ),
      ),
    );

    await tester.tap(find.byTooltip('QR camera'));
    await tester.pumpAndSettle();

    expect(
      find.text('Kamera nije dostupna. Unesite Matching ID ručno.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), 'TNMANUAL123');
    await tester.tap(find.text('Nastavi'));
    await tester.pump();
    expect(continued, 'TNMANUAL123');
  });

  test('invalid QR copy is locked', () {
    expect(invalidQrMessage, 'Ovo nije valjani eSIM QR kod');
  });

  testWidgets('initial Matching ID stays in the field', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: EntryPage(initialMatchingId: 'TNKEEPME', onContinue: (_) => null),
      ),
    );

    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      'TNKEEPME',
    );
  });
}
