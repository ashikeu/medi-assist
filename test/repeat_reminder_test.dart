import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medi_assist/core/constants/app_constants.dart';
import 'package:medi_assist/models/repeat_reminder_model.dart';

RepeatReminder _reminder({
  int interval = 60,
  TimeOfDay start = const TimeOfDay(hour: 8, minute: 0),
  TimeOfDay end = const TimeOfDay(hour: 22, minute: 0),
}) =>
    RepeatReminder(
      id: 'r1',
      title: 'Water',
      intervalMinutes: interval,
      startTime: start,
      endTime: end,
      notificationType: AppConstants.notifTypeAlarm,
    );

void main() {
  group('RepeatReminder daily schedule', () {
    test('bounded window includes its end', () {
      final r = _reminder(
        end: const TimeOfDay(hour: 10, minute: 0),
      );
      expect(
        r.dailyTimes,
        const [
          TimeOfDay(hour: 8, minute: 0),
          TimeOfDay(hour: 9, minute: 0),
          TimeOfDay(hour: 10, minute: 0),
        ],
      );
    });

    test('interval that does not divide the window stops before the end', () {
      final r = _reminder(
        interval: 45,
        end: const TimeOfDay(hour: 10, minute: 0),
      );
      // 8:00, 8:45, 9:30 — 10:15 is past the end.
      expect(r.firingsPerDay, 3);
    });

    test('start == end means all day, without doubling midnight', () {
      final r = _reminder(
        interval: 120,
        start: const TimeOfDay(hour: 0, minute: 0),
        end: const TimeOfDay(hour: 0, minute: 0),
      );
      expect(r.isAllDay, isTrue);
      expect(r.firingsPerDay, 12);
      expect(r.dailyTimes.last, const TimeOfDay(hour: 22, minute: 0));
    });

    test('window past midnight wraps the clock', () {
      final r = _reminder(
        interval: 60,
        start: const TimeOfDay(hour: 22, minute: 0),
        end: const TimeOfDay(hour: 1, minute: 0),
      );
      expect(r.crossesMidnight, isTrue);
      expect(r.dailyTimes, const [
        TimeOfDay(hour: 22, minute: 0),
        TimeOfDay(hour: 23, minute: 0),
        TimeOfDay(hour: 0, minute: 0),
        TimeOfDay(hour: 1, minute: 0),
      ]);
    });

    test('has no per-day cap: every 5 minutes all day is 288 firings', () {
      final r = _reminder(
        interval: 5,
        start: const TimeOfDay(hour: 0, minute: 0),
        end: const TimeOfDay(hour: 0, minute: 0),
      );
      expect(r.firingsPerDay, 288);
      expect(r.dailyTimes.last, const TimeOfDay(hour: 23, minute: 55));
    });
  });

  group('RepeatReminder occurrences', () {
    test('lists only firings after the reference time, in order', () {
      final r = _reminder(end: const TimeOfDay(hour: 10, minute: 0));
      final from = DateTime(2026, 3, 10, 8, 30);
      final next = r.occurrences(from: from, days: 2);
      expect(next.take(4).toList(), [
        DateTime(2026, 3, 10, 9),
        DateTime(2026, 3, 10, 10),
        DateTime(2026, 3, 11, 8),
        DateTime(2026, 3, 11, 9),
      ]);
    });

    test('picks up the tail of yesterday\'s overnight window', () {
      final r = _reminder(
        start: const TimeOfDay(hour: 22, minute: 0),
        end: const TimeOfDay(hour: 2, minute: 0),
      );
      final from = DateTime(2026, 3, 10, 0, 30);
      expect(r.nextOccurrence(from), DateTime(2026, 3, 10, 1));
    });

    test('round-trips through JSON', () {
      final r = _reminder(interval: 20).copyWith(note: 'One glass');
      final back = RepeatReminder.fromJson(r.toJson());
      expect(back.intervalMinutes, 20);
      expect(back.note, 'One glass');
      expect(back.startTime, r.startTime);
      expect(back.endTime, r.endTime);
      expect(back.loopAudio, isFalse);
      expect(back.vibrate, isTrue);
    });
  });

  group('RepeatReminder day selection', () {
    RepeatReminder onDays(Set<int>? days,
            {TimeOfDay start = const TimeOfDay(hour: 8, minute: 0),
            TimeOfDay end = const TimeOfDay(hour: 10, minute: 0)}) =>
        RepeatReminder(
          id: 'r1',
          title: 'Water',
          intervalMinutes: 60,
          startTime: start,
          endTime: end,
          notificationType: AppConstants.notifTypeAlarm,
          days: days,
        );

    test('missing or empty days means every day', () {
      expect(onDays(null).isEveryDay, isTrue);
      expect(onDays({}).isEveryDay, isTrue);
      final legacy = onDays({DateTime.friday}).toJson()..remove('days');
      expect(RepeatReminder.fromJson(legacy).isEveryDay, isTrue);
    });

    test('days survive a JSON round trip', () {
      final r = onDays({DateTime.saturday, DateTime.monday});
      expect(RepeatReminder.fromJson(r.toJson()).days,
          {DateTime.saturday, DateTime.monday});
    });

    test('occurrences skip unselected days', () {
      // 2026-11-16 is a Monday.
      final from = DateTime(2026, 11, 16);
      final times = onDays({DateTime.wednesday, DateTime.saturday})
          .occurrences(from: from, days: 7);
      expect(times.map((t) => t.weekday).toSet(),
          {DateTime.wednesday, DateTime.saturday});
      expect(times.length, 6); // 3 a day × 2 days
    });

    test('next occurrence can be almost a week away', () {
      // Monday 11:00, only Mondays selected → next Monday 08:00.
      final next = onDays({DateTime.monday})
          .nextOccurrence(DateTime(2026, 11, 16, 11));
      expect(next, DateTime(2026, 11, 23, 8));
    });

    test('a window past midnight belongs to the day it starts', () {
      // Friday 23:00 – 01:00: the 00:00 and 01:00 firings ring on Saturday.
      final r = onDays({DateTime.friday},
          start: const TimeOfDay(hour: 23, minute: 0),
          end: const TimeOfDay(hour: 1, minute: 0));
      final times = r.occurrences(from: DateTime(2026, 11, 16), days: 7);
      expect(times, [
        DateTime(2026, 11, 20, 23),
        DateTime(2026, 11, 21, 0),
        DateTime(2026, 11, 21, 1),
      ]);
      expect(r.weeklyFirings.map((f) => f.weekday).toList(),
          [DateTime.friday, DateTime.saturday, DateTime.saturday]);
    });

    test('notification cost scales with the selected days', () {
      expect(onDays(null).notificationsNeeded, 3);
      expect(onDays({DateTime.monday, DateTime.tuesday}).notificationsNeeded, 6);
    });
  });
}
