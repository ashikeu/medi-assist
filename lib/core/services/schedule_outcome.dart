import 'package:flutter/services.dart';

/// Why a reminder could not be armed with the OS.
///
/// Arming failures used to end at a `debugPrint`. The save itself succeeded,
/// so the user was told "Medicine added" and found out at the dose they
/// missed — the worst way for this app to fail. Every schedule path now
/// returns one of these instead, `null` meaning the reminder is armed.
///
/// Only failures the *user* can act on are distinguished. Android dropping a
/// notification because the app is blocked is not in here: that never throws,
/// and the permission banner on the dashboard already says so.
enum ScheduleFailure {
  /// Android refused an exact alarm — "Alarms & reminders" is off for the app.
  /// `flutter_local_notifications` throws `exact_alarms_not_permitted` for
  /// this; the `alarm` plugin surfaces it as a `SecurityException`.
  exactAlarms,

  /// Notifications are blocked for the app, and the plugin said so outright.
  notifications,

  /// Anything else — the plugin threw, the OS is out of alarm slots, a custom
  /// sound could not be read.
  unknown;

  /// The translation key of the sentence shown to the user.
  String get messageKey => switch (this) {
        ScheduleFailure.exactAlarms => 'reminder_failed_exact_alarms',
        ScheduleFailure.notifications => 'reminder_failed_notifications',
        ScheduleFailure.unknown => 'reminder_failed_unknown',
      };
}

/// Maps whatever a scheduling plugin threw onto something worth telling the
/// user. Unrecognised errors are [ScheduleFailure.unknown] rather than
/// swallowed — a reminder that did not arm is worth saying out loud even when
/// the app cannot explain why.
ScheduleFailure classifyScheduleError(Object error) {
  if (error is PlatformException) {
    final code = error.code.toLowerCase();
    final message = (error.message ?? '').toLowerCase();
    if (code.contains('exact_alarm') ||
        code.contains('exact_alarms') ||
        message.contains('exact alarm')) {
      return ScheduleFailure.exactAlarms;
    }
    if (code.contains('notification') && code.contains('permission')) {
      return ScheduleFailure.notifications;
    }
  }
  // The `alarm` plugin lets the platform's own SecurityException through for a
  // denied exact alarm rather than wrapping it in a coded PlatformException.
  if (error.toString().toLowerCase().contains('securityexception')) {
    return ScheduleFailure.exactAlarms;
  }
  return ScheduleFailure.unknown;
}
