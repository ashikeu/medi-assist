import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:medi_assist/core/localization/medical_labels.dart';
import 'package:medi_assist/core/constants/app_constants.dart';
import 'package:medi_assist/core/services/storage_service.dart';
import 'package:medi_assist/core/utils/app_utils.dart';
import 'package:medi_assist/core/utils/medical_units.dart';
import 'package:medi_assist/core/utils/id_generator.dart';
import 'package:medi_assist/models/medical_record_model.dart';


class MedicalRecordsController extends GetxController {
  static MedicalRecordsController get to => Get.find();

  // ─── State ───────────────────────────────────────────────────────────────────
  final RxList<MedicalRecord> allRecords = <MedicalRecord>[].obs;
  /// Records of [currentType] in the selected month — what a metric's detail
  /// screen lists. The overview works from [allRecords] and is not filtered.
  final RxList<MedicalRecord> filteredRecords = <MedicalRecord>[].obs;
  final RxBool isLoading = false.obs;
  final RxString currentType = ''.obs;
  // Month filter, applied per metric on its detail screen.
  final RxInt selectedMonth = DateTime.now().month.obs;
  final RxInt selectedYear = DateTime.now().year.obs;

  // ─── Form State ──────────────────────────────────────────────────────────────
  final resultController = TextEditingController();
  final notesController = TextEditingController();
  final RxString selectedCategory = ''.obs;
  final Rx<DateTime> selectedDateTime = DateTime.now().obs;
  MedicalRecord? editingRecord;

  // ─── Summary Stats per type ──────────────────────────────────────────────────
  Map<String, int> get recordCountByType {
    final map = <String, int>{};
    for (final type in AppConstants.medicalRecordTypes) {
      map[type] = allRecords.where((r) => r.type == type).length;
    }
    return map;
  }

  MedicalRecord? latestRecordOfType(String type) {
    final records = allRecords.where((r) => r.type == type).toList();
    if (records.isEmpty) return null;
    records.sort((a, b) => b.dateTime.compareTo(a.dateTime));
    return records.first;
  }

  // ─── Category options based on type ──────────────────────────────────────────
  List<String> getCategoriesForType(String type) {
    switch (type) {
      case AppConstants.recordBloodPressure:
        return AppConstants.bloodPressureCategories;
      case AppConstants.recordHeartRate:
        return AppConstants.heartRateCategories;
      case AppConstants.recordOxygenLevel:
        return AppConstants.oxygenCategories;
      case AppConstants.recordDiabetesLevel:
        return AppConstants.diabetesCategories;
      case AppConstants.recordTemperature:
        return AppConstants.temperatureCategories;
      case AppConstants.recordWeight:
        return AppConstants.weightCategories;
      default:
        return [];
    }
  }

  String getUnitForType(String type) {
    return AppConstants.medicalRecordUnits[type] ?? '';
  }

  String getLabelForType(String type) {
    return MedicalLabels.type(type);
  }

  // ─── Lifecycle ───────────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    loadAllRecords();
  }

  @override
  void onClose() {
    resultController.dispose();
    notesController.dispose();
    super.onClose();
  }

  // ─── Load ────────────────────────────────────────────────────────────────────
  void loadAllRecords() {
    isLoading.value = true;
    try {
      final data = StorageService.to.getMedicalRecords();
      allRecords.assignAll(data);
      _applyFilters();
    } catch (e) {
      AppUtils.showError('failed_load_records'.tr);
    } finally {
      isLoading.value = false;
    }
  }

  /// Opens a metric on the month of its latest entry (or the current month
  /// when it has none), so it never opens on an empty month while older
  /// readings exist.
  void loadRecordsByType(String type) {
    currentType.value = type;
    _showMonthOf(latestRecordOfType(type)?.dateTime ?? DateTime.now());
  }

  /// Whether [currentType] has any entries at all, in any month.
  bool get currentTypeHasRecords =>
      allRecords.any((r) => r.type == currentType.value);

  /// Years offered by the filter: the last five, extended back to the
  /// earliest entry of [currentType], newest first.
  List<int> get selectableYears {
    final now = DateTime.now().year;
    var earliest = now - 4;
    var latest = now;
    for (final r in allRecords) {
      if (r.type != currentType.value) continue;
      if (r.dateTime.year < earliest) earliest = r.dateTime.year;
      if (r.dateTime.year > latest) latest = r.dateTime.year;
    }
    if (selectedYear.value < earliest) earliest = selectedYear.value;
    if (selectedYear.value > latest) latest = selectedYear.value;
    return [for (var y = latest; y >= earliest; y--) y];
  }

  /// All records, newest first — the overview's recent-entries list.
  List<MedicalRecord> get recentRecords =>
      allRecords.toList()..sort((a, b) => b.dateTime.compareTo(a.dateTime));

  void _showMonthOf(DateTime dt) {
    selectedMonth.value = dt.month;
    selectedYear.value = dt.year;
    _applyFilters();
  }

  void setMonth(int month) {
    selectedMonth.value = month;
    _applyFilters();
  }

  void setYear(int year) {
    selectedYear.value = year;
    _applyFilters();
  }

  void _applyFilters() {
    final records = allRecords
        .where((r) =>
            r.type == currentType.value &&
            r.dateTime.month == selectedMonth.value &&
            r.dateTime.year == selectedYear.value)
        .toList()
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    filteredRecords.assignAll(records);
  }

  void _filterByCurrentType() {
    _applyFilters();
  }

  // ─── Add Record ──────────────────────────────────────────────────────────────
  Future<void> addRecord(String type) async {
    if (!_validateForm(type)) return;

    isLoading.value = true;
    try {
      final record = MedicalRecord(
        id: IdGenerator.generate(),
        type: type,
        category: selectedCategory.value.isEmpty ? null : selectedCategory.value,
        result: MedicalUnits.toStored(type, resultController.text.trim()),
        dateTime: selectedDateTime.value,
        notes: notesController.text.trim().isEmpty
            ? null
            : notesController.text.trim(),
      );

      await StorageService.to.addMedicalRecord(record);
      allRecords.add(record);
      _showMonthOf(record.dateTime);

      _resetForm();
      Get.back();
      AppUtils.showResultDialog(
        success: true,
        title: 'medical_added_for'.trParams({'label': getLabelForType(type)}),
        message: 'medical_record_saved'.tr,
      );
    } catch (e) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'failed_save_record'.tr,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Update Record ───────────────────────────────────────────────────────────
  Future<void> updateRecord(String type) async {
    if (editingRecord == null) return;
    if (!_validateForm(type)) return;

    isLoading.value = true;
    try {
      final updated = editingRecord!.copyWith(
        category: selectedCategory.value.isEmpty ? null : selectedCategory.value,
        result: MedicalUnits.toStored(type, resultController.text.trim()),
        dateTime: selectedDateTime.value,
        notes: notesController.text.trim().isEmpty
            ? null
            : notesController.text.trim(),
      );

      await StorageService.to.updateMedicalRecord(updated);
      final idx = allRecords.indexWhere((r) => r.id == updated.id);
      if (idx != -1) allRecords[idx] = updated;
      _showMonthOf(updated.dateTime);

      _resetForm();
      Get.back();
      AppUtils.showResultDialog(
        success: true,
        title: 'updated'.tr,
        message: 'medical_record_updated'.tr,
      );
    } catch (e) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'failed_update_record'.tr,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Delete Record ───────────────────────────────────────────────────────────
  Future<void> deleteRecord(MedicalRecord record) async {
    final confirmed = await AppUtils.showConfirmDialog(
      title: 'medical_delete_title'.tr,
      message: 'medical_delete_message'.tr,
      confirmText: 'delete'.tr,
      icon: Icons.delete_outline_rounded,
    );

    if (!confirmed) return;

    isLoading.value = true;
    try {
      await StorageService.to.deleteMedicalRecord(record.id);
      allRecords.removeWhere((r) => r.id == record.id);
      _filterByCurrentType();
      AppUtils.showSuccess('medical_record_deleted'.tr, title: 'deleted'.tr);
    } catch (e) {
      AppUtils.showError('failed_delete_record'.tr);
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Form Helpers ─────────────────────────────────────────────────────────────
  void prepareForAdd(String type) {
    editingRecord = null;
    _resetForm();
    currentType.value = type;
    // Set default category
    final categories = getCategoriesForType(type);
    if (categories.isNotEmpty) {
      selectedCategory.value = categories.first;
    }
  }

  void prepareForEdit(MedicalRecord record) {
    editingRecord = record;
    currentType.value = record.type;
    resultController.text =
        MedicalLabels.result(record.type, record.result);
    notesController.text = record.notes ?? '';
    selectedCategory.value = record.category ?? '';
    selectedDateTime.value = record.dateTime;
  }

  void setCategory(String category) => selectedCategory.value = category;

  void setDateTime(DateTime dt) => selectedDateTime.value = dt;

  bool _validateForm(String type) {
    if (resultController.text.trim().isEmpty) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'medical_result_required'.tr,
      );
      return false;
    }
    return true;
  }

  void _resetForm() {
    resultController.clear();
    notesController.clear();
    selectedCategory.value = '';
    selectedDateTime.value = DateTime.now();
    editingRecord = null;
  }
}