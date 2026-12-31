import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/localization/localized_digits.dart';
import '../../../../core/services/reminder_scheduler.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/utils/app_utils.dart';
import '../../../../core/widgets/reminder_failure_notice.dart';
import '../../../../core/utils/id_generator.dart';
import '../../../../models/alarm_sound_model.dart';
import '../../../../models/repeat_reminder_model.dart';
import '../../../../core/state/app_container.dart';
import '../../../../core/state/live_notifier.dart';
import '../../../../core/localization/translator.dart';
import '../../../../core/navigation/app_navigator.dart';

/// What the RepeatReminder screens show.
@immutable
class RepeatReminderState {
  const RepeatReminderState({
    this.reminders = const [],
    this.isLoading = false,
    this.activeCount = 0,
    this.titleInputRx = '',
    this.intervalMinutes = RepeatReminderController._defaultInterval,
    this.startTime = RepeatReminderController._defaultStart,
    this.endTime = RepeatReminderController._defaultEnd,
    this.allDay = false,
    this.selectedNotifType = AppConstants.notifTypeAlarm,
    this.selectedAlarmSound,
    this.vibrate = true,
    this.loopAudio = false,
    this.isActive = true,
    this.selectedDays = RepeatReminder.allWeekdays,
  });

  // ─── List state ────────────────────────────────────────────────────────────
  final List<RepeatReminder> reminders;

  final bool isLoading;
  final int activeCount;

  /// Mirror of [titleController] so the suggestion chips can react to it.
  final String titleInputRx;

  final int intervalMinutes;
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final bool allDay;
  final String selectedNotifType;

  /// `null` means "follow the app-wide default sound".
  final AlarmSound? selectedAlarmSound;

  final bool vibrate;
  final bool loopAudio;
  final bool isActive;

  /// Selected days as [DateTime.weekday] values. May be empty while editing;
  /// saving then fails validation rather than silently meaning "every day".
  final Set<int> selectedDays;

  RepeatReminderState copyWith({
    List<RepeatReminder>? reminders,
    bool? isLoading,
    int? activeCount,
    String? titleInputRx,
    int? intervalMinutes,
    TimeOfDay? startTime,
    TimeOfDay? endTime,
    bool? allDay,
    String? selectedNotifType,
    AlarmSound? Function()? selectedAlarmSound,
    bool? vibrate,
    bool? loopAudio,
    bool? isActive,
    Set<int>? selectedDays,
  }) =>
      RepeatReminderState(
        reminders: reminders ?? this.reminders,
        isLoading: isLoading ?? this.isLoading,
        activeCount: activeCount ?? this.activeCount,
        titleInputRx: titleInputRx ?? this.titleInputRx,
        intervalMinutes: intervalMinutes ?? this.intervalMinutes,
        startTime: startTime ?? this.startTime,
        endTime: endTime ?? this.endTime,
        allDay: allDay ?? this.allDay,
        selectedNotifType: selectedNotifType ?? this.selectedNotifType,
        selectedAlarmSound: selectedAlarmSound != null
            ? selectedAlarmSound()
            : this.selectedAlarmSound,
        vibrate: vibrate ?? this.vibrate,
        loopAudio: loopAudio ?? this.loopAudio,
        isActive: isActive ?? this.isActive,
        selectedDays: selectedDays ?? this.selectedDays,
      );
}

final repeatReminderControllerProvider =
    NotifierProvider.autoDispose<RepeatReminderController, RepeatReminderState>(
        RepeatReminderController.new);

class RepeatReminderController extends LiveNotifier<RepeatReminderState> {
  static RepeatReminderController get to =>
      appContainer.read(repeatReminderControllerProvider.notifier);

  @override
  RepeatReminderState get initialState => const RepeatReminderState();

  List<RepeatReminder> get reminders => state.reminders;
  set reminders(List<RepeatReminder> value) =>
      state = state.copyWith(reminders: value);

  bool get isLoading => state.isLoading;
  set isLoading(bool value) => state = state.copyWith(isLoading: value);

  int get activeCount => state.activeCount;
  set activeCount(int value) => state = state.copyWith(activeCount: value);

  String get titleInputRx => state.titleInputRx;
  set titleInputRx(String value) => state = state.copyWith(titleInputRx: value);

  int get intervalMinutes => state.intervalMinutes;
  set intervalMinutes(int value) =>
      state = state.copyWith(intervalMinutes: value);

  TimeOfDay get startTime => state.startTime;
  set startTime(TimeOfDay value) => state = state.copyWith(startTime: value);

  TimeOfDay get endTime => state.endTime;
  set endTime(TimeOfDay value) => state = state.copyWith(endTime: value);

  bool get allDay => state.allDay;
  set allDay(bool value) => state = state.copyWith(allDay: value);

  String get selectedNotifType => state.selectedNotifType;
  set selectedNotifType(String value) =>
      state = state.copyWith(selectedNotifType: value);

  AlarmSound? get selectedAlarmSound => state.selectedAlarmSound;
  set selectedAlarmSound(AlarmSound? value) =>
      state = state.copyWith(selectedAlarmSound: () => value);

  bool get vibrate => state.vibrate;
  set vibrate(bool value) => state = state.copyWith(vibrate: value);

  bool get loopAudio => state.loopAudio;
  set loopAudio(bool value) => state = state.copyWith(loopAudio: value);

  bool get isActive => state.isActive;
  set isActive(bool value) => state = state.copyWith(isActive: value);

  Set<int> get selectedDays => state.selectedDays;
  set selectedDays(Set<int> value) =>
      state = state.copyWith(selectedDays: value);

  static const TimeOfDay _defaultStart = TimeOfDay(hour: 8, minute: 0);
  static const TimeOfDay _defaultEnd = TimeOfDay(hour: 22, minute: 0);
  static const int _defaultInterval = 60;

  // ─── Form state ────────────────────────────────────────────────────────────
  final titleController = TextEditingController();
  final noteController = TextEditingController();

  RepeatReminder? editingReminder;

  @override
  void onInit() {
    super.onInit();
    titleController.addListener(() {
      titleInputRx = titleController.text;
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
    isLoading = true;
    try {
      reminders = List.of(StorageService.to.getRepeatReminders());
      _refreshCounts();
    } catch (e) {
      AppUtils.showError('failed_load_repeat'.tr);
    } finally {
      isLoading = false;
    }
  }

  void _refreshCounts() {
    activeCount = reminders.where((r) => r.isActive).length;
  }

  /// The form as a reminder, for the live schedule preview. Anything
  /// showing it has to watch every field it reads.
  RepeatReminder get draft => RepeatReminder(
        id: editingReminder?.id ?? '',
        title: titleInputRx.trim(),
        intervalMinutes: intervalMinutes,
        startTime: startTime,
        endTime: allDay ? startTime : endTime,
        notificationType: selectedNotifType,
        days: selectedDays.toSet(),
      );

  // ─── CRUD ──────────────────────────────────────────────────────────────────
  Future<void> addReminder() async {
    if (!_validateForm()) return;
    isLoading = true;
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
      reminders = [...reminders, reminder];
      _refreshCounts();
      final failure = await ReminderScheduler.scheduleRepeatReminders();
      final name = reminder.title;
      _resetForm();
      AppNavigator.back();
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
      isLoading = false;
    }
  }

  Future<void> updateReminder() async {
    final editing = editingReminder;
    if (editing == null || !_validateForm()) return;
    isLoading = true;
    try {
      final updated = _buildFromForm(editing);
      await StorageService.to.updateRepeatReminder(updated);
      final idx = reminders.indexWhere((r) => r.id == updated.id);
      if (idx != -1) reminders = [...reminders]..[idx] = updated;
      _refreshCounts();
      final failure = await ReminderScheduler.scheduleRepeatReminders();
      final name = updated.title;
      _resetForm();
      AppNavigator.back();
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
      isLoading = false;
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
    isLoading = true;
    try {
      await StorageService.to.deleteRepeatReminder(reminder.id);
      reminders = [...reminders]..removeWhere((r) => r.id == reminder.id);
      _refreshCounts();
      // Slot-indexed: rescheduling cancels every slot the last run used,
      // including the one this reminder occupied.
      await ReminderScheduler.scheduleRepeatReminders();
      if (closeEditor) {
        _resetForm();
        AppNavigator.back();
      }
      AppUtils.showSuccess(
        'item_deleted'.trParams({'name': reminder.title}),
        title: 'deleted'.tr,
      );
    } catch (e) {
      AppUtils.showError('failed_delete_repeat'.tr);
    } finally {
      isLoading = false;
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
      if (idx != -1) reminders = [...reminders]..[idx] = updated;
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
    titleInputRx = reminder.title;
    noteController.text = reminder.note ?? '';
    intervalMinutes = reminder.intervalMinutes;
    startTime = reminder.startTime;
    endTime = reminder.isAllDay ? _defaultEnd : reminder.endTime;
    allDay = reminder.isAllDay;
    selectedNotifType = reminder.notificationType;
    selectedAlarmSound = reminder.alarmSound;
    vibrate = reminder.vibrate;
    loopAudio = reminder.loopAudio;
    isActive = reminder.isActive;
    selectedDays = Set.of(reminder.days);
  }

  void setInterval(int minutes) => intervalMinutes = minutes;

  bool get allDaysSelected =>
      selectedDays.length == RepeatReminder.allWeekdays.length;

  void toggleDay(int weekday) {
    selectedDays = selectedDays.contains(weekday)
        ? ({...selectedDays}..remove(weekday))
        : {...selectedDays, weekday};
  }

  /// Selects every day, or clears them all when every day is already on.
  void toggleAllDays() {
    if (allDaysSelected) {
      selectedDays = {};
    } else {
      selectedDays = Set.of(RepeatReminder.allWeekdays);
    }
  }
  void setStartTime(TimeOfDay time) => startTime = time;
  void setEndTime(TimeOfDay time) => endTime = time;
  void setNotifType(String type) => selectedNotifType = type;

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
      intervalMinutes: intervalMinutes,
      startTime: startTime,
      endTime: allDay ? startTime : endTime,
      notificationType: selectedNotifType,
      alarmSound: selectedAlarmSound,
      clearAlarmSound: selectedAlarmSound == null,
      vibrate: vibrate,
      loopAudio: loopAudio,
      days: selectedDays.toSet(),
      isActive: isActive,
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
    } else if (intervalMinutes < AppConstants.minRepeatIntervalMinutes ||
        intervalMinutes > AppConstants.maxRepeatIntervalMinutes) {
      error = 'repeat_interval_invalid'.trParams({
        'min': AppConstants.minRepeatIntervalMinutes.localizedDigits,
        'max': AppConstants.maxRepeatIntervalMinutes.localizedDigits,
      });
    } else if (selectedDays.isEmpty) {
      error = 'repeat_days_required'.tr;
    } else if (isActive &&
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
    titleInputRx = '';
    intervalMinutes = _defaultInterval;
    startTime = _defaultStart;
    endTime = _defaultEnd;
    allDay = false;
    selectedNotifType = AppConstants.notifTypeAlarm;
    selectedAlarmSound = null;
    vibrate = true;
    loopAudio = false;
    isActive = true;
    selectedDays = Set.of(RepeatReminder.allWeekdays);
    editingReminder = null;
  }
}
