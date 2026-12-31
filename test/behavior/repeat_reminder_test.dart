import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medi_assist/core/constants/app_constants.dart';

import 'harness.dart';

Map _stored() => storedList(AppConstants.repeatRemindersKey).first as Map;

Future<void> _save(WidgetTester tester, String label) async {
  final button = find.widgetWithText(ElevatedButton, label);
  await tester.ensureVisible(button);
  await settle(tester, 100);
  await tester.tap(button);
  await settle(tester);
}

void main() {
  setUpHarness();

  testWidgets('empty state, then add with a preset name', (tester) async {
    await startAtHome(tester);
    await openRoute(tester, '/repeat-reminder');
    expect(find.text('No repeating reminders yet'), findsOneWidget);
    expect(find.text('0 active'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add_rounded).last);
    await settle(tester);

    await _save(tester, 'Add Reminder');
    expect(find.text('Please enter a reminder name'), findsOneWidget);
    await tapText(tester, 'OK');

    await tapText(tester, 'Drink Water');
    expect(find.widgetWithText(TextField, 'Drink Water'), findsOneWidget);
    await tapText(tester, 'Notification');
    platform.clear();
    await _save(tester, 'Add Reminder');
    expect(find.text('Reminder Added'), findsOneWidget);
    expect(find.text('Drink Water reminder added'), findsOneWidget);
    await tapText(tester, 'OK');
    expect(find.text('1 active'), findsOneWidget);
    expect(find.text('Drink Water'), findsOneWidget);
    expect(_stored()['title'], 'Drink Water');
    expect(platform.scheduled, isNotEmpty);
    await stopApp(tester);
  });

  testWidgets('custom interval is validated inside its dialog',
      (tester) async {
    await startAtHome(tester);
    await openRoute(tester, '/repeat-reminder');
    await tester.tap(find.byIcon(Icons.add_rounded).last);
    await settle(tester);
    await tapText(tester, 'Custom');
    expect(find.text('Custom interval'), findsOneWidget);
    final field = find.descendant(
        of: find.byType(AlertDialog), matching: find.byType(TextField));
    await type(tester, field, '1');
    await tapText(tester, 'OK');
    expect(find.textContaining('Enter a number of minutes between'),
        findsOneWidget);
    expect(find.text('Custom interval'), findsOneWidget);
    // Not closed here: closing it disposes its text field while the dialog is
    // still fading out, which debug builds treat as an error (known issue).
    await stopApp(tester);
  });

  testWidgets('days: none selected is refused; clearing and selecting all',
      (tester) async {
    seedRepeat();
    await startAtHome(tester);
    await openRoute(tester, '/repeat-reminder');
    await settle(tester);
    await tapText(tester, 'Drink water');
    expect(find.text('Clear all'), findsOneWidget);
    await tapText(tester, 'Mon');
    expect(find.text('Select all'), findsOneWidget);
    await tapText(tester, 'Select all');
    await tapText(tester, 'Clear all');
    await _save(tester, 'Save Changes');
    expect(find.text('Please select at least one day'), findsOneWidget);
    await tapText(tester, 'OK');
    await tapText(tester, 'Fri');
    await _save(tester, 'Save Changes');
    expect(find.text('Reminder Updated'), findsOneWidget);
    await tapText(tester, 'OK');
    expect(_stored()['days'], [5]);
    await stopApp(tester);
  });

  testWidgets('all day hides the end time and the preview follows',
      (tester) async {
    seedRepeat();
    await startAtHome(tester);
    await openRoute(tester, '/repeat-reminder');
    await settle(tester);
    await tapText(tester, 'Drink water');
    expect(find.text('End'), findsOneWidget);
    expect(find.text('Schedule · 4 a day'), findsOneWidget);
    final allDay = find.byType(Switch).first;
    await tester.ensureVisible(allDay);
    await settle(tester, 100);
    await tester.tap(allDay);
    await settle(tester);
    expect(find.text('End'), findsNothing);
    expect(find.text('Schedule · 24 a day'), findsOneWidget);
    await stopApp(tester);
  });

  testWidgets('alarm options only show for alarm types', (tester) async {
    seedRepeat();
    await startAtHome(tester);
    await openRoute(tester, '/repeat-reminder');
    await settle(tester);
    await tapText(tester, 'Drink water');
    expect(find.text('Keep ringing'), findsNothing);
    await tapText(tester, 'Alarm');
    expect(find.text('Keep ringing'), findsOneWidget);
    await stopApp(tester);
  });

  testWidgets('the switch on a card toggles; delete removes', (tester) async {
    seedRepeat();
    await startAtHome(tester);
    await openRoute(tester, '/repeat-reminder');
    await settle(tester);
    await tester.tap(find.byType(Switch).first);
    await settle(tester);
    expect(find.text('Drink water reminders paused'), findsOneWidget);
    expect(find.text('0 active'), findsOneWidget);
    expect(_stored()['isActive'], isFalse);
    await settleSnackbar(tester);

    await tapText(tester, 'Drink water');
    await tapIcon(tester, Icons.delete_outline_rounded);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Delete'));
    await settle(tester);
    expect(find.text('Save Changes'), findsNothing);
    expect(find.text('Drink water deleted'), findsOneWidget);
    expect(storedList(AppConstants.repeatRemindersKey), isEmpty);
    await settleSnackbar(tester);
    expect(find.text('No repeating reminders yet'), findsOneWidget);
    await stopApp(tester);
  });
}
