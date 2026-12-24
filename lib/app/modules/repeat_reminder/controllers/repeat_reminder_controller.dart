import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/localization/localized_digits.dart';
import '../../../../core/services/reminder_scheduler.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/utils/app_utils.dart';
import '../../../../core/widgets/reminder_failure_notice.dart';
import '../../../../core/utils/id_generator.dart';
import '../../../../models/alarm_sound_model.dart';
import '../../../../models/repeat_reminder_model.dart';

class RepeatReminderController extends GetxController {
  static RepeatReminderController get to => Get.find();

  static const TimeOfDay _defaultStart = TimeOfDay(hour: 8, minute: 0);
  static const TimeOfDay _defaultEnd = TimeOfDay(hour: 22, minute: 0);
  static const int _defaultInterval = 60;

  // ─── List state ────────────────────────────────────────────────────────────
  final RxList<RepeatReminder> reminders = <RepeatReminder>[].obs;
  final RxBool isLoading = false.obs;
  final RxInt activeCount = 0.obs;

  // ─── Form state ────────────────────────────────────────────────────────────
  final titleController = TextEditingController();
  final noteController = TextEditingController();

  /// Mirror of [titleController] so the suggestion chips can react inside Obx.
  final RxString titleInputRx = ''.obs;

  final RxInt intervalMinutes = _defaultInterval.obs;
  final Rx<TimeOfDay> startTime = _defaultStart.obs;
  final Rx<TimeOfDay> endTime = _defaultEnd.obs;
  final RxBool allDay = false.obs;
  final RxString selectedNotifType = AppConstants.notifTypeAlarm.obs;

  /// `null` means "follow the app-wide default sound".
  final Rx<AlarmSound?> selectedAlarmSound = Rx<AlarmSound?>(null);
  final RxBool vibrate = true.obs;
  final RxBool loopAudio = false.obs;
  final RxBool isActive = true.obs;

  /// Selected days as [DateTime.weekday] values. May be empty while editing;
  /// saving then fails validation rather than silently meaning "every day".
  final RxSet<int> selectedDays = <int>{...RepeatReminder.allWeekdays}.obs;

  RepeatReminder? editingReminder;

  @override
  void onInit() {
    super.onInit();
    titleController.addListener(() {
      titleInputRx.value = titleController.text;
    });
    loadReminders();
  }

  @override
  void onClose() {
    titleController.dispose();
    noteController.dispose();
    super.onClose();
  }

  // ─── Loading ───────────────────────────────────────────────────────────────
  void loadReminders() {
    isLoading.value = true;
    try {
      reminders.assignAll(StorageService.to.getRepeatReminders());
      _refreshCounts();
    } catch (e) {
      AppUtils.showError('failed_load_repeat'.tr);
    } finally {
      isLoading.value = false;
    }
  }

  void _refreshCounts() {
    activeCount.value = reminders.where((r) => r.isActive).length;
  }

  /// The form as a reminder, for the live schedule preview. Reads every Rx
  /// the preview depends on, so an Obx around it tracks them all.
  RepeatReminder get draft => RepeatReminder(
        id: editingReminder?.id ?? '',
        title: titleInputRx.value.trim(),
        intervalMinutes: intervalMinutes.value,
        startTime: startTime.value,
        endTime: allDay.value ? startTime.value : endTime.value,
        notificationType: selectedNotifType.value,
        days: selectedDays.toSet(),
      );

  // ─── CRUD ──────────────────────────────────────────────────────────────────
  Future<void> addReminder() async {
    if (!_validateForm()) return;
    isLoading.value = true;
    try {
      final reminder = _buildFromForm(
        RepeatReminder(
          id: IdGenerator.generate(),
          title: '',
          intervalMinutes: _defaultInterval,
          startTime: _defaultStart,
          endTime: _defaultEnd,
          notificationType: AppConstants.notifTypeAlarm,
        ),
      );
      await StorageService.to.addRepeatReminder(reminder);
      reminders.add(reminder);
      _refreshCounts();
      final failure = await ReminderScheduler.scheduleRepeatReminders();
      final name = reminder.title;
      _resetForm();
      Get.back();
      // Saved either way — but a reminder the OS refused has to be said out
      // loud, not reported as a success.
      if (failure != null) {
        showReminderFailure(failure, name: name);
      } else {
        AppUtils.showResultDialog(
          success: true,
          title: 'repeat_added'.tr,
          message: 'item_reminder_added'.trParams({'name': name}),
        );
      }
    } catch (e) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'failed_add_repeat'.tr,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateReminder() async {
    final editing = editingReminder;
    if (editing == null || !_validateForm()) return;
    isLoading.value = true;
    try {
      final updated = _buildFromForm(editing);
      await StorageService.to.updateRepeatReminder(updated);
      final idx = reminders.indexWhere((r) => r.id == updated.id);
      if (idx != -1) reminders[idx] = updated;
      _refreshCounts();
      final failure = await ReminderScheduler.scheduleRepeatReminders();
      final name = updated.title;
      _resetForm();
      Get.back();
      if (failure != null) {
        showReminderFailure(failure, name: name);
      } else {
        AppUtils.showResultDialog(
          success: true,
          title: 'repeat_updated'.tr,
          message: 'item_updated'.trParams({'name': name}),
        );
      }
    } catch (e) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'failed_update_repeat'.tr,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// See `MedicineController.deleteMedicine` for [closeEditor].
  Future<void> deleteReminder(RepeatReminder reminder,
      {bool closeEditor = false}) async {
    final confirmed = await AppUtils.showConfirmDialog(
      title: 'repeat_delete_title'.tr,
      message: 'delete_confirm_message'.trParams({'name': reminder.title}),
      confirmText: 'delete'.tr,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed) return;
    isLoading.value = true;
    try {
      await StorageService.to.deleteRepeatReminder(reminder.id);
      reminders.removeWhere((r) => r.id == reminder.id);
      _refreshCounts();
      // Slot-indexed: rescheduling cancels every slot the last run used,
      // including the one this reminder occupied.
      await ReminderScheduler.scheduleRepeatReminders();
      if (closeEditor) {
        _resetForm();
        Get.back();
      }
      AppUtils.showSuccess(
        'item_deleted'.trParams({'name': reminder.title}),
        title: 'deleted'.tr,
      );
    } catch (e) {
      AppUtils.showError('failed_delete_repeat'.tr);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> toggleActive(RepeatReminder reminder) async {
    if (!reminder.isActive && _activeLimitReached(excludingId: reminder.id)) {
      AppUtils.showWarning(_limitMessage());
      return;
    }
    try {
      final updated = reminder.copyWith(isActive: !reminder.isActive);
      await StorageService.to.updateRepeatReminder(updated);
      final idx = reminders.indexWhere((r) => r.id == reminder.id);
      if (idx != -1) reminders[idx] = updated;
      _refreshCounts();
      final failure = await ReminderScheduler.scheduleRepeatReminders();
      if (failure != null && updated.isActive) {
        showReminderFailureBrief(failure, name: updated.title);
      } else {
        AppUtils.showInfo(
          (updated.isActive
                  ? 'item_reminders_enabled'
                  : 'item_reminders_paused')
              .trParams({'name': updated.title}),
        );
      }
    } catch (e) {
      AppUtils.showError('failed_update_repeat'.tr);
    }
  }

  // ─── Form ──────────────────────────────────────────────────────────────────
  void prepareForAdd() {
    editingReminder = null;
    _resetForm();
  }

  void prepareForEdit(RepeatReminder reminder) {
    editingReminder = reminder;
    titleController.text = reminder.title;
    titleInputRx.value = reminder.title;
    noteController.text = reminder.note ?? '';
    intervalMinutes.value = reminder.intervalMinutes;
    startTime.value = reminder.startTime;
    endTime.value = reminder.isAllDay ? _defaultEnd : reminder.endTime;
    allDay.value = reminder.isAllDay;
    selectedNotifType.value = reminder.notificationType;
    selectedAlarmSound.value = reminder.alarmSound;
    vibrate.value = reminder.vibrate;
    loopAudio.value = reminder.loopAudio;
    isActive.value = reminder.isActive;
    selectedDays.assignAll(reminder.days);
  }

  void setInterval(int minutes) => intervalMinutes.value = minutes;

  bool get allDaysSelected =>
      selectedDays.length == RepeatReminder.allWeekdays.length;

  void toggleDay(int weekday) {
    if (!selectedDays.remove(weekday)) selectedDays.add(weekday);
  }

  /// Selects every day, or clears them all when every day is already on.
  void toggleAllDays() {
    if (allDaysSelected) {
      selectedDays.clear();
    } else {
      selectedDays.assignAll(RepeatReminder.allWeekdays);
    }
  }
  void setStartTime(TimeOfDay time) => startTime.value = time;
  void setEndTime(TimeOfDay time) => endTime.value = time;
  void setNotifType(String type) => selectedNotifType.value = type;

  /// Validates a typed custom interval; returns null when it is acceptable.
  String? validateCustomInterval(String raw) {
    final value = int.tryParse(raw.trim());
    if (value == null ||
        value < AppConstants.minRepeatIntervalMinutes ||
        value > AppConstants.maxRepeatIntervalMinutes) {
      return 'repeat_interval_invalid'.trParams({
        'min': AppConstants.minRepeatIntervalMinutes.localizedDigits,
        'max': AppConstants.maxRepeatIntervalMinutes.localizedDigits,
      });
    }
    return null;
  }

  RepeatReminder _buildFromForm(RepeatReminder base) {
    final note = noteController.text.trim();
    return base.copyWith(
      title: titleController.text.trim(),
      note: note.isEmpty ? null : note,
      clearNote: note.isEmpty,
      intervalMinutes: intervalMinutes.value,
      startTime: startTime.value,
      endTime: allDay.value ? startTime.value : endTime.value,
      notificationType: selectedNotifType.value,
      alarmSound: selectedAlarmSound.value,
      clearAlarmSound: selectedAlarmSound.value == null,
      vibrate: vibrate.value,
      loopAudio: loopAudio.value,
      days: selectedDays.toSet(),
      isActive: isActive.value,
    );
  }

  bool _activeLimitReached({String? excludingId}) =>
      reminders.where((r) => r.isActive && r.id != excludingId).length >=
      AppConstants.maxRepeatReminders;

  String _limitMessage() => 'repeat_limit_reached'.trParams({
        'max': AppConstants.maxRepeatReminders.localizedDigits,
      });

  bool _validateForm() {
    String? error;
    final title = titleController.text.trim();

    if (title.isEmpty) {
      error = 'repeat_name_required'.tr;
    } else if (title.length < 2) {
      error = 'repeat_name_too_short'.tr;
    } else if (intervalMinutes.value < AppConstants.minRepeatIntervalMinutes ||
        intervalMinutes.value > AppConstants.maxRepeatIntervalMinutes) {
      error = 'repeat_interval_invalid'.trParams({
        'min': AppConstants.minRepeatIntervalMinutes.localizedDigits,
        'max': AppConstants.maxRepeatIntervalMinutes.localizedDigits,
      });
    } else if (selectedDays.isEmpty) {
      error = 'repeat_days_required'.tr;
    } else if (isActive.value &&
        _activeLimitReached(excludingId: editingReminder?.id)) {
      error = _limitMessage();
    }

    if (error == null) return true;
    AppUtils.showResultDialog(
      success: false,
      title: 'save_failed'.tr,
      message: error,
    );
    return false;
  }

  void _resetForm() {
    titleController.clear();
    noteController.clear();
    titleInputRx.value = '';
    intervalMinutes.value = _defaultInterval;
    startTime.value = _defaultStart;
    endTime.value = _defaultEnd;
    allDay.value = false;
    selectedNotifType.value = AppConstants.notifTypeAlarm;
    selectedAlarmSound.value = null;
    vibrate.value = true;
    loopAudio.value = false;
    isActive.value = true;
    selectedDays.assignAll(RepeatReminder.allWeekdays);
    editingReminder = null;
  }
}
