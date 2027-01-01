
import '../services/permission_service.dart';
import '../services/schedule_outcome.dart';
import '../utils/app_utils.dart';
import '../localization/translator.dart';

/// Tells the user their item was saved but its reminder will not go off, and
/// offers the system screen that fixes it.
///
/// Every save path routes a non-null [ScheduleFailure] through here, so the
/// wording and the fix button are the same whether the item was a medicine, a
/// meal, an activity or a prayer. [name] is the item the user just saved —
/// naming it is what makes the warning land instead of reading as a generic
/// complaint about permissions.
void showReminderFailure(ScheduleFailure failure, {required String name}) {
  AppUtils.showResultDialog(
    success: false,
    title: 'reminder_not_scheduled'.tr,
    message: failure.messageKey.trParams({'name': name}),
    actionLabel: 'open_settings'.tr,
    onAction: () => fixScheduleFailure(failure),
  );
}

/// The lighter form, for a change the user made from a list row rather than a
/// form — a toggle, where a modal dialog would be out of proportion.
void showReminderFailureBrief(ScheduleFailure failure, {required String name}) {
  AppUtils.showWarning(
    failure.messageKey.trParams({'name': name}),
    title: 'reminder_not_scheduled'.tr,
  );
}

/// Opens whatever the user has to change for [failure] to go away.
///
/// The exact-alarm case has its own system screen and `requestExactAlarmPermission`
/// deep-links straight to it. Everything else lands on the app's settings
/// page, which is the closest thing to a useful destination when the app
/// cannot say more than "the OS refused".
Future<void> fixScheduleFailure(ScheduleFailure failure) async {
  switch (failure) {
    case ScheduleFailure.exactAlarms:
      await PermissionService.to.requestExactAlarmPermission();
    case ScheduleFailure.notifications:
      await PermissionService.to.requestNotificationPermission();
    case ScheduleFailure.unknown:
      await PermissionService.to.openApplicationSettings();
  }
}
