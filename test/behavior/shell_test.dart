import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medi_assist/app/modules/home/views/home_view.dart';
import 'package:medi_assist/app/modules/meal/views/meal_list_view.dart';
import 'package:medi_assist/app/modules/medicine/views/add_edit_medicine_view.dart';
import 'package:medi_assist/app/modules/medicine/views/medicine_list_view.dart';
import 'package:medi_assist/app/modules/settings/views/settings_view.dart';
import 'package:medi_assist/app/modules/splash/views/splash_view.dart';
import 'package:medi_assist/core/constants/app_constants.dart';
import 'package:medi_assist/core/utils/app_utils.dart';

import 'harness.dart';
import 'shell_adapter.dart';

void main() {
  setUpHarness();

  testWidgets('splash replaces itself with the dashboard', (tester) async {
    await startApp(tester);
    expect(find.byType(SplashView), findsOneWidget);
    await settle(tester, 3000);
    expect(find.byType(HomeView), findsNothing);
    await settle(tester, 1500);
    expect(find.byType(HomeView), findsOneWidget);
    expect(find.byType(SplashView), findsNothing);
    // Nothing under the dashboard to go back to.
    goBack();
    await settle(tester);
    expect(find.byType(HomeView), findsOneWidget);
    await stopApp(tester);
  });

  testWidgets('list pages slide in from the right over 300 ms', (tester) async {
    await startAtHome(tester);
    final width = tester.getSize(find.byType(MaterialApp)).width;
    goTo('/medicine');
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    final page = find.byType(MedicineListView);
    expect(tester.getTopLeft(page).dx, moreOrLessEquals(width / 2, epsilon: 1));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.getTopLeft(page).dx, moreOrLessEquals(0, epsilon: 1));
    await stopApp(tester);
  });

  testWidgets('editor pages slide up over 300 ms', (tester) async {
    await startAtHome(tester);
    final height = tester.getSize(find.byType(MaterialApp)).height;
    goTo('/medicine/add-edit');
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    final page = find.byType(AddEditMedicineView);
    expect(
        tester.getTopLeft(page).dy, moreOrLessEquals(height / 2, epsilon: 1));
    expect(tester.getTopLeft(page).dx, 0);
    await stopApp(tester);
  });

  testWidgets('going to the route already on top does nothing',
      (tester) async {
    await startAtHome(tester);
    await openRoute(tester, '/medicine');
    await openRoute(tester, '/medicine');
    expect(find.byType(MedicineListView, skipOffstage: false), findsOneWidget);
    goBack();
    await settle(tester);
    expect(find.byType(MedicineListView, skipOffstage: false), findsNothing);
    await stopApp(tester);
  });

  testWidgets('system back pops the page', (tester) async {
    await startAtHome(tester);
    await openRoute(tester, '/settings');
    expect(find.byType(SettingsView), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(SettingsView), findsNothing);
    await stopApp(tester);
  });

  testWidgets('a notification tap opens its screen after 300 ms',
      (tester) async {
    await startAtHome(tester);
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'dexterous.com/flutter/local_notifications',
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('didReceiveNotificationResponse', {
          'notificationId': 1,
          'actionId': null,
          'input': null,
          'payload': 'medicine_med-1',
          'notificationResponseType': 0,
        }),
      ),
      (_) {},
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(MedicineListView), findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    await settle(tester);
    expect(find.byType(MedicineListView), findsOneWidget);
    await stopApp(tester);
  });

  testWidgets('a pending route saved while closed opens on start',
      (tester) async {
    dataBox.write('pending_notification_route', '/meal');
    await startApp(tester);
    await settle(tester, 2000);
    expect(dataBox.read<String>('pending_notification_route'), isNull);
    expect(find.byType(MealListView), findsOneWidget);
    // The splash waits underneath (its progress animation is paused while
    // covered), then carries on to the dashboard once the user goes back.
    await settle(tester, 3000);
    expect(find.byType(MealListView), findsOneWidget);
    goBack();
    await settle(tester, 4000);
    expect(find.byType(MealListView), findsNothing);
    expect(find.byType(HomeView), findsOneWidget);
    await stopApp(tester);
  });

  group('snackbar', () {
    testWidgets('shows for its duration, then leaves', (tester) async {
      await startAtHome(tester);
      AppUtils.showSuccess('saved message');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('saved message'), findsOneWidget);
      expect(find.text('Success'), findsOneWidget);
      await settle(tester, 3000);
      expect(find.text('saved message'), findsOneWidget);
      await settle(tester, 1500);
      expect(find.text('saved message'), findsNothing);
      await stopApp(tester);
    });

    testWidgets('queues a second one behind the first', (tester) async {
      await startAtHome(tester);
      AppUtils.showSuccess('first');
      AppUtils.showError('second');
      await settle(tester, 1000);
      expect(find.text('first'), findsOneWidget);
      expect(find.text('second'), findsNothing);
      await settle(tester, 3500);
      expect(find.text('first'), findsNothing);
      expect(find.text('second'), findsOneWidget);
      await settle(tester, 5000);
      expect(find.text('second'), findsNothing);
      await stopApp(tester);
    });

    testWidgets('back closes the snackbar first and keeps the page',
        (tester) async {
      await startAtHome(tester);
      await openRoute(tester, '/medicine');
      AppUtils.showSuccess('hello');
      await settle(tester, 800);
      goBack();
      await settle(tester, 1000);
      expect(find.text('hello'), findsNothing);
      expect(find.byType(MedicineListView), findsOneWidget);
      goBack();
      await settle(tester);
      expect(find.byType(MedicineListView), findsNothing);
      await stopApp(tester);
    });

    testWidgets('can be swiped down', (tester) async {
      await startAtHome(tester);
      AppUtils.showInfo('swipe me');
      await settle(tester, 1200);
      await tester.drag(find.text('swipe me'), const Offset(0, 300));
      await settle(tester, 700);
      expect(find.text('swipe me'), findsNothing);
      await stopApp(tester);
    });
  });

  group('dialogs', () {
    testWidgets('result dialog closes on a tap outside', (tester) async {
      await startAtHome(tester);
      AppUtils.showResultDialog(success: true, title: 'T', message: 'M');
      await settle(tester);
      expect(find.text('M'), findsOneWidget);
      await tester.tapAt(const Offset(5, 100));
      await settle(tester);
      expect(find.text('M'), findsNothing);
      await stopApp(tester);
    });

    testWidgets('confirm dialog ignores a tap outside and returns the answer',
        (tester) async {
      await startAtHome(tester);
      for (final (label, answer) in [('Cancel', false), ('Delete', true)]) {
        bool? result;
        AppUtils.showConfirmDialog(title: 'T', message: 'M')
            .then((v) => result = v);
        await settle(tester);
        await tester.tapAt(const Offset(5, 100));
        await settle(tester);
        expect(find.text('M'), findsOneWidget);
        expect(result, isNull);
        await tapText(tester, label);
        expect(result, answer);
        expect(find.text('M'), findsNothing);
      }
      await stopApp(tester);
    });

    testWidgets('system back closes the confirm dialog as "no"',
        (tester) async {
      await startAtHome(tester);
      bool? result;
      AppUtils.showConfirmDialog(title: 'T', message: 'M')
          .then((v) => result = v);
      await settle(tester);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(result, isFalse);
      await stopApp(tester);
    });

    testWidgets('back in a dialog closes a showing snackbar first',
        (tester) async {
      await startAtHome(tester);
      AppUtils.showInfo('note');
      await settle(tester, 1200);
      AppUtils.showConfirmDialog(title: 'T', message: 'M');
      await settle(tester, 300);
      goBack();
      await settle(tester, 1200);
      expect(find.text('note'), findsNothing);
      expect(find.text('M'), findsOneWidget);
      goBack();
      await settle(tester);
      expect(find.text('M'), findsNothing);
      await stopApp(tester);
    });
  });

  testWidgets('the saved language is used from the first frame',
      (tester) async {
    settingsBox.write(AppConstants.languageKey, 'bn_BD');
    await startAtHome(tester);
    await openRoute(tester, '/settings');
    expect(find.text('সেটিংস'), findsWidgets);
    await stopApp(tester);
  });

  testWidgets('font scale is capped and the bottom is inset once',
      (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await startAtHome(tester);
    final context = tester.element(find.byType(HomeView));
    expect(MediaQuery.textScalerOf(context).scale(10), 13);
    expect(MediaQuery.of(context).alwaysUse24HourFormat, isFalse);
    await stopApp(tester);
  });
}
