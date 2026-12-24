import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medi_assist/core/localization/app_translations.dart';
import 'package:medi_assist/core/services/schedule_outcome.dart';

void main() {
  group('classifyScheduleError', () {
    // The reason this classification exists: the user can fix a denied exact
    // alarm in one tap, but only if the app recognises it and says so.
    test('recognises a denied exact alarm by the plugin error code', () {
      expect(
        classifyScheduleError(
          PlatformException(code: 'exact_alarms_not_permitted'),
        ),
        ScheduleFailure.exactAlarms,
      );
    });

    test('recognises a denied exact alarm by the message alone', () {
      expect(
        classifyScheduleError(
          PlatformException(
            code: 'error',
            message: 'Caller needs permission to set exact alarms',
          ),
        ),
        ScheduleFailure.exactAlarms,
      );
    });

    // The `alarm` plugin lets the platform's SecurityException through rather
    // than wrapping it in a coded PlatformException.
    test('recognises a bare SecurityException as a denied exact alarm', () {
      expect(
        classifyScheduleError(
          PlatformException(
            code: 'channel-error',
            message: 'java.lang.SecurityException: Need SCHEDULE_EXACT_ALARM',
          ),
        ),
        ScheduleFailure.exactAlarms,
      );
    });

    test('recognises blocked notifications', () {
      expect(
        classifyScheduleError(
          PlatformException(code: 'notification_permission_denied'),
        ),
        ScheduleFailure.notifications,
      );
    });

    // Not knowing why is still worth telling the user about — a reminder that
    // did not arm must never be reported as a success.
    test('falls back to unknown rather than swallowing the failure', () {
      expect(classifyScheduleError(StateError('boom')), ScheduleFailure.unknown);
      expect(
        classifyScheduleError(PlatformException(code: 'something_else')),
        ScheduleFailure.unknown,
      );
    });
  });

  test('every failure has a message in every language', () {
    final translations = AppTranslations().keys;
    for (final failure in ScheduleFailure.values) {
      for (final entry in translations.entries) {
        expect(
          entry.value[failure.messageKey],
          isNotNull,
          reason: '${entry.key} has no text for ${failure.name} '
              '(${failure.messageKey})',
        );
        // The message names the item that was saved; without the placeholder
        // the warning reads as a generic complaint about permissions.
        expect(
          entry.value[failure.messageKey],
          contains('@name'),
          reason: '${entry.key}/${failure.messageKey} must name the item',
        );
      }
    }
  });
}
