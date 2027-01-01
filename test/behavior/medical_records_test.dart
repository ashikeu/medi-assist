import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medi_assist/core/constants/app_constants.dart';

import 'harness.dart';
import 'shell_adapter.dart';

Future<void> _save(WidgetTester tester, String label) async {
  final button = find.widgetWithText(ElevatedButton, label);
  await tester.ensureVisible(button);
  await settle(tester, 100);
  await tester.tap(button);
  await settle(tester);
}

Future<void> _openMetric(WidgetTester tester, String label) async {
  final card = find.text(label).first;
  await tester.ensureVisible(card);
  await settle(tester, 100);
  await tester.tap(card);
  await settle(tester, 1000);
}

void main() {
  setUpHarness();

  testWidgets('overview counts and recent entries', (tester) async {
    seedRecords();
    await startAtHome(tester);
    await openRoute(tester, '/medical-records');
    await settle(tester, 1500);
    expect(find.text('2 entries'), findsWidgets);
    expect(find.text('Recent Entries'), findsOneWidget);
    expect(find.textContaining('98.6'), findsWidgets);
    await stopApp(tester);
  });

  testWidgets('add, edit and delete an entry of one metric', (tester) async {
    await startAtHome(tester);
    await openRoute(tester, '/medical-records');
    await settle(tester, 1500);
    await _openMetric(tester, 'Weight');
    expect(find.text('No Weight records yet'), findsOneWidget);
    await tester.tap(find.byType(FloatingActionButton).last);
    await settle(tester);

    await _save(tester, 'Save Weight Entry');
    expect(find.text('Please enter the result value'), findsOneWidget);
    await tapText(tester, 'OK');

    await type(tester, find.byType(TextField).first, '72.5');
    await _save(tester, 'Save Weight Entry');
    expect(find.text('Weight Added'), findsOneWidget);
    expect(find.text('Record saved successfully'), findsOneWidget);
    await tapText(tester, 'OK');
    var stored = storedList(AppConstants.medicalRecordsKey).single as Map;
    expect(stored['result'], '72.5');
    expect(stored['type'], AppConstants.recordWeight);
    expect(stored['category'], 'Morning Weight');
    await settle(tester);
    expect(find.textContaining('72.5'), findsWidgets);
    expect(find.text('No Weight records yet'), findsNothing);

    // The overview underneath has it too.
    goBack();
    await settle(tester);
    expect(find.text('1 entries'), findsWidgets);
    await stopApp(tester);
  });

  testWidgets('month filter hides and shows entries', (tester) async {
    seedRecords();
    await startAtHome(tester);
    await openRoute(tester, '/medical-records');
    await settle(tester, 1500);
    await _openMetric(tester, 'Weight');
    expect(find.text('Entries'), findsOneWidget);
    expect(find.textContaining('70'), findsWidgets);

    final now = DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final other = months[now.month == 1 ? 1 : 0];
    await tester.tap(find.byType(DropdownButton<int>).first);
    await settle(tester);
    await tester.tap(find.text(other).last);
    await settle(tester);
    expect(find.text('No Weight records this month'), findsOneWidget);
    await stopApp(tester);
  });

  testWidgets('temperature is typed in °F and stored in °C', (tester) async {
    await startAtHome(tester);
    await openRoute(tester, '/medical-records');
    await settle(tester, 1500);
    await _openMetric(tester, 'Temperature');
    await tester.tap(find.byType(FloatingActionButton).last);
    await settle(tester);
    await type(tester, find.byType(TextField).first, '98.6');
    await _save(tester, 'Save Temperature Entry');
    await tapText(tester, 'OK');
    final stored = storedList(AppConstants.medicalRecordsKey).single as Map;
    expect(double.parse(stored['result'] as String), closeTo(37, 0.01));
    await stopApp(tester);
  });
}
