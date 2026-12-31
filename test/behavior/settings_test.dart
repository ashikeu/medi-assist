import 'package:alarm/alarm.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medi_assist/core/constants/app_constants.dart';
import 'package:medi_assist/core/widgets/alarm_ringing_dialog.dart';

import 'harness.dart';
import 'shell_adapter.dart';

Future<void> _show(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 200,
      scrollable: find.byType(Scrollable).first);
  await settle(tester, 100);
}

AlarmSettings _alarm(int id) => AlarmSettings(
      id: id,
      dateTime: DateTime(2026, 1, 1, 8),
      assetAudioPath: 'assets/audio/alarm.mp3',
      volumeSettings: const VolumeSettings.fixed(volume: 0.4),
      notificationSettings: const NotificationSettings(
        title: 'Medicine Alarm',
        body: 'Time to take Metformin',
      ),
    );

void main() {
  setUpHarness();

  testWidgets('language switches every open screen at once', (tester) async {
    seedMedicines();
    await startAtHome(tester);
    await openRoute(tester, '/settings');
    platform.clear();
    await tapText(tester, 'বাংলা');
    expect(settingsBox.read(AppConstants.languageKey), 'bn_BD');
    expect(find.text('সেটিংস'), findsWidgets);
    expect(find.text('Settings'), findsNothing);
    // Everything already scheduled is re-armed in the new language.
    expect(platform.scheduled, isNotEmpty);
    await settleSnackbar(tester);
    goBack();
    await settle(tester);
    expect(find.text('ওষুধের\nরিমাইন্ডার'), findsOneWidget);
    // Flutter's own widgets follow too.
    expect(
        Localizations.localeOf(
            tester.element(find.text('ওষুধের\nরিমাইন্ডার'))),
        const Locale('bn', 'BD'));
    await openRoute(tester, '/settings');
    await tapText(tester, 'English');
    await settleSnackbar(tester);
    expect(find.text('Settings'), findsWidgets);
    await stopApp(tester);
  });

  testWidgets('units: stored, confirmed, and records underneath repaint',
      (tester) async {
    seedRecords();
    await startAtHome(tester);
    await openRoute(tester, '/medical-records');
    await settle(tester, 1500);
    expect(find.textContaining('98.6'), findsWidgets);
    await openRoute(tester, '/settings');
    await _show(tester, find.text('Celsius'));
    await tapText(tester, 'Celsius');
    expect(find.text('Temperature will be shown in Celsius'), findsOneWidget);
    expect(settingsBox.read(AppConstants.temperatureUnitKey),
        AppConstants.temperatureCelsius);
    await settleSnackbar(tester);
    goBack();
    await settle(tester, 1000);
    expect(find.textContaining('98.6'), findsNothing);
    expect(find.textContaining('37'), findsWidgets);
    await stopApp(tester);
  });

  testWidgets('silent mode switch', (tester) async {
    await startAtHome(tester);
    await openRoute(tester, '/settings');
    const title = 'Silence reminders when phone is silent';
    await _show(tester, find.text(title));
    await tapText(tester, title);
    expect(settingsBox.read(AppConstants.followSilentModeKey), isTrue);
    expect(find.textContaining('On: notifications and alarms stay quiet'),
        findsWidgets);
    await settleSnackbar(tester);
    await stopApp(tester);
  });

  testWidgets('alarm volume is saved on release and previewed',
      (tester) async {
    seedMedicines();
    await startAtHome(tester);
    await openRoute(tester, '/settings');
    await _show(tester, find.byType(Slider));
    expect(find.text('100%'), findsOneWidget);
    await tester.drag(find.byType(Slider), const Offset(-120, 0));
    await settle(tester);
    expect(find.text('100%'), findsNothing);
    expect(settingsBox.read<double>(AppConstants.alarmVolumeKey),
        lessThan(1.0));
    await stopApp(tester);
  });

  testWidgets('default alarm sound updates its row', (tester) async {
    await startAtHome(tester);
    await openRoute(tester, '/settings');
    await _show(tester, find.text('Alarm sound'));
    expect(find.text('MediAssist tone'), findsOneWidget);
    await tapText(tester, 'Alarm sound');
    expect(find.text('Use the default'), findsNothing);
    await tapText(tester, 'Device default alarm');
    await tapText(tester, 'OK');
    expect(find.text('Default alarm sound is now Device default alarm.'),
        findsOneWidget);
    await settleSnackbar(tester);
    expect(find.text('Device default alarm'), findsOneWidget);
    await stopApp(tester);
  });

  testWidgets('prayer location label follows a change made from here',
      (tester) async {
    await startAtHome(tester);
    await openRoute(tester, '/settings');
    await openRoute(tester, '/prayer/location');
    await _show(tester, find.text('Use these coordinates'));
    await type(
        tester, find.widgetWithText(TextField, 'Latitude'), '21.4225');
    await type(
        tester, find.widgetWithText(TextField, 'Longitude'), '39.8262');
    await tapText(tester, 'Use these coordinates');
    goBack();
    await settle(tester);
    await _show(tester, find.text('Prayer Location'));
    expect(find.textContaining('Makkah'), findsOneWidget);
    await stopApp(tester);
  });

  testWidgets('reschedule all reports success, or that Android refused',
      (tester) async {
    seedMedicines();
    await startAtHome(tester);
    await openRoute(tester, '/settings');
    await _show(tester, find.text('Reschedule All Reminders'));
    await tapText(tester, 'Reschedule All Reminders');
    expect(
        find.text('All reminders rescheduled successfully'), findsOneWidget);
    await settleSnackbar(tester);
    platform.refuseExactAlarms = true;
    await tapText(tester, 'Reschedule All Reminders');
    expect(find.text('Reminder not set'), findsOneWidget);
    await tapText(tester, 'OK');
    await stopApp(tester);
  });

  testWidgets('clear all data keeps settings', (tester) async {
    seedMedicines();
    settingsBox.write(AppConstants.weightUnitKey, AppConstants.weightPound);
    await startAtHome(tester);
    await openRoute(tester, '/settings');
    await _show(tester, find.text('Clear All Data'));
    await tapText(tester, 'Clear All Data');
    await tapText(tester, 'Cancel');
    expect(storedList(AppConstants.medicinesKey), isNotEmpty);
    await tapText(tester, 'Clear All Data');
    await tapText(tester, 'Clear Data');
    expect(find.text('Data Cleared'), findsOneWidget);
    expect(storedList(AppConstants.medicinesKey), isEmpty);
    expect(settingsBox.read(AppConstants.weightUnitKey),
        AppConstants.weightPound);
    await settleSnackbar(tester);
    await stopApp(tester);
  });

  group('alarm ringing dialog', () {
    testWidgets('only one at a time; back does not close it; Stop does',
        (tester) async {
      await startAtHome(tester);
      showAlarmRingingDialog(_alarm(101));
      await settle(tester);
      showAlarmRingingDialog(_alarm(102));
      await settle(tester);
      expect(find.text('Stop Alarm'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.text('Stop Alarm'), findsOneWidget);
      platform.clear();
      await tapText(tester, 'Stop Alarm');
      expect(find.text('Stop Alarm'), findsNothing);
      expect(platform.stoppedAlarms, contains(101));
      await stopApp(tester);
    });

    testWidgets('snooze arms a separate alarm with the same sound and volume',
        (tester) async {
      await startAtHome(tester);
      showAlarmRingingDialog(_alarm(101));
      await settle(tester);
      platform.clear();
      await tapText(
          tester, 'Snooze ${AppConstants.defaultSnoozeMinutes} min');
      expect(find.text('Stop Alarm'), findsNothing);
      final snooze = platform.armedAlarms
          .firstWhere((a) => a.id == AppConstants.snoozeIdFor(101));
      expect(snooze.assetAudioPath, 'assets/audio/alarm.mp3');
      expect(snooze.volumeSettings.volume, 0.4);
      await stopApp(tester);
    });

    testWidgets('"snooze until" keeps the dialog if the picker is cancelled',
        (tester) async {
      await startAtHome(tester);
      showAlarmRingingDialog(_alarm(101));
      await settle(tester);
      await tapText(tester, 'Snooze until…');
      expect(find.text('Ring again at'), findsOneWidget);
      await tapText(tester, 'Cancel');
      expect(find.text('Stop Alarm'), findsOneWidget);
      await tapText(tester, 'Snooze until…');
      await tapText(tester, 'OK');
      expect(find.text('Stop Alarm'), findsNothing);
      await stopApp(tester);
    });
  });
}
