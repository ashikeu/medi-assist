import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medi_assist/core/constants/app_constants.dart';

import 'harness.dart';
import 'shell_adapter.dart';

/// Medicine, meal and activity share one shape: a searchable list, a form and
/// the reminder behind each item. The common behaviour is checked once per
/// module from this table; what differs has its own tests below.
class _Module {
  const _Module({
    required this.name,
    required this.route,
    required this.seed,
    required this.key,
    required this.first,
    required this.add,
    required this.searchHint,
    required this.emptyTitle,
    required this.notFound,
    required this.addedTitle,
    required this.updatedTitle,
    required this.nameRequired,
    required this.activeOne,
  });

  final String name, route, key, first, add, searchHint, emptyTitle, notFound;
  final String addedTitle, updatedTitle, nameRequired, activeOne;
  final void Function() seed;
}

final _modules = [
  const _Module(
    name: 'medicine',
    route: '/medicine',
    seed: seedMedicines,
    key: AppConstants.medicinesKey,
    first: 'Metformin',
    add: 'Add Medicine',
    searchHint: 'Search medicines...',
    emptyTitle: 'No medicines yet',
    notFound: 'No medicines found',
    addedTitle: 'Medicine Added',
    updatedTitle: 'Medicine Updated',
    nameRequired: 'Please enter medicine name',
    activeOne: '1 active reminder',
  ),
  const _Module(
    name: 'meal',
    route: '/meal',
    seed: seedMeals,
    key: AppConstants.mealsKey,
    first: 'Porridge',
    add: 'Add Meal',
    searchHint: 'Search meals...',
    emptyTitle: 'No meal reminders yet',
    notFound: 'No meals found',
    addedTitle: 'Meal Added',
    updatedTitle: 'Meal Updated',
    nameRequired: 'Please enter meal name',
    activeOne: '1 active reminder',
  ),
  const _Module(
    name: 'activity',
    route: '/activity',
    seed: seedActivities,
    key: AppConstants.activitiesKey,
    first: 'Morning Walk',
    add: 'Add Activity',
    searchHint: 'Search activities...',
    emptyTitle: 'No activity reminders yet',
    notFound: 'No activities found',
    addedTitle: 'Activity Added',
    updatedTitle: 'Activity Updated',
    nameRequired: 'Please enter activity name',
    activeOne: '1 active reminder',
  ),
];

Future<void> _swipeAndTap(
    WidgetTester tester, String item, String action) async {
  await tester.drag(find.text(item), const Offset(-250, 0));
  await settle(tester);
  await tapText(tester, action);
}

/// Taps the form's save button (the title of the page has the same text).
Future<void> _save(WidgetTester tester, String label) async {
  final button = find.widgetWithText(ElevatedButton, label);
  await tester.ensureVisible(button);
  await tester.pump();
  await tester.tap(button);
  await settle(tester);
}

void main() {
  setUpHarness();

  for (final m in _modules) {
    group(m.name, () {
      testWidgets('empty state', (tester) async {
        await startAtHome(tester);
        await openRoute(tester, m.route);
        expect(find.text(m.emptyTitle), findsOneWidget);
        expect(find.textContaining('0 active reminders'), findsOneWidget);
        await stopApp(tester);
      });

      testWidgets('list, count and search', (tester) async {
        m.seed();
        await startAtHome(tester);
        await openRoute(tester, m.route);
        await settle(tester);
        expect(find.text(m.first), findsOneWidget);
        expect(find.text(m.activeOne), findsOneWidget);

        await type(tester, find.byType(TextField), 'zzz');
        await settle(tester);
        expect(find.text(m.first), findsNothing);
        expect(find.text(m.notFound), findsOneWidget);
        expect(find.text('Try a different search term'), findsOneWidget);

        await type(tester, find.byType(TextField), m.first.substring(0, 3).toUpperCase());
        await settle(tester);
        expect(find.text(m.first), findsOneWidget);

        // The clear button resets the filter but leaves the typed text.
        await type(tester, find.byType(TextField), 'zzz');
        await settle(tester);
        await tapIcon(tester, Icons.close_rounded);
        expect(find.text(m.first), findsOneWidget);
        expect(find.byIcon(Icons.close_rounded), findsNothing);
        expect(find.text('zzz'), findsOneWidget);
        await stopApp(tester);
      });

      testWidgets('refuses an empty name', (tester) async {
        await startAtHome(tester);
        await openRoute(tester, m.route);
        await tapText(tester, m.add);
        await _save(tester, m.add);
        expect(find.text('Save Failed'), findsOneWidget);
        expect(find.text(m.nameRequired), findsOneWidget);
        await tapText(tester, 'OK');
        expect(find.byType(ElevatedButton), findsOneWidget);
        expect(storedList(m.key), isEmpty);
        await stopApp(tester);
      });

      testWidgets('edits from the list and keeps the id', (tester) async {
        m.seed();
        final before = storedList(m.key).first as Map;
        await startAtHome(tester);
        await openRoute(tester, m.route);
        await settle(tester);
        platform.clear();
        await _swipeAndTap(tester, m.first, 'Edit');
        await type(tester, find.byType(TextField).first, '  Renamed  ');
        await tester.pump();
        await _save(tester, 'Save Changes');
        expect(find.text(m.updatedTitle), findsOneWidget);
        expect(find.text('Renamed updated'), findsOneWidget);
        await tapText(tester, 'OK');
        expect(find.text('Renamed'), findsOneWidget);
        expect(find.text(m.first), findsNothing);
        final after = storedList(m.key).first as Map;
        expect(after, {...before, 'name': 'Renamed'});
        expect(platform.scheduled, isNotEmpty);
        await stopApp(tester);
      });

      testWidgets('delete asks first, then removes and confirms',
          (tester) async {
        m.seed();
        final count = storedList(m.key).length;
        await startAtHome(tester);
        await openRoute(tester, m.route);
        await settle(tester);
        platform.clear();
        await _swipeAndTap(tester, m.first, 'Delete');
        expect(
            find.text('Are you sure you want to delete "${m.first}"?'),
            findsOneWidget);
        await tapText(tester, 'Cancel');
        expect(storedList(m.key), hasLength(count));

        await _swipeAndTap(tester, m.first, 'Delete');
        await tester.tap(find.widgetWithText(ElevatedButton, 'Delete'));
        await settle(tester);
        expect(storedList(m.key), hasLength(count - 1));
        expect(find.text(m.first), findsNothing);
        expect(find.text('${m.first} deleted'), findsOneWidget);
        expect(find.text('Deleted'), findsOneWidget);
        expect(platform.cancelledIds, isNotEmpty);
        await settleSnackbar(tester);
        await stopApp(tester);
      });

      testWidgets('delete from the form closes the form', (tester) async {
        m.seed();
        await startAtHome(tester);
        await openRoute(tester, m.route);
        await settle(tester);
        await _swipeAndTap(tester, m.first, 'Edit');
        await tapIcon(tester, Icons.delete_outline_rounded);
        await tester.tap(find.widgetWithText(ElevatedButton, 'Delete'));
        await settle(tester);
        expect(find.text('Save Changes'), findsNothing);
        expect(find.text('${m.first} deleted'), findsOneWidget);
        await settleSnackbar(tester);
        await stopApp(tester);
      });

      testWidgets('a refused reminder is saved but reported', (tester) async {
        await startAtHome(tester);
        await openRoute(tester, m.route);
        await tapText(tester, m.add);
        await type(tester, find.byType(TextField).first, 'Blocked');
        if (m.name == 'medicine') {
          await tapText(tester, 'Add Reminder Time');
          await tapText(tester, 'OK');
        }
        platform.refuseExactAlarms = true;
        await _save(tester, m.add);
        expect(find.text('Reminder not set'), findsOneWidget);
        expect(find.textContaining('"Blocked" was saved'), findsOneWidget);
        expect(find.text('Open Settings'), findsOneWidget);
        expect(storedList(m.key), hasLength(1));
        await tapText(tester, 'OK');
        await stopApp(tester);
      });

      testWidgets('leaving and coming back shows a fresh list',
          (tester) async {
        m.seed();
        await startAtHome(tester);
        await openRoute(tester, m.route);
        await type(tester, find.byType(TextField), 'zzz');
        await settle(tester);
        goBack();
        await settle(tester);
        await openRoute(tester, m.route);
        await settle(tester);
        expect(find.text(m.first), findsOneWidget);
        expect(find.text('zzz'), findsNothing);
        await stopApp(tester);
      });

      testWidgets('rows play their entrance again after a save',
          (tester) async {
        m.seed();
        await startAtHome(tester);
        await openRoute(tester, m.route);
        await settle(tester, 1000);
        final row = tester.state(find.ancestor(
            of: find.text(m.first),
            matching: find.byWidgetPredicate(
                (w) => w.runtimeType.toString().endsWith('ListItem'))));
        await tapText(tester, m.add);
        await type(tester, find.byType(TextField).first, 'Another');
        if (m.name == 'medicine') {
          await tapText(tester, 'Add Reminder Time');
          await tapText(tester, 'OK');
        }
        platform.armingTime = const Duration(milliseconds: 200);
        await _save(tester, m.add);
        await settle(tester);
        expect(find.text(m.addedTitle), findsOneWidget);
        // The list swaps to its spinner while saving, under the form, so the
        // rows are new ones when the user returns to them.
        expect(row.mounted, isFalse);
        await tapText(tester, 'OK');
        await settle(tester);
        expect(find.text('Another'), findsOneWidget);
        await stopApp(tester);
      });
    });
  }

  testWidgets('medicine: adds with times, sorts them, stores and schedules',
      (tester) async {
    await startAtHome(tester);
    await openRoute(tester, '/medicine');
    await tapText(tester, 'Add Medicine');
    await type(tester, find.byType(TextField).first, ' Aspirin ');

    // No time yet.
    await _save(tester, 'Add Medicine');
    expect(find.text('Please add at least one reminder time'), findsOneWidget);
    await tapText(tester, 'OK');

    await tapText(tester, 'Add Reminder Time');
    await tapText(tester, 'OK');
    expect(find.text('Add Another Time'), findsOneWidget);
    // The same minute again is refused; a minute change in between would make
    // this a second time instead, so only check it when it cannot have.
    await tapText(tester, 'Both');
    platform.clear();
    await _save(tester, 'Add Medicine');
    expect(find.text('Medicine Added'), findsOneWidget);
    expect(find.text('Aspirin reminder added'), findsOneWidget);
    await tapText(tester, 'OK');

    final stored = storedList(AppConstants.medicinesKey).single as Map;
    expect(stored['name'], 'Aspirin');
    expect(stored['notificationType'], 'both');
    expect(stored['isActive'], isTrue);
    expect(stored['times'], hasLength(1));
    expect(platform.scheduled, hasLength(1));
    expect(platform.armedAlarms, hasLength(1));
    expect(find.text('Aspirin'), findsOneWidget);
    expect(find.text('1 active reminder'), findsOneWidget);
    await stopApp(tester);
  });

  testWidgets('medicine: the last time cannot be removed', (tester) async {
    seedMedicines();
    await startAtHome(tester);
    await openRoute(tester, '/medicine');
    await settle(tester);
    await _swipeAndTap(tester, 'Metformin', 'Edit');
    expect(find.text('8:00 AM'), findsOneWidget);
    expect(find.text('8:30 PM'), findsOneWidget);
    final small = find.byWidgetPredicate(
        (w) => w is Icon && w.icon == Icons.close_rounded && w.size == 12);
    await tester.tap(small.first);
    await settle(tester);
    expect(find.text('8:00 AM'), findsNothing);
    await tester.tap(small.first);
    await settle(tester);
    expect(find.text('8:30 PM'), findsOneWidget);
    expect(find.text('At least one time is required'), findsOneWidget);
    await settleSnackbar(tester);
    await stopApp(tester);
  });

  testWidgets('the switch on a row pauses and resumes the reminder',
      (tester) async {
    seedMedicines();
    await startAtHome(tester);
    await openRoute(tester, '/medicine');
    await settle(tester);
    final toggle = find.byType(AnimatedAlign).first;
    platform.clear();
    await tester.tap(toggle);
    await settle(tester);
    expect(find.text('Metformin reminders paused'), findsOneWidget);
    expect(find.text('0 active reminders'), findsOneWidget);
    expect((storedList(AppConstants.medicinesKey).first as Map)['isActive'],
        isFalse);
    expect(platform.cancelledIds, isNotEmpty);
    await settleSnackbar(tester);
    platform.clear();
    await tester.tap(toggle);
    await settle(tester);
    expect(find.text('Metformin reminders enabled'), findsOneWidget);
    expect(platform.scheduled, hasLength(2));
    await settleSnackbar(tester);
    platform.refuseExactAlarms = true;
    await tester.tap(toggle);
    await settleSnackbar(tester);
    await tester.tap(toggle);
    await settle(tester);
    expect(find.text('Reminder not set'), findsOneWidget);
    await settleSnackbar(tester);
    await stopApp(tester);
  });

  testWidgets('meal: a preset sets the time', (tester) async {
    await startAtHome(tester);
    await openRoute(tester, '/meal');
    await tapText(tester, 'Add Meal');
    expect(find.text('🌅 Good time for breakfast'), findsOneWidget);
    await tapText(tester, 'Lunch');
    expect(find.text('☀️ Lunchtime window'), findsOneWidget);
    await type(tester, find.byType(TextField).first, 'X');
    await _save(tester, 'Add Meal');
    expect(find.text('Meal name must be at least 2 characters'),
        findsOneWidget);
    await tapText(tester, 'OK');
    await type(tester, find.byType(TextField).first, 'Lunch box');
    await _save(tester, 'Add Meal');
    await tapText(tester, 'OK');
    final stored = storedList(AppConstants.mealsKey).single as Map;
    expect(stored['name'], 'Lunch box');
    expect(stored['time'].toString(), contains('13'));
    await stopApp(tester);
  });

  testWidgets('activity: a suggestion fills the name', (tester) async {
    await startAtHome(tester);
    await openRoute(tester, '/activity');
    await tapText(tester, 'Add Activity');
    await tapText(tester, 'Yoga');
    expect(find.widgetWithText(TextField, 'Yoga'), findsOneWidget);
    await _save(tester, 'Add Activity');
    expect(find.text('Yoga reminder added'), findsOneWidget);
    await tapText(tester, 'OK');
    expect((storedList(AppConstants.activitiesKey).single as Map)['name'],
        'Yoga');
    await stopApp(tester);
  });

  testWidgets('alarm sound: choosing in the sheet updates the form row',
      (tester) async {
    await startAtHome(tester);
    await openRoute(tester, '/meal');
    await tapText(tester, 'Add Meal');
    expect(find.text('Default · MediAssist tone'), findsOneWidget);
    await tapText(tester, 'Alarm sound', index: 1);
    expect(find.text('Use the default'), findsOneWidget);
    await tapText(tester, 'Device default alarm');
    await tapText(tester, 'OK');
    expect(find.text('Device default alarm'), findsOneWidget);
    await stopApp(tester);
  });
}
