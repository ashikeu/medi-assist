import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medi_assist/core/constants/app_constants.dart';
import 'package:medi_assist/core/services/reminder_scheduler.dart';
import 'package:medi_assist/core/services/storage_service.dart';
import 'package:medi_assist/core/widgets/reminder_failure_notice.dart';
import 'package:medi_assist/core/utils/app_utils.dart';
import 'package:medi_assist/core/utils/id_generator.dart';
import 'package:medi_assist/models/alarm_sound_model.dart';
import 'package:medi_assist/models/meal_model.dart';
import 'package:medi_assist/core/state/app_container.dart';
import 'package:medi_assist/core/state/live_notifier.dart';
import 'package:medi_assist/core/localization/translator.dart';
import 'package:medi_assist/core/navigation/app_navigator.dart';

/// What the Meal screens show.
@immutable
class MealState {
  const MealState({
    this.meals = const [],
    this.isLoading = false,
    this.searchQuery = '',
    this.activeMealsCount = 0,
    this.selectedTime = const TimeOfDay(hour: 8, minute: 0),
    this.selectedNotifType = AppConstants.notifTypeNotification,
    this.selectedAlarmSound,
    this.isActive = true,
  });

  final List<Meal> meals;
  final bool isLoading;
  final String searchQuery;
  final int activeMealsCount;
  final TimeOfDay selectedTime;
  final String selectedNotifType;

  /// The alarm sound for the item being edited. `null` means the reminder
  /// follows the app-wide default, which is what an untouched form leaves it
  /// as.
  final AlarmSound? selectedAlarmSound;

  final bool isActive;

  MealState copyWith({
    List<Meal>? meals,
    bool? isLoading,
    String? searchQuery,
    int? activeMealsCount,
    TimeOfDay? selectedTime,
    String? selectedNotifType,
    AlarmSound? Function()? selectedAlarmSound,
    bool? isActive,
  }) =>
      MealState(
        meals: meals ?? this.meals,
        isLoading: isLoading ?? this.isLoading,
        searchQuery: searchQuery ?? this.searchQuery,
        activeMealsCount: activeMealsCount ?? this.activeMealsCount,
        selectedTime: selectedTime ?? this.selectedTime,
        selectedNotifType: selectedNotifType ?? this.selectedNotifType,
        selectedAlarmSound: selectedAlarmSound != null
            ? selectedAlarmSound()
            : this.selectedAlarmSound,
        isActive: isActive ?? this.isActive,
      );
}

final mealControllerProvider =
    NotifierProvider.autoDispose<MealController, MealState>(MealController.new);

class MealController extends LiveNotifier<MealState> {
  static MealController get to =>
      appContainer.read(mealControllerProvider.notifier);

  @override
  MealState get initialState => const MealState();

  List<Meal> get meals => state.meals;
  set meals(List<Meal> value) => state = state.copyWith(meals: value);

  bool get isLoading => state.isLoading;
  set isLoading(bool value) => state = state.copyWith(isLoading: value);

  String get searchQuery => state.searchQuery;
  set searchQuery(String value) => state = state.copyWith(searchQuery: value);

  int get activeMealsCount => state.activeMealsCount;
  set activeMealsCount(int value) =>
      state = state.copyWith(activeMealsCount: value);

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

  Meal? editingMeal;

  List<Meal> get filteredMeals {
    if (searchQuery.isEmpty) return meals;
    return meals
        .where((m) =>
            m.name.toLowerCase().contains(searchQuery.toLowerCase()))
        .toList();
  }

  @override
  void onInit() {
    super.onInit();
    loadMeals();
  }

  @override
  void onClose() {
    nameController.dispose();
    super.onClose();
  }

  void _refreshCounts() {
    activeMealsCount = meals.where((m) => m.isActive).length;
  }

  void loadMeals() {
    isLoading = true;
    try {
      final data = StorageService.to.getMeals();
      meals = List.of(data);
      _refreshCounts();
    } catch (e) {
      AppUtils.showError('failed_load_meals'.tr);
    } finally {
      isLoading = false;
    }
  }

  Future<void> addMeal() async {
    if (!_validateForm()) return;
    isLoading = true;
    try {
      final meal = Meal(
        id: IdGenerator.generate(),
        name: nameController.text.trim(),
        time: selectedTime,
        notificationType: selectedNotifType,
        isActive: isActive,
        alarmSound: selectedAlarmSound,
      );
      await StorageService.to.addMeal(meal);
      meals = [...meals, meal];
      _refreshCounts();
      final failure =
          meal.isActive ? await ReminderScheduler.scheduleMeal(meal) : null;
      final name = meal.name;
      _resetForm();
      AppNavigator.back();
      // Saved either way — but a reminder the OS refused has to be said out
      // loud, not reported as a success.
      if (failure != null) {
        showReminderFailure(failure, name: name);
      } else {
        AppUtils.showResultDialog(
          success: true,
          title: 'meal_added'.tr,
          message: 'item_reminder_added'.trParams({'name': name}),
        );
      }
    } catch (e) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'failed_add_meal'.tr,
      );
    } finally {
      isLoading = false;
    }
  }

  Future<void> updateMeal() async {
    if (editingMeal == null || !_validateForm()) return;
    isLoading = true;
    try {
      await ReminderScheduler.cancelMeal(editingMeal!);
      final updated = editingMeal!.copyWith(
        name: nameController.text.trim(),
        time: selectedTime,
        notificationType: selectedNotifType,
        isActive: isActive,
        alarmSound: selectedAlarmSound,
        clearAlarmSound: selectedAlarmSound == null,
      );
      await StorageService.to.updateMeal(updated);
      final idx = meals.indexWhere((m) => m.id == updated.id);
      if (idx != -1) meals = [...meals]..[idx] = updated;
      _refreshCounts();
      final failure = updated.isActive
          ? await ReminderScheduler.scheduleMeal(updated)
          : null;
      final name = updated.name;
      _resetForm();
      AppNavigator.back();
      if (failure != null) {
        showReminderFailure(failure, name: name);
      } else {
        AppUtils.showResultDialog(
          success: true,
          title: 'meal_updated'.tr,
          message: 'item_updated'.trParams({'name': name}),
        );
      }
    } catch (e) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'failed_update_meal'.tr,
      );
    } finally {
      isLoading = false;
    }
  }

  /// See `MedicineController.deleteMedicine` for [closeEditor].
  Future<void> deleteMeal(Meal meal, {bool closeEditor = false}) async {
    final confirmed = await AppUtils.showConfirmDialog(
      title: 'meal_delete_title'.tr,
      message: 'delete_confirm_message'.trParams({'name': meal.name}),
      confirmText: 'delete'.tr,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed) return;
    isLoading = true;
    try {
      await ReminderScheduler.cancelMeal(meal);
      await StorageService.to.deleteMeal(meal.id);
      meals = [...meals]..removeWhere((m) => m.id == meal.id);
      _refreshCounts();
      if (closeEditor) {
        _resetForm();
        AppNavigator.back();
      }
      AppUtils.showSuccess(
        'item_deleted'.trParams({'name': meal.name}),
        title: 'deleted'.tr,
      );
    } catch (e) {
      AppUtils.showError('failed_delete_meal'.tr);
    } finally {
      isLoading = false;
    }
  }

  Future<void> toggleActive(Meal meal) async {
    try {
      final updated = meal.copyWith(isActive: !meal.isActive);
      await StorageService.to.updateMeal(updated);
      final idx = meals.indexWhere((m) => m.id == meal.id);
      if (idx != -1) meals = [...meals]..[idx] = updated;
      _refreshCounts();
      if (updated.isActive) {
        final failure = await ReminderScheduler.scheduleMeal(updated);
        if (failure != null) {
          showReminderFailureBrief(failure, name: updated.name);
        } else {
          AppUtils.showInfo(
              'item_reminders_enabled'.trParams({'name': updated.name}));
        }
      } else {
        await ReminderScheduler.cancelMeal(updated);
        AppUtils.showInfo('item_reminders_paused'.trParams({'name': updated.name}));
      }
    } catch (e) {
      AppUtils.showError('failed_update_meal_status'.tr);
    }
  }

  void prepareForAdd() {
    editingMeal = null;
    _resetForm();
  }

  void prepareForEdit(Meal meal) {
    editingMeal = meal;
    nameController.text = meal.name;
    selectedTime = meal.time;
    selectedNotifType = meal.notificationType;
    selectedAlarmSound = meal.alarmSound;
    isActive = meal.isActive;
  }

  void setTime(TimeOfDay time) => selectedTime = time;
  void setNotifType(String type) => selectedNotifType = type;

  bool _validateForm() {
    if (nameController.text.trim().isEmpty) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'meal_name_required'.tr,
      );
      return false;
    }
    if (nameController.text.trim().length < 2) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'meal_name_too_short'.tr,
      );
      return false;
    }
    return true;
  }

  void _resetForm() {
    nameController.clear();
    selectedTime = const TimeOfDay(hour: 8, minute: 0);
    selectedNotifType = AppConstants.notifTypeNotification;
    selectedAlarmSound = null;
    isActive = true;
    editingMeal = null;
  }

  void setSearchQuery(String query) => searchQuery = query;
  void clearSearch() => searchQuery = '';
}