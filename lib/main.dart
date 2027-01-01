import 'dart:async';
import 'package:alarm/alarm.dart';
import 'package:alarm/utils/alarm_set.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:get_storage/get_storage.dart';

import 'app.dart';
import 'core/constants/app_constants.dart';
import 'core/localization/app_locales.dart';
import 'core/localization/translator.dart';
import 'core/services/alarm_sound_service.dart';
import 'core/services/notification_service.dart';
import 'core/widgets/alarm_ringing_dialog.dart';

// ─── Alarm stream subscription (top-level — survives navigation) ─────────────
StreamSubscription<AlarmSet>? _alarmRingingSubscription;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Android 15 forces edge-to-edge for targetSdk 35 regardless of what we ask
  // for. Opting in explicitly means every Android version renders the same way,
  // instead of only Android 15+ users seeing content behind the system bars.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );

  // ── Init BOTH storage boxes (data + settings) ──────────────────────────────
  await GetStorage.init();
  await GetStorage.init(AppConstants.settingsBoxName);

  // ── Language ───────────────────────────────────────────────────────────────
  // `.tr` returns the raw key until this is set, and `NotificationService`
  // names its notification channels during `initialize()` just below — names
  // the user sees in Android's own settings.
  Translator.locale = AppLocales.initial.locale;
  Translator.fallbackLocale = AppLocales.fallback.locale;

  // ── Notifications (also resolves the device timezone) ──────────────────────
  await NotificationService.initialize();

  // ── Alarm package ──────────────────────────────────────────────────────────
  await Alarm.init();

  // ── Alarm ringing listener ─────────────────────────────────────────────────
  _setupAlarmRingingListener();

  runApp(const MediAssistApp());
}

// ─── Alarm ringing listener ───────────────────────────────────────────────────
void _setupAlarmRingingListener() {
  _alarmRingingSubscription?.cancel();
  _alarmRingingSubscription = Alarm.ringing.listen((AlarmSet alarmSet) async {
    if (alarmSet.alarms.isEmpty) return;
    debugPrint(
        '🔔 Alarm(s) ringing: ${alarmSet.alarms.map((a) => a.id).toList()}');
    // Never arm tomorrow's alarm from here: it has the same ID, and setting an
    // ID that is ringing stops the ring. The dialog's Stop and Snooze re-arm
    // it, and so does DailyAlarmRearmReceiver two minutes after the ring.
    //
    // If the user chose to follow silent mode and the phone is silent, the
    // native SilentModeGate has already stopped these, so don't show a dialog
    // for an alarm that isn't ringing.
    if (await AlarmSoundService.shouldSilenceAlarms()) return;
    alarmSet.alarms.forEach(showAlarmRingingDialog);
  });
}
