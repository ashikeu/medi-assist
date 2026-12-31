import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medi_assist/app/modules/home/views/widgets/boot_warning_banner.dart';
import 'package:medi_assist/app/modules/home/views/widgets/permission_banner.dart';
import 'package:medi_assist/app/modules/home/views/widgets/today_summary_card.dart';
import 'package:medi_assist/app/modules/medicine/views/medicine_list_view.dart';

import 'harness.dart';
import 'shell_adapter.dart';

List<String> _summary(WidgetTester tester) => tester
    .widgetList<Text>(find.descendant(
        of: find.byType(TodaySummaryCard), matching: find.byType(Text)))
    .map((t) => t.data!)
    .toList();

void main() {
  setUpHarness();

  testWidgets('summary counts, refreshed on return from a module',
      (tester) async {
    seedMedicines();
    seedMeals();
    seedActivities();
    seedRepeat();
    seedRecords();
    await startAtHome(tester);
    expect(_summary(tester), containsAllInOrder(['1', 'Medicines']));
    expect(_summary(tester), containsAllInOrder(['2', 'Records']));

    await tapText(tester, 'Medicine\nReminder');
    expect(find.byType(MedicineListView), findsOneWidget);
    await settle(tester);
    await tester.tap(find.byType(AnimatedAlign).last);
    await settleSnackbar(tester);
    goBack();
    await settle(tester);
    expect(_summary(tester), containsAllInOrder(['2', 'Medicines']));
    await stopApp(tester);
  });

  testWidgets('permission banner and status card', (tester) async {
    platform.permissionsGranted = false;
    await startAtHome(tester);
    expect(find.byType(PermissionBanner), findsOneWidget);
    expect(find.text('Notifications are blocked'), findsOneWidget);
    platform.permissionsGranted = true;
    await tester.tap(find.byType(PermissionBanner));
    await settle(tester);
    expect(find.byType(PermissionBanner), findsNothing);
    expect(find.text('Reminders protected'), findsOneWidget);
    await stopApp(tester);
  });

  testWidgets('boot warning shows, is dismissed, and can appear on resume',
      (tester) async {
    platform.bootStatus = {'status': 'blocked', 'bootAt': 5000000};
    await startAtHome(tester);
    expect(find.byType(BootWarningBanner), findsOneWidget);
    await tapText(tester, 'Done');
    expect(find.byType(BootWarningBanner), findsNothing);

    platform.bootStatus = {'status': 'blocked', 'bootAt': 999000000};
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await settle(tester);
    expect(find.byType(BootWarningBanner), findsOneWidget);
    await stopApp(tester);
  });

  testWidgets('pull to refresh re-reads counts', (tester) async {
    await startAtHome(tester);
    seedMedicines();
    await tester.fling(
        find.byType(CustomScrollView), const Offset(0, 400), 1000);
    await settle(tester, 2000);
    expect(_summary(tester), containsAllInOrder(['1', 'Medicines']));
    await stopApp(tester);
  });
}
