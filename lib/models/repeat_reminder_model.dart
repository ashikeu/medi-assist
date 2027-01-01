import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import 'alarm_sound_model.dart';

/// A reminder that fires again and again at a fixed interval — "drink water
/// every hour from 8 AM to 10 PM".
///
/// Each day's firings are anchored to [startTime], not to whenever the previous
/// one happened to ring, so they land on the same clock times every day. That
/// is what lets notifications use plain daily-repeating schedules (which
/// Android keeps across reboots on its own), and what keeps a snooze or a late
/// ring from walking the whole series later.
///
/// When [startTime] equals [endTime] the window is the whole day: firings start
/// at [startTime] and wrap round the clock. When [endTime] is earlier than
/// [startTime] the window runs past midnight.
class RepeatReminder {
  final String id;
  final String title;

  /// Shown as the reminder's body. `null` or blank falls back to a generated
  /// "repeats every …" line.
  final String? note;

  final int intervalMinutes;
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final String notificationType; // 'notification', 'alarm', 'both', 'none'

  /// The sound this reminder's alarm plays, or `null` to follow the app-wide
  /// default. Only meaningful for alarm-type reminders: a notification's sound
  /// is a property of its Android channel, not of the notification.
  final AlarmSound? alarmSound;

  /// Alarm-only: whether the phone vibrates while it rings.
  final bool vibrate;

  /// Alarm-only: ring until stopped, rather than playing the sound once. Off
  /// by default — something that repeats every half hour should not also
  /// demand to be dismissed every half hour.
  final bool loopAudio;

  /// The days of the week the series runs on, as [DateTime.weekday] values
  /// (1 = Monday … 7 = Sunday). A day here is the day a series *starts*: a
  /// window that runs past midnight keeps going into the early hours of the
  /// next day. Never empty — the constructor turns an empty set into every
  /// day, which is also what reminders saved before this field existed get.
  final Set<int> days;

  final bool isActive;
  final DateTime createdAt;

  RepeatReminder({
    required this.id,
    required this.title,
    this.note,
    required this.intervalMinutes,
    required this.startTime,
    required this.endTime,
    required this.notificationType,
    this.alarmSound,
    this.vibrate = true,
    this.loopAudio = false,
    Set<int>? days,
    this.isActive = true,
    DateTime? createdAt,
  })  : days = normalizeDays(days),
        createdAt = createdAt ?? DateTime.now();

  /// All seven [DateTime.weekday] values.
  static const Set<int> allWeekdays = {1, 2, 3, 4, 5, 6, 7};

  /// The week as the app shows it: Saturday first, Friday last.
  static const List<int> weekdayDisplayOrder = [
    DateTime.saturday,
    DateTime.sunday,
    DateTime.monday,
    DateTime.tuesday,
    DateTime.wednesday,
    DateTime.thursday,
    DateTime.friday,
  ];

  /// Drops anything that is not a weekday; nothing left means every day.
  static Set<int> normalizeDays(Iterable<int>? raw) {
    final valid = (raw ?? const <int>[]).where(allWeekdays.contains).toSet();
    return valid.isEmpty ? allWeekdays : Set.unmodifiable(valid);
  }

  bool get isEveryDay => days.length == allWeekdays.length;

  // ─── Schedule maths ────────────────────────────────────────────────────────

  static const int _minutesPerDay = 24 * 60;

  int get _startMinutes => startTime.hour * 60 + startTime.minute;

  /// Length of the active window in minutes, 1–1440.
  int get windowMinutes {
    final end = endTime.hour * 60 + endTime.minute;
    final diff = (end - _startMinutes) % _minutesPerDay;
    return diff == 0 ? _minutesPerDay : diff;
  }

  bool get isAllDay => windowMinutes == _minutesPerDay;

  /// True when the window starts on one day and ends on the next.
  bool get crossesMidnight =>
      !isAllDay && _startMinutes + windowMinutes > _minutesPerDay;

  /// Minutes after [startTime] at which each day's firings happen.
  ///
  /// The end of a bounded window is inclusive, so 8:00–10:00 every hour rings
  /// at 8, 9 and 10. An all-day window is exclusive at the end, otherwise the
  /// last firing would land on top of the next day's first.
  List<int> get dailyOffsets {
    if (intervalMinutes <= 0) return const [0];
    final offsets = <int>[];
    final window = windowMinutes;
    for (var m = 0; isAllDay ? m < window : m <= window; m += intervalMinutes) {
      offsets.add(m);
    }
    return offsets;
  }

  int get firingsPerDay => dailyOffsets.length;

  /// How many scheduled notifications this reminder needs. Every day: one
  /// daily-repeating notification per firing. Some days: one weekly-repeating
  /// notification per firing per selected day.
  int get notificationsNeeded =>
      isEveryDay ? firingsPerDay : firingsPerDay * days.length;

  /// Every firing in one week, as the weekday and clock time it actually
  /// rings at — a firing past midnight lands on the day after its series day.
  /// Used for weekly-repeating notifications when not every day is selected.
  List<({int weekday, TimeOfDay time})> get weeklyFirings {
    final result = <({int weekday, TimeOfDay time})>[];
    for (final day in weekdayDisplayOrder.where(days.contains)) {
      for (final offset in dailyOffsets) {
        final total = _startMinutes + offset;
        final m = total % _minutesPerDay;
        final weekday = (day - 1 + total ~/ _minutesPerDay) % 7 + 1;
        result.add((
          weekday: weekday,
          time: TimeOfDay(hour: m ~/ 60, minute: m % 60),
        ));
      }
    }
    return result;
  }

  /// Every firing as a clock time, in firing order (starting from
  /// [startTime], so a window past midnight lists the evening times first).
  List<TimeOfDay> get dailyTimes => dailyOffsets.map((offset) {
        final m = (_startMinutes + offset) % _minutesPerDay;
        return TimeOfDay(hour: m ~/ 60, minute: m % 60);
      }).toList();

  /// Every firing strictly after [from], over the next [days] days, as
  /// device-local times in ascending order.
  ///
  /// Built with the `DateTime` constructor rather than by adding durations, so
  /// a daylight-saving change keeps each firing on its clock time instead of
  /// shifting it by an hour.
  List<DateTime> occurrences({required DateTime from, required int days}) {
    final offsets = dailyOffsets;
    final result = <DateTime>[];
    // Start from yesterday: a window that runs past midnight began the day
    // before, and its tail end is still to come.
    for (var day = -1; day < days; day++) {
      final seriesDay = DateTime(from.year, from.month, from.day + day);
      if (!this.days.contains(seriesDay.weekday)) continue;
      for (final offset in offsets) {
        final t = DateTime(
          from.year,
          from.month,
          from.day + day,
          startTime.hour,
          startTime.minute + offset,
        );
        if (t.isAfter(from)) result.add(t);
      }
    }
    result.sort();
    return result;
  }

  /// The next firing after [from], or `null` when nothing is scheduled.
  DateTime? nextOccurrence(DateTime from) {
    // Eight days: with a single weekday selected, the next firing can be a
    // full week away.
    final upcoming = occurrences(from: from, days: 8);
    return upcoming.isEmpty ? null : upcoming.first;
  }

  bool get usesNotification =>
      notificationType == AppConstants.notifTypeNotification ||
      notificationType == AppConstants.notifTypeBoth;

  bool get usesAlarm =>
      notificationType == AppConstants.notifTypeAlarm ||
      notificationType == AppConstants.notifTypeBoth;

  // ─── Copy With ─────────────────────────────────────────────────────────────
  RepeatReminder copyWith({
    String? id,
    String? title,
    String? note,
    bool clearNote = false,
    int? intervalMinutes,
    TimeOfDay? startTime,
    TimeOfDay? endTime,
    String? notificationType,
    AlarmSound? alarmSound,
    bool clearAlarmSound = false,
    bool? vibrate,
    bool? loopAudio,
    Set<int>? days,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return RepeatReminder(
      id: id ?? this.id,
      title: title ?? this.title,
      note: clearNote ? null : (note ?? this.note),
      intervalMinutes: intervalMinutes ?? this.intervalMinutes,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      notificationType: notificationType ?? this.notificationType,
      alarmSound: clearAlarmSound ? null : (alarmSound ?? this.alarmSound),
      vibrate: vibrate ?? this.vibrate,
      loopAudio: loopAudio ?? this.loopAudio,
      days: days ?? this.days,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // ─── JSON Serialization ────────────────────────────────────────────────────
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'note': note,
      'intervalMinutes': intervalMinutes,
      'startTime': {'hour': startTime.hour, 'minute': startTime.minute},
      'endTime': {'hour': endTime.hour, 'minute': endTime.minute},
      'notificationType': notificationType,
      'alarmSound': alarmSound?.toJson(),
      'vibrate': vibrate,
      'loopAudio': loopAudio,
      'days': days.toList()..sort(),
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory RepeatReminder.fromJson(Map<String, dynamic> json) {
    TimeOfDay readTime(Object? raw, TimeOfDay fallback) {
      if (raw is! Map) return fallback;
      return TimeOfDay(
        hour: (raw['hour'] as num?)?.toInt() ?? fallback.hour,
        minute: (raw['minute'] as num?)?.toInt() ?? fallback.minute,
      );
    }

    return RepeatReminder(
      id: json['id'] as String,
      title: json['title'] as String,
      note: json['note'] as String?,
      intervalMinutes: (json['intervalMinutes'] as num).toInt(),
      startTime: readTime(json['startTime'], const TimeOfDay(hour: 8, minute: 0)),
      endTime: readTime(json['endTime'], const TimeOfDay(hour: 22, minute: 0)),
      notificationType: json['notificationType'] as String,
      alarmSound: AlarmSound.tryFromJson(json['alarmSound']),
      vibrate: json['vibrate'] as bool? ?? true,
      loopAudio: json['loopAudio'] as bool? ?? false,
      // Absent in reminders (and backups) from before day selection: every day.
      days: (json['days'] as List?)
          ?.whereType<num>()
          .map((d) => d.toInt())
          .toSet(),
      isActive: json['isActive'] as bool? ?? true,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
    );
  }

  @override
  String toString() =>
      'RepeatReminder(id: $id, title: $title, every $intervalMinutes min)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RepeatReminder && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
