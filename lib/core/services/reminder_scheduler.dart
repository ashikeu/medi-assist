import 'package:alarm/alarm.dart';
import 'package:flutter/foundation.dart';
import '../../models/medicine_model.dart';
import '../../models/meal_model.dart';
import '../../models/activity_model.dart';
import '../../models/prayer_reminder_model.dart';
import '../../models/repeat_reminder_model.dart';
import '../constants/app_constants.dart';
import '../localization/localized_digits.dart';
import '../utils/time_utils.dart';
import 'alarm_service.dart';
import 'notification_service.dart';
import 'prayer_service.dart';
import 'schedule_outcome.dart';
import 'storage_service.dart';
import '../localization/translator.dart';

/// Central scheduler — single entry point for all reminder scheduling.
/// Routes each item to notification/alarm/both based on notificationType.
///
/// Every schedule method **arms first and clears afterwards**, never the other
/// way round. Re-using a notification or alarm ID replaces the schedule that
/// already holds it, so arming is idempotent on its own — and that leaves no
/// instant where a live reminder has been cancelled but not yet re-armed.
///
/// That window is what used to lose reminders. A full sweep runs on every
/// resume, it is not quick, and Android kills the isolate the moment the user
/// swipes the app out of recents: everything the sweep had cancelled but not
/// yet re-armed stayed cancelled, with nothing to bring it back until the user
/// found "Reschedule all reminders" in Settings. Cancelling is therefore only
/// ever applied to what an item does *not* use — the slots of a time it no
/// longer has, the channel it is no longer scheduled on, or the item itself
/// once it is deleted or switched off.
class ReminderScheduler {
  ReminderScheduler._();

  /// A medicine can hold at most this many reminder times. The notification and
  /// alarm ID for slot `i` is `base + i`, and bases are spaced 10 apart, so
  /// allowing an 11th time would collide with the next medicine's block.
  static const int maxMedicineTimes = 10;

  // ════════════════════════════════════════════════════════════════
  // ─── MEDICINE ────────────────────────────────────────────────────
  // ════════════════════════════════════════════════════════════════

  /// Returns `null` once the medicine's reminders are armed, or why they are
  /// not — which the caller is expected to put in front of the user. Saving a
  /// medicine whose reminder never armed and reporting it as a success is the
  /// one failure this app must not have.
  static Future<ScheduleFailure?> scheduleMedicine(Medicine medicine) async {
    // Nothing to arm — drop whatever this medicine had and stop.
    if (!medicine.isActive ||
        medicine.notificationType == AppConstants.notifTypeNone ||
        medicine.times.isEmpty) {
      await cancelMedicine(medicine);
      return null;
    }

    final notifBaseId = _medicineNotifBase(medicine.id);
    final alarmBaseId = _medicineAlarmBase(medicine.id);
    final type = medicine.notificationType;
    final usesNotification = type == AppConstants.notifTypeNotification ||
        type == AppConstants.notifTypeBoth;
    final usesAlarm = type == AppConstants.notifTypeAlarm ||
        type == AppConstants.notifTypeBoth;

    ScheduleFailure? failure;
    try {
      if (usesNotification) {
        failure ??= await NotificationService.to.scheduleMedicineNotifications(
          medicineId: medicine.id,
          medicineName: medicine.name,
          times: medicine.times,
          baseId: notifBaseId,
        );
      }

      if (usesAlarm) {
        final alarmFailure = await AlarmService.to.scheduleMedicineAlarms(
          medicineId: medicine.id,
          medicineName: medicine.name,
          times: medicine.times,
          baseAlarmId: alarmBaseId,
          sound: medicine.alarmSound,
        );
        failure ??= alarmFailure;
      }

      debugPrint(
          '✅ Medicine "${medicine.name}" scheduled ($type, ${medicine.times.length} time(s))');
    } catch (e) {
      debugPrint('❌ Failed to schedule medicine "${medicine.name}": $e');
      failure ??= classifyScheduleError(e);
    }

    // Afterwards, and only what this medicine no longer uses — see the note
    // on the class.
    await _cancelMedicineSlots(
      medicine.id,
      fromNotifSlot: usesNotification ? medicine.times.length : 0,
      fromAlarmSlot: usesAlarm ? medicine.times.length : 0,
    );

    return failure;
  }

  static Future<void> cancelMedicine(Medicine medicine) =>
      _cancelMedicineSlots(medicine.id);

  /// Cancels this medicine's reminder slots from [fromNotifSlot] /
  /// [fromAlarmSlot] up to [maxMedicineTimes].
  ///
  /// The whole block is swept rather than `medicine.times.length` entries:
  /// once a time has been removed the old count is gone, so sweeping only the
  /// current one leaves the dropped time ringing for good.
  static Future<void> _cancelMedicineSlots(
    String medicineId, {
    int fromNotifSlot = 0,
    int fromAlarmSlot = 0,
  }) async {
    final notifBase = _medicineNotifBase(medicineId);
    final alarmBase = _medicineAlarmBase(medicineId);
    for (var i = fromNotifSlot; i < maxMedicineTimes; i++) {
      await _cancelNotification(notifBase + i);
    }
    for (var i = fromAlarmSlot; i < maxMedicineTimes; i++) {
      await _cancelAlarm(alarmBase + i);
    }
  }

  // ════════════════════════════════════════════════════════════════
  // ─── MEAL ────────────────────────────────────────────────────────
  // ════════════════════════════════════════════════════════════════

  /// Returns `null` once the meal's reminder is armed, or why it is not.
  static Future<ScheduleFailure?> scheduleMeal(Meal meal) async {
    if (!meal.isActive || meal.notificationType == AppConstants.notifTypeNone) {
      await cancelMeal(meal);
      return null;
    }

    final notifId = _mealNotifId(meal.id);
    final alarmId = _mealAlarmId(meal.id);
    final type = meal.notificationType;
    final usesNotification = type == AppConstants.notifTypeNotification ||
        type == AppConstants.notifTypeBoth;
    final usesAlarm = type == AppConstants.notifTypeAlarm ||
        type == AppConstants.notifTypeBoth;

    ScheduleFailure? failure;
    try {
      if (usesNotification) {
        failure ??= await NotificationService.to.scheduleMealNotification(
          mealId: meal.id,
          mealName: meal.name,
          time: meal.time,
          notifId: notifId,
        );
      }

      if (usesAlarm) {
        final alarmFailure = await AlarmService.to.scheduleMealAlarm(
          mealId: meal.id,
          mealName: meal.name,
          time: meal.time,
          alarmId: alarmId,
          sound: meal.alarmSound,
        );
        failure ??= alarmFailure;
      }

      debugPrint('✅ Meal "${meal.name}" scheduled ($type)');
    } catch (e) {
      debugPrint('❌ Failed to schedule meal "${meal.name}": $e');
      failure ??= classifyScheduleError(e);
    }

    // Afterwards, and only the channel this meal is no longer scheduled on.
    if (!usesNotification) await _cancelNotification(notifId);
    if (!usesAlarm) await _cancelAlarm(alarmId);

    return failure;
  }

  static Future<void> cancelMeal(Meal meal) async {
    await _cancelNotification(_mealNotifId(meal.id));
    await _cancelAlarm(_mealAlarmId(meal.id));
  }

  // ════════════════════════════════════════════════════════════════
  // ─── ACTIVITY ────────────────────────────────────────────────────
  // ════════════════════════════════════════════════════════════════

  /// Returns `null` once the activity's reminder is armed, or why it is not.
  static Future<ScheduleFailure?> scheduleActivity(Activity activity) async {
    if (!activity.isActive ||
        activity.notificationType == AppConstants.notifTypeNone) {
      await cancelActivity(activity);
      return null;
    }

    final notifId = _activityNotifId(activity.id);
    final alarmId = _activityAlarmId(activity.id);
    final type = activity.notificationType;
    final usesNotification = type == AppConstants.notifTypeNotification ||
        type == AppConstants.notifTypeBoth;
    final usesAlarm = type == AppConstants.notifTypeAlarm ||
        type == AppConstants.notifTypeBoth;

    ScheduleFailure? failure;
    try {
      if (usesNotification) {
        failure ??= await NotificationService.to.scheduleActivityNotification(
          activityId: activity.id,
          activityName: activity.name,
          time: activity.time,
          notifId: notifId,
        );
      }

      if (usesAlarm) {
        final alarmFailure = await AlarmService.to.scheduleActivityAlarm(
          activityId: activity.id,
          activityName: activity.name,
          time: activity.time,
          alarmId: alarmId,
          sound: activity.alarmSound,
        );
        failure ??= alarmFailure;
      }

      debugPrint('✅ Activity "${activity.name}" scheduled ($type)');
    } catch (e) {
      debugPrint('❌ Failed to schedule activity "${activity.name}": $e');
      failure ??= classifyScheduleError(e);
    }

    // Afterwards, and only the channel this activity is no longer on.
    if (!usesNotification) await _cancelNotification(notifId);
    if (!usesAlarm) await _cancelAlarm(alarmId);

    return failure;
  }

  static Future<void> cancelActivity(Activity activity) async {
    await _cancelNotification(_activityNotifId(activity.id));
    await _cancelAlarm(_activityAlarmId(activity.id));
  }

  // ════════════════════════════════════════════════════════════════
  // ─── CANCEL HELPERS ──────────────────────────────────────────────
  // ════════════════════════════════════════════════════════════════
  //
  // Cancelling is best-effort everywhere. A failure here costs a stale
  // reminder, which is noise; letting it propagate would abort the sweep that
  // is arming all the others, which costs the user a dose.

  static Future<void> _cancelNotification(int id) async {
    try {
      await NotificationService.to.cancelNotification(id);
    } catch (e) {
      debugPrint('⚠️ Cancel notification $id warning: $e');
    }
  }

  static Future<void> _cancelAlarm(int id) async {
    try {
      await AlarmService.to.cancelAlarm(id);
    } catch (e) {
      debugPrint('⚠️ Cancel alarm $id warning: $e');
    }
  }

  // ════════════════════════════════════════════════════════════════
  // ─── PRAYER ──────────────────────────────────────────────────────
  // ════════════════════════════════════════════════════════════════
  //
  // Every other module schedules one daily-repeating reminder per item,
  // because its time is a fixed hour and minute. Prayer times are not: they
  // move by a minute or two every day and depend on the location and the
  // calculation method. So the prayer module schedules a rolling *horizon* of
  // one-off firings and refills it whenever the app runs — which is on every
  // launch and every resume, via `rescheduleAllFromStorage`.

  /// How many days of one-off notifications are kept armed.
  ///
  /// Short, because each day costs its own notification ID and Android caps
  /// how many a single app may have pending. Anyone who opens the app even
  /// once a week never notices the edge.
  static const int prayerNotificationHorizonDays = 7;

  /// How many days of alarm firings are pushed to the native store.
  ///
  /// Much longer, because those cost one stored timestamp each and only ever
  /// one outstanding OS alarm — the native sweep arms them one at a time. A
  /// phone whose owner does not open the app for a month still gets the adhan.
  static const int prayerAlarmHorizonDays = 45;

  /// Re-arms every prayer reminder from storage.
  ///
  /// Cancel-before-schedule like the rest of the module, but the cancel side
  /// works off the slot count persisted by the previous run rather than the
  /// current reminder list: a reminder that has since been deleted is not in
  /// the list any more, and its notifications would otherwise keep firing.
  /// Returns `null` once every prayer reminder is armed, or the first reason
  /// one of them is not.
  static Future<ScheduleFailure?> schedulePrayerReminders() async {
    final storage = StorageService.to;
    final previousSlots = storage.prayerSlotCount;

    if (!storage.isPrayerModuleEnabled) {
      await _cancelPrayerSlots(from: 0, to: previousSlots);
      await storage.setPrayerSlotCount(0);
      debugPrint('🕌 Prayer module disabled — reminders cleared');
      return null;
    }

    final active = storage
        .getPrayerReminders()
        .where((r) =>
            r.isActive && r.notificationType != AppConstants.notifTypeNone)
        .take(AppConstants.maxPrayerReminders)
        .toList();

    if (active.isEmpty) {
      await _cancelPrayerSlots(from: 0, to: previousSlots);
      await storage.setPrayerSlotCount(0);
      return null;
    }

    // The high-water mark goes in before anything is armed, so a run that dies
    // halfway still leaves the next one knowing how many slots may be live.
    // The exact count is written at the end.
    if (active.length > previousSlots) {
      await storage.setPrayerSlotCount(active.length);
    }

    final prayer = PrayerService.to;
    final today = prayer.currentDate;
    final now = DateTime.now().toUtc();
    ScheduleFailure? failure;

    for (var slot = 0; slot < active.length; slot++) {
      final reminder = active[slot];
      final name = prayer.targetName(reminder.prayerId);
      final title = _prayerTitle(reminder);
      final body = _prayerBody(reminder, name);

      final alarmTimes = <DateTime>[];

      for (var day = 0; day < prayerAlarmHorizonDays; day++) {
        final date = today.add(Duration(days: day));

        final DateTime? fire;
        final exact = reminder.exactTime;
        if (exact != null) {
          // A fixed clock time is read on the *location's* clock, not the
          // phone's, so it stays put for a user checking another city — and it
          // needs no prayer time at all, which is why this branch comes first.
          fire = prayer.instantFromWallClock(
            DateTime(date.year, date.month, date.day, exact.hour, exact.minute),
          );
        } else {
          final target = prayer.targetInstant(reminder.prayerId, date);
          // Polar latitudes, or a custom entry whose anchor has no time that
          // day: skip the day rather than guessing at one.
          if (target == null) continue;
          fire = reminder.fireTimeFor(target);
        }

        if (!fire.isAfter(now)) continue;

        if (reminder.usesAlarm) alarmTimes.add(fire);

        if (reminder.usesNotification &&
            day < prayerNotificationHorizonDays) {
          final channel = AppConstants.prayerChannelFor(
            playSound: reminder.playSound,
            vibrate: reminder.vibrate,
          );
          final result = await NotificationService.to.scheduleOneShotNotification(
            id: _prayerNotifId(slot, day),
            title: title,
            body: body,
            when: fire.toLocal(),
            channelId: channel.id,
            channelName: channel.name,
            payload: 'prayer_${reminder.prayerId}',
          );
          failure ??= result;
        }
      }

      if (reminder.usesAlarm) {
        final result = await AlarmService.to.scheduleDatedAlarm(
          alarmId: _prayerAlarmId(slot),
          title: title,
          body: body,
          times: alarmTimes,
          loopAudio: reminder.loopAudio,
          vibrate: reminder.vibrate,
          sound: reminder.alarmSound,
        );
        failure ??= result;
      } else {
        // This slot used to be an alarm and is not any more.
        await _cancelAlarm(_prayerAlarmId(slot));
      }

      if (!reminder.usesNotification) {
        for (var day = 0; day < prayerNotificationHorizonDays; day++) {
          await _cancelNotification(_prayerNotifId(slot, day));
        }
      }
    }

    // Slots the previous run armed and this one did not reach: reminders the
    // user has since deleted.
    await _cancelPrayerSlots(from: active.length, to: previousSlots);
    await storage.setPrayerSlotCount(active.length);
    debugPrint('🕌 Prayer reminders scheduled — ${active.length} reminder(s)');
    return failure;
  }

  /// Clears the notification and alarm IDs of slots `[from, to)`.
  /// Safe to call with a [to] larger than what is currently in use.
  static Future<void> _cancelPrayerSlots({
    required int from,
    required int to,
  }) async {
    final last = to.clamp(0, AppConstants.maxPrayerReminders);
    for (var slot = from; slot < last; slot++) {
      for (var day = 0; day < prayerNotificationHorizonDays; day++) {
        await _cancelNotification(_prayerNotifId(slot, day));
      }
      await _cancelAlarm(_prayerAlarmId(slot));
    }
  }

  /// Cancels every prayer reminder without touching the stored reminders —
  /// used when the module is switched off.
  static Future<void> cancelAllPrayerReminders() async {
    final storage = StorageService.to;
    await _cancelPrayerSlots(from: 0, to: storage.prayerSlotCount);
    await storage.setPrayerSlotCount(0);
  }

  static String _prayerTitle(PrayerReminder reminder) {
    final custom = reminder.title?.trim();
    if (custom != null && custom.isNotEmpty) return custom;
    return '🕌 ${'notif_prayer_title'.tr}';
  }

  static String _prayerBody(PrayerReminder reminder, String prayerName) {
    final custom = reminder.message?.trim();
    if (custom != null && custom.isNotEmpty) return custom;

    // An exact-time reminder is not "before" or "after" anything, so the
    // offset wording would be a lie. It names the prayer and leaves it there.
    if (reminder.usesExactTime) {
      return 'prayer_reminder_exact'.trParams({'prayer': prayerName});
    }

    final minutes = reminder.offsetMinutes.abs().localizedDigits;
    if (reminder.isAtPrayerTime) {
      return 'prayer_reminder_now'.trParams({'prayer': prayerName});
    }
    if (reminder.isBefore) {
      return 'prayer_reminder_before'
          .trParams({'prayer': prayerName, 'minutes': minutes});
    }
    return 'prayer_reminder_after'
        .trParams({'prayer': prayerName, 'minutes': minutes});
  }

  // ════════════════════════════════════════════════════════════════
  // ─── REPEATING REMINDERS ─────────────────────────────────────────
  // ════════════════════════════════════════════════════════════════
  //
  // A repeating reminder fires many times a day, but on the same clock times
  // every day (each day's series is anchored to its start time). So:
  //
  //  * notifications are one daily-repeating notification per firing — fully
  //    native, survives reboot, needs no refill;
  //  * alarms are ONE dated alarm per reminder, with a horizon of instants in
  //    the native DatedAlarmStore. Arming one plugin alarm per firing would
  //    cost up to 24 OS alarms per reminder and a re-arm of each on every
  //    sweep; the dated store costs one.
  //
  // Alarm IDs are slot-indexed, exactly like prayer reminders, and
  // `repeatSlotCount` lets the next run cancel a reminder that has since been
  // deleted. Notification IDs are handed out sequentially across reminders,
  // since a reminder may have any number of firings a day, and
  // `repeatNotifCount` records how many were used.

  /// How many days of alarm firings are pushed to the native store, at most.
  /// Very frequent reminders get fewer, bounded by
  /// [AppConstants.maxRepeatStoredFirings]. Refilled on every launch/resume.
  static const int repeatAlarmHorizonDays = 21;

  /// Re-arms every repeating reminder from storage. Idempotent.
  ///
  /// Returns `null` once they are armed, or the first reason one is not.
  static Future<ScheduleFailure?> scheduleRepeatReminders() async {
    final storage = StorageService.to;
    final previousSlots = storage.repeatSlotCount;
    final previousNotifs = storage.repeatNotifCount;

    final active = storage
        .getRepeatReminders()
        .where((r) =>
            r.isActive && r.notificationType != AppConstants.notifTypeNone)
        .take(AppConstants.maxRepeatReminders)
        .toList();

    final notifNeeded = active
        .where((r) => r.usesNotification)
        .fold<int>(0, (sum, r) => sum + r.notificationsNeeded);
    final notifCount = notifNeeded.clamp(0, AppConstants.maxRepeatNotifications);

    // High-water marks go in before anything is armed, so a run that dies
    // halfway still leaves the next one knowing what may be live. The exact
    // counts are written at the end.
    if (active.length > previousSlots) {
      await storage.setRepeatSlotCount(active.length);
    }
    if (notifCount > previousNotifs) {
      await storage.setRepeatNotifCount(notifCount);
    }

    if (active.isEmpty) {
      await _cancelRepeatSlots(
        fromSlot: 0,
        toSlot: previousSlots,
        fromNotif: 0,
        toNotif: previousNotifs,
      );
      await storage.setRepeatSlotCount(0);
      await storage.setRepeatNotifCount(0);
      return null;
    }

    if (notifNeeded > notifCount) {
      debugPrint('⚠️ Repeat reminders need $notifNeeded notifications a day; '
          'only $notifCount fit the budget — the rest are not notified');
    }

    final now = DateTime.now();
    var nextNotif = 0;
    ScheduleFailure? failure;

    for (var slot = 0; slot < active.length; slot++) {
      final reminder = active[slot];
      final title = '🔁 ${reminder.title}';
      final body = repeatBody(reminder);

      try {
        if (reminder.usesNotification) {
          // Every day: one daily-repeating notification per firing. Some
          // days only: one weekly-repeating notification per firing per day.
          final firings = reminder.isEveryDay
              ? reminder.dailyTimes
                  .map((t) => (weekday: null as int?, time: t))
                  .toList()
              : reminder.weeklyFirings
                  .map((f) => (weekday: f.weekday as int?, time: f.time))
                  .toList();
          for (var i = 0; i < firings.length && nextNotif < notifCount; i++) {
            final result = await NotificationService.to.scheduleDailyNotification(
              id: _repeatNotifId(nextNotif++),
              title: title,
              body: body,
              hour: firings[i].time.hour,
              minute: firings[i].time.minute,
              weekday: firings[i].weekday,
              channelId: AppConstants.repeatChannelId,
              channelName: AppConstants.repeatChannelName,
              payload: 'repeat_${reminder.id}',
            );
            failure ??= result;
          }
        }

        if (reminder.usesAlarm) {
          final result = await AlarmService.to.scheduleDatedAlarm(
            alarmId: _repeatAlarmId(slot),
            title: title,
            body: body,
            times: reminder
                .occurrences(from: now, days: repeatAlarmHorizonDays)
                .take(AppConstants.maxRepeatStoredFirings)
                .toList(),
            loopAudio: reminder.loopAudio,
            vibrate: reminder.vibrate,
            sound: reminder.alarmSound,
          );
          failure ??= result;
        } else {
          // This slot used to be an alarm and is not any more.
          await _cancelAlarm(_repeatAlarmId(slot));
        }
      } catch (e) {
        debugPrint('❌ Failed to schedule repeat reminder "${reminder.title}": $e');
        failure ??= classifyScheduleError(e);
      }
    }

    // What the previous run armed and this one did not re-use: deleted
    // reminders, and notification IDs freed by a longer interval.
    await _cancelRepeatSlots(
      fromSlot: active.length,
      toSlot: previousSlots,
      fromNotif: nextNotif,
      toNotif: previousNotifs > notifCount ? previousNotifs : notifCount,
    );
    await storage.setRepeatSlotCount(active.length);
    await storage.setRepeatNotifCount(nextNotif);

    debugPrint('🔁 Repeat reminders scheduled — ${active.length} reminder(s)');
    return failure;
  }

  /// Clears repeat notification IDs `[fromNotif, toNotif)` and the alarms of
  /// slots `[fromSlot, toSlot)`. Safe to call with bounds larger than what is
  /// in use.
  static Future<void> _cancelRepeatSlots({
    required int fromSlot,
    required int toSlot,
    required int fromNotif,
    required int toNotif,
  }) async {
    final lastNotif = toNotif.clamp(0, AppConstants.maxRepeatNotifications);
    for (var i = fromNotif; i < lastNotif; i++) {
      await _cancelNotification(_repeatNotifId(i));
    }
    final lastSlot = toSlot.clamp(0, AppConstants.maxRepeatReminders);
    for (var slot = fromSlot; slot < lastSlot; slot++) {
      await _cancelAlarm(_repeatAlarmId(slot));
    }
  }

  /// The reminder's body text: the user's own message, or a generated line.
  static String repeatBody(RepeatReminder reminder) {
    final note = reminder.note?.trim();
    if (note != null && note.isNotEmpty) return note;
    return 'notif_repeat_body'.trParams({
      'interval': TimeUtils.formatInterval(reminder.intervalMinutes),
    });
  }

  // ════════════════════════════════════════════════════════════════
  // ─── RESCHEDULE ALL ──────────────────────────────────────────────
  // ════════════════════════════════════════════════════════════════

  /// Returns `null` when every reminder armed, or the first reason one did
  /// not — which "Reschedule all reminders" in Settings reports rather than
  /// claiming success it cannot vouch for.
  static Future<ScheduleFailure?> rescheduleAll({
    required List<Medicine> medicines,
    required List<Meal> meals,
    required List<Activity> activities,
  }) async {
    debugPrint(
        '🔄 Rescheduling all — medicines:${medicines.length} meals:${meals.length} activities:${activities.length}');

    int successCount = 0;
    int failCount = 0;
    ScheduleFailure? failure;

    for (final m in medicines) {
      try {
        final result = await scheduleMedicine(m);
        failure ??= result;
        result == null ? successCount++ : failCount++;
      } catch (e) {
        failure ??= classifyScheduleError(e);
        failCount++;
      }
    }
    for (final m in meals) {
      try {
        final result = await scheduleMeal(m);
        failure ??= result;
        result == null ? successCount++ : failCount++;
      } catch (e) {
        failure ??= classifyScheduleError(e);
        failCount++;
      }
    }
    for (final a in activities) {
      try {
        final result = await scheduleActivity(a);
        failure ??= result;
        result == null ? successCount++ : failCount++;
      } catch (e) {
        failure ??= classifyScheduleError(e);
        failCount++;
      }
    }

    // Prayer reminders come from storage rather than being passed in: they are
    // derived from the location and calculation settings, not from a list the
    // caller holds.
    try {
      failure ??= await schedulePrayerReminders();
    } catch (e) {
      debugPrint('⚠️ Prayer reminder scheduling warning: $e');
      failure ??= classifyScheduleError(e);
    }

    try {
      failure ??= await scheduleRepeatReminders();
    } catch (e) {
      debugPrint('⚠️ Repeat reminder scheduling warning: $e');
      failure ??= classifyScheduleError(e);
    }

    // Point the native re-arm sweep at whatever is now the earliest alarm. The
    // per-alarm mirror writes above already happened; this only moves the
    // wake-up that keeps them repeating once the app is gone.
    await AlarmService.to.syncDailySpecs();

    debugPrint(
        '✅ Reschedule complete — $successCount succeeded, $failCount failed');
    return failure;
  }

  // ════════════════════════════════════════════════════════════════
  // ─── RESCHEDULE FROM STORAGE ─────────────────────────────────────
  // ════════════════════════════════════════════════════════════════

  /// How long a completed sweep stands in for the next one.
  ///
  /// The sweep only re-arms what is already armed, so running it on every
  /// single resume buys nothing — and a resume happens every time the user
  /// comes back from the ringtone picker, a system settings screen or the
  /// notification shade. Skipping the repeats keeps the arming work away from
  /// the moments the user is actually driving the app.
  static const Duration _sweepCooldown = Duration(minutes: 2);

  static Future<ScheduleFailure?>? _sweepInFlight;
  static DateTime? _lastSweepAt;

  /// Re-arms every reminder from what is currently in storage.
  ///
  /// This is the app's safety net now that there is no polling service: it
  /// runs on launch and on resume. Arming is idempotent, so calling it
  /// repeatedly cannot double-fire.
  ///
  /// Two passes must never overlap, hence the single-flight guard: they
  /// interleave per item, and a slow one finishing after a fast one would
  /// leave the OS holding whichever half-state it happened to write last. A
  /// cold start alone triggers two calls — the post-frame callback and the
  /// first `resumed` — so this is the normal case, not a rare one.
  ///
  /// Pass [force] when something has actually changed and the schedule must be
  /// rebuilt now: a new timezone, a language switch, a restored backup.
  ///
  /// Returns `null` when everything armed, or the first reason something did
  /// not. A sweep skipped as a recent duplicate reports `null` — it has
  /// nothing of its own to say, and the sweep it is standing in for already
  /// reported.
  static Future<ScheduleFailure?> rescheduleAllFromStorage({
    bool force = false,
  }) async {
    final running = _sweepInFlight;
    if (running != null) return running;

    final last = _lastSweepAt;
    if (!force &&
        last != null &&
        DateTime.now().difference(last) < _sweepCooldown) {
      debugPrint('⏭️ Reschedule skipped — last sweep was ${DateTime.now().difference(last).inSeconds}s ago');
      return null;
    }

    final sweep = _sweepFromStorage();
    _sweepInFlight = sweep;
    try {
      return await sweep;
    } finally {
      _sweepInFlight = null;
      _lastSweepAt = DateTime.now();
    }
  }

  static Future<ScheduleFailure?> _sweepFromStorage() {
    final storage = StorageService.to;
    return rescheduleAll(
      medicines: storage.getMedicines(),
      meals: storage.getMeals(),
      activities: storage.getActivities(),
    );
  }

  /// Cancels every reminder this app owns, including ones whose backing entity
  /// has already been deleted.
  ///
  /// Needed because "Clear all data" wipes the entities first; without this the
  /// alarms they scheduled keep ringing daily with no UI left to stop them.
  static Future<void> cancelEverything() async {
    try {
      await NotificationService.to.cancelAll();
    } catch (e) {
      debugPrint('⚠️ Cancel all notifications warning: $e');
    }
    try {
      for (final alarm in await Alarm.getAlarms()) {
        await Alarm.stop(alarm.id);
      }
      // Wipe the native mirror as well — the re-arm sweep reads from it, not
      // from the plugin, so leaving it populated would bring every alarm back
      // tomorrow.
      await AlarmService.to.clearDailySpecs();
    } catch (e) {
      debugPrint('⚠️ Cancel all alarms warning: $e');
    }
    // The slot count is what the next run cancels against. Leaving it set
    // after everything has already been cancelled is harmless but misleading;
    // leaving it set after a *partial* failure above would be worse.
    try {
      await StorageService.to.setPrayerSlotCount(0);
      await StorageService.to.setRepeatSlotCount(0);
      await StorageService.to.setRepeatNotifCount(0);
    } catch (e) {
      debugPrint('⚠️ Slot count reset warning: $e');
    }
    // Everything is gone, so the next sweep has real work to do — it must not
    // be skipped as a recent duplicate.
    _lastSweepAt = null;
    debugPrint('🗑️ All reminders cancelled');
  }

  // ════════════════════════════════════════════════════════════════
  // ─── ID HELPERS ──────────────────────────────────────────────────
  // ════════════════════════════════════════════════════════════════
  //
  // These are the single source of truth for reminder IDs. Anything that needs
  // to address a scheduled reminder must go through them — a second copy of the
  // arithmetic elsewhere silently produces a different ID for the same entity,
  // which shows up as duplicate notifications rather than an error.

  static int _medicineNotifBase(String id) =>
      AppConstants.medicineNotifBase + (id.hashCode.abs() % 100) * 10;

  static int _medicineAlarmBase(String id) =>
      AppConstants.medicineAlarmBase + (id.hashCode.abs() % 100) * 10;

  static int _mealNotifId(String id) =>
      AppConstants.mealNotifBase + (id.hashCode.abs() % 1000);

  static int _mealAlarmId(String id) =>
      AppConstants.mealAlarmBase + (id.hashCode.abs() % 1000);

  static int _activityNotifId(String id) =>
      AppConstants.activityNotifBase + (id.hashCode.abs() % 1000);

  static int _activityAlarmId(String id) =>
      AppConstants.activityAlarmBase + (id.hashCode.abs() % 1000);

  // Prayer IDs are indexed by *slot* — the reminder's position in the stored
  // list at the moment it was scheduled — rather than hashed from its id.
  //
  // Hashing would collide: two reminders landing on the same ID would
  // silently overwrite each other, and unlike a medicine there is no natural
  // per-entity spacing to hash into. Slots are dense and deterministic, and
  // `prayerSlotCount` in the settings box records how many were in use so the
  // next run knows exactly what to cancel.
  //
  // A notification ID also carries the day, because each day of the horizon is
  // its own one-off firing.

  static int _prayerNotifId(int slot, int dayOffset) =>
      AppConstants.prayerNotifBase +
      (slot * prayerNotificationHorizonDays) +
      dayOffset;

  static int _prayerAlarmId(int slot) => AppConstants.prayerAlarmBase + slot;

  // Repeating reminders: alarms are slot-indexed like prayer; notifications
  // are numbered sequentially across all reminders, within the budget.
  static int _repeatNotifId(int index) => AppConstants.repeatNotifBase + index;

  static int _repeatAlarmId(int slot) => AppConstants.repeatAlarmBase + slot;
}