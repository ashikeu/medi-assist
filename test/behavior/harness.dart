import 'dart:convert';
import 'dart:io';

import 'package:alarm/alarm.dart';
import 'package:alarm/src/generated/platform_bindings.g.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:medi_assist/app.dart';
import 'package:medi_assist/core/constants/app_constants.dart';
import 'package:medi_assist/core/services/notification_service.dart';
import 'package:medi_assist/models/activity_model.dart';
import 'package:medi_assist/models/meal_model.dart';
import 'package:medi_assist/models/medical_record_model.dart';
import 'package:medi_assist/models/medicine_model.dart';
import 'package:medi_assist/models/repeat_reminder_model.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

import 'shell_adapter.dart';

/// Drives the real app, from splash to screen, with only the platform side
/// faked. Nothing here (or in the tests) names the state-management library,
/// apart from `shell_adapter.dart` — so the same tests describe the app before
/// and after a change of library.
class FakeAndroid {
  final List<MethodCall> notifications = [];
  final List<MethodCall> dailyAlarms = [];
  final List<MethodCall> sound = [];
  final List<AlarmSettingsWire> armedAlarms = [];
  final List<int> stoppedAlarms = [];

  /// When set, arming a notification throws what Android throws.
  bool refuseExactAlarms = false;
  bool permissionsGranted = true;

  /// How long Android takes to arm one notification. On a phone it is several
  /// frames, long enough for the screen to show that a save is in progress.
  Duration armingTime = Duration.zero;
  Map<String, Object?> bootStatus = {'status': 'ok', 'bootAt': 1};
  Object? location;

  Iterable<MethodCall> get scheduled =>
      notifications.where((c) => c.method == 'zonedSchedule');
  Iterable<int> get scheduledIds =>
      scheduled.map((c) => (c.arguments as Map)['id'] as int);
  Iterable<int> get cancelledIds => notifications
      .where((c) => c.method == 'cancel')
      .map((c) => (c.arguments as Map)['id'] as int);

  void clear() {
    notifications.clear();
    dailyAlarms.clear();
    sound.clear();
    armedAlarms.clear();
    stoppedAlarms.clear();
  }
}

late FakeAndroid platform;

GetStorage get dataBox => GetStorage();
GetStorage get settingsBox => GetStorage(AppConstants.settingsBoxName);

late Directory _docs;

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

void _mock(String channel, Future<Object?>? Function(MethodCall) handler,
    [MethodCodec codec = const StandardMethodCodec()]) {
  _messenger.setMockMethodCallHandler(MethodChannel(channel, codec), handler);
}

/// Call once at the top of a test file's `main()`.
void setUpHarness() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    await _loadFont();
    _docs = Directory.systemTemp.createTempSync('medi_assist_test');
    _mock('plugins.flutter.io/path_provider', (_) async => _docs.path);
    await GetStorage.init();
    await GetStorage.init(AppConstants.settingsBoxName);
    // Done here rather than per test: the plugin keeps its initialisation
    // future in a static, and one created inside a test's fake-time zone never
    // completes for the next test.
    platform = FakeAndroid();
    SharedPreferences.setMockInitialValues({});
    _installMocks();
    await Alarm.init();
  });

  setUp(() async {
    platform = FakeAndroid();
    dataBox.erase();
    settingsBox.erase();
    // A returning user, unless the test says otherwise.
    settingsBox.write(AppConstants.permissionAskedKey, true);
    settingsBox.write(AppConstants.firstLaunchKey, false);
    _installMocks();
  });
}

/// The default test font draws every glyph as a wide square, which overflows
/// rows that fit on a phone.
Future<void> _loadFont() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  final dir = '$root/bin/cache/artifacts/material_fonts';
  final loader = FontLoader('Roboto');
  for (final weight in ['Regular', 'Medium', 'Bold', 'Black', 'Light']) {
    final file = File('$dir/Roboto-$weight.ttf');
    loader.addFont(file
        .readAsBytes()
        .then((bytes) => ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void _installMocks() {
  final p = platform;
  _mock('plugins.flutter.io/path_provider', (_) async => _docs.path);
  _mock('dexterous.com/flutter/local_notifications', (call) async {
    p.notifications.add(call);
    switch (call.method) {
      case 'initialize':
        return true;
      case 'zonedSchedule':
        if (p.armingTime > Duration.zero) await Future.delayed(p.armingTime);
        if (p.refuseExactAlarms) {
          throw PlatformException(code: 'exact_alarms_not_permitted');
        }
        return null;
      case 'pendingNotificationRequests':
        return <Map<Object?, Object?>>[];
      case 'canScheduleExactNotifications':
      case 'areNotificationsEnabled':
        return p.permissionsGranted;
    }
    return null;
  });
  _mock('flutter_timezone', (_) async => 'Asia/Dhaka');
  _mock('flutter.baseflow.com/permissions/methods', (call) async {
    final status = p.permissionsGranted ? 1 : 0;
    return switch (call.method) {
      'checkPermissionStatus' => status,
      'requestPermissions' => {
          for (final id in call.arguments as List) id: status,
        },
      _ => true,
    };
  });
  const app = 'com.softechlimited.medi_assist_app';
  _mock('$app/daily_alarms', (call) async {
    p.dailyAlarms.add(call);
    return null;
  });
  _mock('$app/sound', (call) async {
    p.sound.add(call);
    return call.method == 'shouldSilenceAlarms' ? false : null;
  });
  _mock('$app/boot_health',
      (call) async => call.method == 'status' ? p.bootStatus : true);
  _mock('$app/location', (_) async => p.location);

  void alarm(String method, Object? Function(List<Object?> args) reply) {
    _messenger.setMockDecodedMessageHandler<Object?>(
      BasicMessageChannel<Object?>(
          'dev.flutter.pigeon.alarm.AlarmApi.$method',
          AlarmApi.pigeonChannelCodec),
      (message) async => <Object?>[reply((message as List<Object?>?) ?? [])],
    );
  }

  alarm('setAlarm', (a) {
    p.armedAlarms.add(a.first! as AlarmSettingsWire);
    return null;
  });
  alarm('stopAlarm', (a) {
    p.stoppedAlarms.add(a.first! as int);
    return null;
  });
  alarm('stopAll', (_) => null);
  alarm('isRinging', (_) => false);
  alarm('getAlarmState', (_) => AlarmStateWire.inactive);
  alarm('setWarningNotificationOnKill', (_) => null);
  alarm('disableWarningNotificationOnKill', (_) => null);
  alarm('getPendingAlarmEvents', (_) => <Object?>[]);
  alarm('acknowledgeAlarmEvent', (_) => null);
}

void Function(FlutterErrorDetails)? _flutterOnError;

/// Lets through messages Flutter prints in debug builds about things the app
/// has always done, so that they do not hide a real failure:
///  * a SwitchListTile inside a coloured Container (prayer screens);
///  * a row a few pixels too wide with this machine's copy of Roboto.
void _allowKnownNotices() {
  final original = _flutterOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    final text = details.exceptionAsString();
    if (text.contains('ListTile') || text.contains('overflowed by')) return;
    original?.call(details);
  };
}

/// Starts the app the way `main()` does and stops on the splash screen.
Future<void> startApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  addTearDown(disposeShell);

  _allowKnownNotices();
  seedShell();
  await NotificationService.initialize();
  await tester.pumpWidget(rootWidget());
}

/// Starts the app and waits for the dashboard.
Future<void> startAtHome(WidgetTester tester) async {
  await startApp(tester);
  await settle(tester, 4500);
  expect(find.byType(MediAssistApp), findsOneWidget);
}

/// Ends a test: closes the app and lets anything still timed run out.
Future<void> stopApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.runAsync(Alarm.stopAll);
  await settle(tester, 300);
  await tester.pump(const Duration(seconds: 10));
  FlutterError.onError = _flutterOnError;
}

/// One frame, 50 ms later — and a turn of the real event loop, which futures
/// created in `setUpAll` (the alarm plugin's storage) and file access need.
Future<void> step(WidgetTester tester) async {
  await turn(tester);
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> turn(WidgetTester tester) async {
  // Saving one item awaits dozens of such futures in a row.
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.idle();
  }
}

/// Pumps long enough for a page or dialog transition, without waiting for
/// endless animations to stop.
Future<void> settle(WidgetTester tester, [int milliseconds = 600]) async {
  for (var t = 0; t < milliseconds; t += 50) {
    await step(tester);
  }
}

/// Waits out a snackbar completely (slide in, 3 s, slide out).
Future<void> settleSnackbar(WidgetTester tester) => settle(tester, 6000);

Future<void> tapText(WidgetTester tester, String text, {int index = 0}) async {
  final target = find.text(text).at(index);
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await settle(tester);
}

/// Types and waits: a focused field scrolls itself into view a moment later,
/// which would move whatever is tapped next.
Future<void> type(WidgetTester tester, Finder field, String text) async {
  await tester.enterText(field, text);
  await settle(tester);
}

Future<void> tapIcon(WidgetTester tester, IconData icon,
    {int index = 0}) async {
  await tester.tap(find.byIcon(icon).at(index));
  await settle(tester);
}

Future<void> openRoute(WidgetTester tester, String route,
    {Object? arguments}) async {
  goTo(route, arguments: arguments);
  await settle(tester);
}

/// The stored value as it would be read back after a restart.
List<dynamic> storedList(String key) =>
    jsonDecode(jsonEncode(dataBox.read<List>(key) ?? [])) as List;

/// All text on screen, in paint order.
List<String> textOnScreen(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '')
    .toList();

// ─── Fixtures ────────────────────────────────────────────────────────────────

final _created = DateTime(2026, 1, 2, 3, 4, 5);

void seedMedicines([List<Medicine>? items]) => dataBox.write(
      AppConstants.medicinesKey,
      (items ??
              [
                Medicine(
                  id: 'med-1',
                  name: 'Metformin',
                  times: const [
                    TimeOfDay(hour: 8, minute: 0),
                    TimeOfDay(hour: 20, minute: 30),
                  ],
                  notificationType: AppConstants.notifTypeNotification,
                  createdAt: _created,
                ),
                Medicine(
                  id: 'med-2',
                  name: 'Aspirin',
                  times: const [TimeOfDay(hour: 9, minute: 15)],
                  notificationType: AppConstants.notifTypeAlarm,
                  isActive: false,
                  createdAt: _created,
                ),
              ])
          .map((e) => e.toJson())
          .toList(),
    );

void seedMeals() => dataBox.write(
      AppConstants.mealsKey,
      [
        Meal(
          id: 'meal-1',
          name: 'Porridge',
          time: const TimeOfDay(hour: 8, minute: 0),
          notificationType: AppConstants.notifTypeNotification,
          createdAt: _created,
        ),
        Meal(
          id: 'meal-2',
          name: 'Supper',
          time: const TimeOfDay(hour: 20, minute: 0),
          notificationType: AppConstants.notifTypeBoth,
          isActive: false,
          createdAt: _created,
        ),
      ].map((e) => e.toJson()).toList(),
    );

void seedActivities() => dataBox.write(
      AppConstants.activitiesKey,
      [
        Activity(
          id: 'act-1',
          name: 'Morning Walk',
          time: const TimeOfDay(hour: 6, minute: 30),
          notificationType: AppConstants.notifTypeNotification,
          createdAt: _created,
        ),
      ].map((e) => e.toJson()).toList(),
    );

void seedRepeat() => dataBox.write(
      AppConstants.repeatRemindersKey,
      [
        RepeatReminder(
          id: 'rep-1',
          title: 'Drink water',
          intervalMinutes: 60,
          startTime: const TimeOfDay(hour: 9, minute: 0),
          endTime: const TimeOfDay(hour: 12, minute: 0),
          notificationType: AppConstants.notifTypeNotification,
          createdAt: _created,
        ),
      ].map((e) => e.toJson()).toList(),
    );

void seedRecords() {
  final now = DateTime.now();
  dataBox.write(
    AppConstants.medicalRecordsKey,
    [
      MedicalRecord(
        id: 'rec-1',
        type: AppConstants.recordTemperature,
        category: AppConstants.temperatureCategories.first,
        result: '37',
        dateTime: DateTime(now.year, now.month, 1, 10),
      ),
      MedicalRecord(
        id: 'rec-2',
        type: AppConstants.recordWeight,
        category: AppConstants.weightCategories.first,
        result: '70',
        dateTime: DateTime(now.year, now.month, 1, 11),
      ),
    ].map((e) => e.toJson()).toList(),
  );
}
