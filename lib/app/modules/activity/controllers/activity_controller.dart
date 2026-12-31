import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medi_assist/core/constants/app_constants.dart';
import 'package:medi_assist/core/services/reminder_scheduler.dart';
import 'package:medi_assist/core/services/storage_service.dart';
import 'package:medi_assist/core/widgets/reminder_failure_notice.dart';
import 'package:medi_assist/core/utils/app_utils.dart';
import 'package:medi_assist/core/utils/id_generator.dart';
import 'package:medi_assist/models/alarm_sound_model.dart';
import 'package:medi_assist/models/activity_model.dart';
import 'package:medi_assist/core/state/app_container.dart';
import 'package:medi_assist/core/state/live_notifier.dart';
import 'package:medi_assist/core/localization/translator.dart';
import 'package:medi_assist/core/navigation/app_navigator.dart';

/// What the Activity screens show.
@immutable
class ActivityState {
  const ActivityState({
    this.activities = const [],
    this.isLoading = false,
    this.searchQuery = '',
    this.activeActivitiesCount = 0,
    this.nameInputRx = '',
    this.selectedTime = const TimeOfDay(hour: 7, minute: 0),
    this.selectedNotifType = AppConstants.notifTypeNotification,
    this.selectedAlarmSound,
    this.isActive = true,
  });

  final List<Activity> activities;
  final bool isLoading;
  final String searchQuery;
  final int activeActivitiesCount;
  final String nameInputRx;
  final TimeOfDay selectedTime;
  final String selectedNotifType;

  /// The alarm sound for the item being edited. `null` means the reminder
  /// follows the app-wide default, which is what an untouched form leaves it
  /// as.
  final AlarmSound? selectedAlarmSound;

  final bool isActive;

  ActivityState copyWith({
    List<Activity>? activities,
    bool? isLoading,
    String? searchQuery,
    int? activeActivitiesCount,
    String? nameInputRx,
    TimeOfDay? selectedTime,
    String? selectedNotifType,
    AlarmSound? Function()? selectedAlarmSound,
    bool? isActive,
  }) =>
      ActivityState(
        activities: activities ?? this.activities,
        isLoading: isLoading ?? this.isLoading,
        searchQuery: searchQuery ?? this.searchQuery,
        activeActivitiesCount:
            activeActivitiesCount ?? this.activeActivitiesCount,
        nameInputRx: nameInputRx ?? this.nameInputRx,
        selectedTime: selectedTime ?? this.selectedTime,
        selectedNotifType: selectedNotifType ?? this.selectedNotifType,
        selectedAlarmSound: selectedAlarmSound != null
            ? selectedAlarmSound()
            : this.selectedAlarmSound,
        isActive: isActive ?? this.isActive,
      );
}

final activityControllerProvider =
    NotifierProvider.autoDispose<ActivityController, ActivityState>(
        ActivityController.new);

class ActivityController extends LiveNotifier<ActivityState> {
  static ActivityController get to =>
      appContainer.read(activityControllerProvider.notifier);

  @override
  ActivityState get initialState => const ActivityState();

  List<Activity> get activities => state.activities;
  set activities(List<Activity> value) =>
      state = state.copyWith(activities: value);

  bool get isLoading => state.isLoading;
  set isLoading(bool value) => state = state.copyWith(isLoading: value);

  String get searchQuery => state.searchQuery;
  set searchQuery(String value) => state = state.copyWith(searchQuery: value);

  int get activeActivitiesCount => state.activeActivitiesCount;
  set activeActivitiesCount(int value) =>
      state = state.copyWith(activeActivitiesCount: value);

  String get nameInputRx => state.nameInputRx;
  set nameInputRx(String value) => state = state.copyWith(nameInputRx: value);

  TimeOfDay get selectedTime => state.selectedTime;
  set selectedTime(TimeOfDay value) =>
      state = state.copyWith(selectedTime: value);

  String get selectedNotifType => state.selectedNotifType;
  set selectedNotifType(String value) =>
      state = state.copyWith(selectedNotifType: value);

  AlarmSound? get selectedAlarmSound => state.selectedAlarmSound;
  set selectedAlarmSound(AlarmSound? value) =>
      state = state.copyWith(selectedAlarmSound: () => value);

  bool get isActive => state.isActive;
  set isActive(bool value) => state = state.copyWith(isActive: value);

  final nameController = TextEditingController();

  Activity? editingActivity;

  List<Activity> get filteredActivities {
    if (searchQuery.isEmpty) return activities;
    return activities
        .where((a) =>
            a.name.toLowerCase().contains(searchQuery.toLowerCase()))
        .toList();
  }

  @override
  void onInit() {
    super.onInit();
    // Mirror the text field into the state, for the suggestion chips.
    nameController.addListener(() {
      nameInputRx = nameController.text;
    });
    loadActivities();
  }

  @override
  void onClose() {
    nameController.dispose();
    super.onClose();
  }

  void _refreshCounts() {
    activeActivitiesCount =
        activities.where((a) => a.isActive).length;
  }

  void loadActivities() {
    isLoading = true;
    try {
      final data = StorageService.to.getActivities();
      activities = List.of(data);
      _refreshCounts();
    } catch (e) {
      AppUtils.showError('failed_load_activities'.tr);
    } finally {
      isLoading = false;
    }
  }

  Future<void> addActivity() async {
    if (!_validateForm()) return;
    isLoading = true;
    try {
      final activity = Activity(
        id: IdGenerator.generate(),
        name: nameController.text.trim(),
        time: selectedTime,
        notificationType: selectedNotifType,
        isActive: isActive,
        alarmSound: selectedAlarmSound,
      );
      await StorageService.to.addActivity(activity);
      activities = [...activities, activity];
      _refreshCounts();
      final failure = activity.isActive
          ? await ReminderScheduler.scheduleActivity(activity)
          : null;
      final name = activity.name;
      _resetForm();
      AppNavigator.back();
      // Saved either way — but a reminder the OS refused has to be said out
      // loud, not reported as a success.
      if (failure != null) {
        showReminderFailure(failure, name: name);
      } else {
        AppUtils.showResultDialog(
          success: true,
          title: 'activity_added'.tr,
          message: 'item_reminder_added'.trParams({'name': name}),
        );
      }
    } catch (e) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'failed_add_activity'.tr,
      );
    } finally {
      isLoading = false;
    }
  }

  Future<void> updateActivity() async {
    if (editingActivity == null || !_validateForm()) return;
    isLoading = true;
    try {
      await ReminderScheduler.cancelActivity(editingActivity!);
      final updated = editingActivity!.copyWith(
        name: nameController.text.trim(),
        time: selectedTime,
        notificationType: selectedNotifType,
        isActive: isActive,
        alarmSound: selectedAlarmSound,
        clearAlarmSound: selectedAlarmSound == null,
      );
      await StorageService.to.updateActivity(updated);
      final idx = activities.indexWhere((a) => a.id == updated.id);
      if (idx != -1) activities = [...activities]..[idx] = updated;
      _refreshCounts();
      final failure = updated.isActive
          ? await ReminderScheduler.scheduleActivity(updated)
          : null;
      final name = updated.name;
      _resetForm();
      AppNavigator.back();
      if (failure != null) {
        showReminderFailure(failure, name: name);
      } else {
        AppUtils.showResultDialog(
          success: true,
          title: 'activity_updated'.tr,
          message: 'item_updated'.trParams({'name': name}),
        );
      }
    } catch (e) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'failed_update_activity'.tr,
      );
    } finally {
      isLoading = false;
    }
  }

  /// See `MedicineController.deleteMedicine` for [closeEditor].
  Future<void> deleteActivity(Activity activity,
      {bool closeEditor = false}) async {
    final confirmed = await AppUtils.showConfirmDialog(
      title: 'activity_delete_title'.tr,
      message: 'delete_confirm_message'.trParams({'name': activity.name}),
      confirmText: 'delete'.tr,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed) return;
    isLoading = true;
    try {
      await ReminderScheduler.cancelActivity(activity);
      await StorageService.to.deleteActivity(activity.id);
      activities = [...activities]..removeWhere((a) => a.id == activity.id);
      _refreshCounts();
      if (closeEditor) {
        _resetForm();
        AppNavigator.back();
      }
      AppUtils.showSuccess(
        'item_deleted'.trParams({'name': activity.name}),
        title: 'deleted'.tr,
      );
    } catch (e) {
      AppUtils.showError('failed_delete_activity'.tr);
    } finally {
      isLoading = false;
    }
  }

  Future<void> toggleActive(Activity activity) async {
    try {
      final updated = activity.copyWith(isActive: !activity.isActive);
      await StorageService.to.updateActivity(updated);
      final idx = activities.indexWhere((a) => a.id == activity.id);
      if (idx != -1) activities = [...activities]..[idx] = updated;
      _refreshCounts();
      if (updated.isActive) {
        final failure = await ReminderScheduler.scheduleActivity(updated);
        if (failure != null) {
          showReminderFailureBrief(failure, name: updated.name);
        } else {
          AppUtils.showInfo(
              'item_reminders_enabled'.trParams({'name': updated.name}));
        }
      } else {
        await ReminderScheduler.cancelActivity(updated);
        AppUtils.showInfo('item_reminders_paused'.trParams({'name': updated.name}));
      }
    } catch (e) {
      AppUtils.showError('failed_update_activity_status'.tr);
    }
  }

  void prepareForAdd() {
    editingActivity = null;
    _resetForm();
  }

  void prepareForEdit(Activity activity) {
    editingActivity = activity;
    nameController.text = activity.name;
    nameInputRx = activity.name;
    selectedTime = activity.time;
    selectedNotifType = activity.notificationType;
    selectedAlarmSound = activity.alarmSound;
    isActive = activity.isActive;
  }

  void setTime(TimeOfDay time) => selectedTime = time;
  void setNotifType(String type) => selectedNotifType = type;

  bool _validateForm() {
    if (nameController.text.trim().isEmpty) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'activity_name_required'.tr,
      );
      return false;
    }
    if (nameController.text.trim().length < 2) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'activity_name_too_short'.tr,
      );
      return false;
    }
    return true;
  }

  void _resetForm() {
    nameController.clear();
    nameInputRx = '';
    selectedTime = const TimeOfDay(hour: 7, minute: 0);
    selectedNotifType = AppConstants.notifTypeNotification;
    selectedAlarmSound = null;
    isActive = true;
    editingActivity = null;
  }

  void setSearchQuery(String query) => searchQuery = query;
  void clearSearch() => searchQuery = '';
}