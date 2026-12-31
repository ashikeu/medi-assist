import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medi_assist/core/localization/localized_digits.dart';
import 'package:medi_assist/core/constants/app_constants.dart';
import 'package:medi_assist/core/services/reminder_scheduler.dart';
import 'package:medi_assist/core/widgets/reminder_failure_notice.dart';
import 'package:medi_assist/core/services/storage_service.dart';
import 'package:medi_assist/core/utils/app_utils.dart';
import 'package:medi_assist/core/utils/id_generator.dart';
import 'package:medi_assist/models/alarm_sound_model.dart';
import 'package:medi_assist/models/medicine_model.dart';
import 'package:medi_assist/core/state/app_container.dart';
import 'package:medi_assist/core/state/live_notifier.dart';
import 'package:medi_assist/core/localization/translator.dart';
import 'package:medi_assist/core/navigation/app_navigator.dart';

/// What the Medicine screens show.
@immutable
class MedicineState {
  const MedicineState({
    this.medicines = const [],
    this.isLoading = false,
    this.searchQuery = '',
    this.activeMedicinesCount = 0,
    this.selectedTimes = const [],
    this.selectedNotifType = AppConstants.notifTypeNotification,
    this.selectedAlarmSound,
    this.isActive = true,
  });

  final List<Medicine> medicines;
  final bool isLoading;
  final String searchQuery;
  final int activeMedicinesCount;
  final List<TimeOfDay> selectedTimes;
  final String selectedNotifType;

  /// The alarm sound for the item being edited. `null` means the reminder
  /// follows the app-wide default, which is what an untouched form leaves it
  /// as.
  final AlarmSound? selectedAlarmSound;

  final bool isActive;

  MedicineState copyWith({
    List<Medicine>? medicines,
    bool? isLoading,
    String? searchQuery,
    int? activeMedicinesCount,
    List<TimeOfDay>? selectedTimes,
    String? selectedNotifType,
    AlarmSound? Function()? selectedAlarmSound,
    bool? isActive,
  }) =>
      MedicineState(
        medicines: medicines ?? this.medicines,
        isLoading: isLoading ?? this.isLoading,
        searchQuery: searchQuery ?? this.searchQuery,
        activeMedicinesCount: activeMedicinesCount ?? this.activeMedicinesCount,
        selectedTimes: selectedTimes ?? this.selectedTimes,
        selectedNotifType: selectedNotifType ?? this.selectedNotifType,
        selectedAlarmSound: selectedAlarmSound != null
            ? selectedAlarmSound()
            : this.selectedAlarmSound,
        isActive: isActive ?? this.isActive,
      );
}

final medicineControllerProvider =
    NotifierProvider.autoDispose<MedicineController, MedicineState>(
        MedicineController.new);

class MedicineController extends LiveNotifier<MedicineState> {
  static MedicineController get to =>
      appContainer.read(medicineControllerProvider.notifier);

  @override
  MedicineState get initialState => const MedicineState();

  List<Medicine> get medicines => state.medicines;
  set medicines(List<Medicine> value) =>
      state = state.copyWith(medicines: value);

  bool get isLoading => state.isLoading;
  set isLoading(bool value) => state = state.copyWith(isLoading: value);

  String get searchQuery => state.searchQuery;
  set searchQuery(String value) => state = state.copyWith(searchQuery: value);

  int get activeMedicinesCount => state.activeMedicinesCount;
  set activeMedicinesCount(int value) =>
      state = state.copyWith(activeMedicinesCount: value);

  List<TimeOfDay> get selectedTimes => state.selectedTimes;
  set selectedTimes(List<TimeOfDay> value) =>
      state = state.copyWith(selectedTimes: value);

  String get selectedNotifType => state.selectedNotifType;
  set selectedNotifType(String value) =>
      state = state.copyWith(selectedNotifType: value);

  AlarmSound? get selectedAlarmSound => state.selectedAlarmSound;
  set selectedAlarmSound(AlarmSound? value) =>
      state = state.copyWith(selectedAlarmSound: () => value);

  bool get isActive => state.isActive;
  set isActive(bool value) => state = state.copyWith(isActive: value);

  final nameController = TextEditingController();

  Medicine? editingMedicine;

  List<Medicine> get filteredMedicines {
    if (searchQuery.isEmpty) return medicines;
    return medicines
        .where((m) =>
            m.name.toLowerCase().contains(searchQuery.toLowerCase()))
        .toList();
  }

  @override
  void onInit() {
    super.onInit();
    loadMedicines();
  }

  @override
  void onClose() {
    nameController.dispose();
    super.onClose();
  }

  void _refreshCounts() {
    activeMedicinesCount = medicines.where((m) => m.isActive).length;
  }

  void loadMedicines() {
    isLoading = true;
    try {
      final data = StorageService.to.getMedicines();
      medicines = List.of(data);
      _refreshCounts(); // ✅
    } catch (e) {
      AppUtils.showError('failed_load_medicines'.tr);
    } finally {
      isLoading = false;
    }
  }

  Future<void> addMedicine() async {
    if (!_validateForm()) return;
    isLoading = true;
    try {
      final medicine = Medicine(
        id: IdGenerator.generate(),
        name: nameController.text.trim(),
        times: List.from(selectedTimes),
        notificationType: selectedNotifType,
        isActive: isActive,
        alarmSound: selectedAlarmSound,
      );
      await StorageService.to.addMedicine(medicine);
      medicines = [...medicines, medicine];
      _refreshCounts(); // ✅
      final failure = medicine.isActive
          ? await ReminderScheduler.scheduleMedicine(medicine)
          : null;
      final name = medicine.name;
      _resetForm();
      AppNavigator.back();
      // The medicine is saved either way — but if the OS refused its reminder,
      // saying "added" and nothing else is how a user finds out at the dose
      // they miss.
      if (failure != null) {
        showReminderFailure(failure, name: name);
      } else {
        AppUtils.showResultDialog(
          success: true,
          title: 'medicine_added'.tr,
          message: 'item_reminder_added'.trParams({'name': name}),
        );
      }
    } catch (e) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'failed_add_medicine'.tr,
      );
    } finally {
      isLoading = false;
    }
  }

  Future<void> updateMedicine() async {
    if (editingMedicine == null || !_validateForm()) return;
    isLoading = true;
    try {
      await ReminderScheduler.cancelMedicine(editingMedicine!);
      final updated = editingMedicine!.copyWith(
        name: nameController.text.trim(),
        times: List.from(selectedTimes),
        notificationType: selectedNotifType,
        isActive: isActive,
        alarmSound: selectedAlarmSound,
        clearAlarmSound: selectedAlarmSound == null,
      );
      await StorageService.to.updateMedicine(updated);
      final idx = medicines.indexWhere((m) => m.id == updated.id);
      if (idx != -1) medicines = [...medicines]..[idx] = updated;
      _refreshCounts(); // ✅
      final failure = updated.isActive
          ? await ReminderScheduler.scheduleMedicine(updated)
          : null;
      final name = updated.name;
      _resetForm();
      AppNavigator.back();
      if (failure != null) {
        showReminderFailure(failure, name: name);
      } else {
        AppUtils.showResultDialog(
          success: true,
          title: 'medicine_updated'.tr,
          message: 'item_updated'.trParams({'name': name}),
        );
      }
    } catch (e) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'failed_update_medicine'.tr,
      );
    } finally {
      isLoading = false;
    }
  }

  /// [closeEditor] is set when called from the edit screen, which closes
  /// before the success message so `AppNavigator.back()` pops the route, not the
  /// snackbar.
  Future<void> deleteMedicine(Medicine medicine,
      {bool closeEditor = false}) async {
    final confirmed = await AppUtils.showConfirmDialog(
      title: 'medicine_delete_title'.tr,
      message: 'delete_confirm_message'.trParams({'name': medicine.name}),
      confirmText: 'delete'.tr,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed) return;
    isLoading = true;
    try {
      await ReminderScheduler.cancelMedicine(medicine);
      await StorageService.to.deleteMedicine(medicine.id);
      medicines = [...medicines]..removeWhere((m) => m.id == medicine.id);
      _refreshCounts(); // ✅
      if (closeEditor) {
        _resetForm();
        AppNavigator.back();
      }
      AppUtils.showSuccess(
        'item_deleted'.trParams({'name': medicine.name}),
        title: 'deleted'.tr,
      );
    } catch (e) {
      AppUtils.showError('failed_delete_medicine'.tr);
    } finally {
      isLoading = false;
    }
  }

  Future<void> toggleActive(Medicine medicine) async {
    try {
      final updated = medicine.copyWith(isActive: !medicine.isActive);
      await StorageService.to.updateMedicine(updated);
      final idx = medicines.indexWhere((m) => m.id == medicine.id);
      if (idx != -1) medicines = [...medicines]..[idx] = updated;
      _refreshCounts(); // ✅
      if (updated.isActive) {
        final failure = await ReminderScheduler.scheduleMedicine(updated);
        if (failure != null) {
          showReminderFailureBrief(failure, name: updated.name);
        } else {
          AppUtils.showInfo(
              'item_reminders_enabled'.trParams({'name': updated.name}));
        }
      } else {
        await ReminderScheduler.cancelMedicine(updated);
        AppUtils.showInfo('item_reminders_paused'.trParams({'name': updated.name}));
      }
    } catch (e) {
      AppUtils.showError('failed_update_medicine_status'.tr);
    }
  }

  void prepareForAdd() {
    editingMedicine = null;
    _resetForm();
  }

  void prepareForEdit(Medicine medicine) {
    editingMedicine = medicine;
    nameController.text = medicine.name;
    selectedTimes = List.of(medicine.times);
    selectedNotifType = medicine.notificationType;
    selectedAlarmSound = medicine.alarmSound;
    isActive = medicine.isActive;
  }

  void addTime(TimeOfDay time) {
    if (selectedTimes.length >= ReminderScheduler.maxMedicineTimes) {
      // Slot N uses reminder ID `base + N`, and bases are 10 apart — an 11th
      // time would silently overwrite another medicine's reminder.
      AppUtils.showWarning(
        'time_max_reached'.trParams({
          'count': ReminderScheduler.maxMedicineTimes.localizedDigits,
        }),
      );
      return;
    }
    final exists = selectedTimes.any((t) => t.hour == time.hour && t.minute == time.minute);
    if (!exists) {
      selectedTimes = [...selectedTimes, time];
      selectedTimes = [...selectedTimes]..sort((a, b) => (a.hour * 60 + a.minute) - (b.hour * 60 + b.minute));
    } else {
      AppUtils.showWarning('time_already_added'.tr);
    }
  }

  void removeTime(int index) {
    if (selectedTimes.length > 1) {
      selectedTimes = [...selectedTimes]..removeAt(index);
    } else {
      AppUtils.showWarning('time_at_least_one'.tr);
    }
  }

  void setNotifType(String type) => selectedNotifType = type;

  bool _validateForm() {
    if (nameController.text.trim().isEmpty) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'medicine_name_required'.tr,
      );
      return false;
    }
    if (selectedTimes.isEmpty) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'time_add_at_least_one'.tr,
      );
      return false;
    }
    return true;
  }

  void _resetForm() {
    nameController.clear();
    selectedTimes = [];
    selectedNotifType = AppConstants.notifTypeNotification;
    selectedAlarmSound = null;
    isActive = true;
    editingMedicine = null;
  }

  void setSearchQuery(String query) => searchQuery = query;
  void clearSearch() => searchQuery = '';
}