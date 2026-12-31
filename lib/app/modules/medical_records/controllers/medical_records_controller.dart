import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medi_assist/core/localization/medical_labels.dart';
import 'package:medi_assist/core/constants/app_constants.dart';
import 'package:medi_assist/core/services/storage_service.dart';
import 'package:medi_assist/core/utils/app_utils.dart';
import 'package:medi_assist/core/utils/medical_units.dart';
import 'package:medi_assist/core/utils/id_generator.dart';
import 'package:medi_assist/models/medical_record_model.dart';
import 'package:medi_assist/core/state/app_container.dart';
import 'package:medi_assist/core/state/live_notifier.dart';
import 'package:medi_assist/core/localization/translator.dart';
import 'package:medi_assist/core/navigation/app_navigator.dart';

/// What the MedicalRecords screens show.
@immutable
class MedicalRecordsState {
  const MedicalRecordsState({
    this.allRecords = const [],
    this.filteredRecords = const [],
    this.isLoading = false,
    this.currentType = '',
    required this.selectedMonth,
    required this.selectedYear,
    this.selectedCategory = '',
    required this.selectedDateTime,
  });

  // ─── State ───────────────────────────────────────────────────────────────────
  final List<MedicalRecord> allRecords;

  /// Records of [currentType] in the selected month — what a metric's detail
  /// screen lists. The overview works from [allRecords] and is not filtered.
  final List<MedicalRecord> filteredRecords;

  final bool isLoading;
  final String currentType;

  // Month filter, applied per metric on its detail screen.
  final int selectedMonth;

  final int selectedYear;
  final String selectedCategory;
  final DateTime selectedDateTime;

  MedicalRecordsState copyWith({
    List<MedicalRecord>? allRecords,
    List<MedicalRecord>? filteredRecords,
    bool? isLoading,
    String? currentType,
    int? selectedMonth,
    int? selectedYear,
    String? selectedCategory,
    DateTime? selectedDateTime,
  }) =>
      MedicalRecordsState(
        allRecords: allRecords ?? this.allRecords,
        filteredRecords: filteredRecords ?? this.filteredRecords,
        isLoading: isLoading ?? this.isLoading,
        currentType: currentType ?? this.currentType,
        selectedMonth: selectedMonth ?? this.selectedMonth,
        selectedYear: selectedYear ?? this.selectedYear,
        selectedCategory: selectedCategory ?? this.selectedCategory,
        selectedDateTime: selectedDateTime ?? this.selectedDateTime,
      );
}

final medicalRecordsControllerProvider =
    NotifierProvider.autoDispose<MedicalRecordsController, MedicalRecordsState>(
        MedicalRecordsController.new);

class MedicalRecordsController extends LiveNotifier<MedicalRecordsState> {
  static MedicalRecordsController get to =>
      appContainer.read(medicalRecordsControllerProvider.notifier);

  @override
  MedicalRecordsState get initialState => MedicalRecordsState(
        selectedMonth: DateTime.now().month,
        selectedYear: DateTime.now().year,
        selectedDateTime: DateTime.now(),
      );

  List<MedicalRecord> get allRecords => state.allRecords;
  set allRecords(List<MedicalRecord> value) =>
      state = state.copyWith(allRecords: value);

  List<MedicalRecord> get filteredRecords => state.filteredRecords;
  set filteredRecords(List<MedicalRecord> value) =>
      state = state.copyWith(filteredRecords: value);

  bool get isLoading => state.isLoading;
  set isLoading(bool value) => state = state.copyWith(isLoading: value);

  String get currentType => state.currentType;
  set currentType(String value) => state = state.copyWith(currentType: value);

  int get selectedMonth => state.selectedMonth;
  set selectedMonth(int value) => state = state.copyWith(selectedMonth: value);

  int get selectedYear => state.selectedYear;
  set selectedYear(int value) => state = state.copyWith(selectedYear: value);

  String get selectedCategory => state.selectedCategory;
  set selectedCategory(String value) =>
      state = state.copyWith(selectedCategory: value);

  DateTime get selectedDateTime => state.selectedDateTime;
  set selectedDateTime(DateTime value) =>
      state = state.copyWith(selectedDateTime: value);

  // ─── Form State ──────────────────────────────────────────────────────────────
  final resultController = TextEditingController();
  final notesController = TextEditingController();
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
    isLoading = true;
    try {
      final data = StorageService.to.getMedicalRecords();
      allRecords = List.of(data);
      _applyFilters();
    } catch (e) {
      AppUtils.showError('failed_load_records'.tr);
    } finally {
      isLoading = false;
    }
  }

  /// Opens a metric on the month of its latest entry (or the current month
  /// when it has none), so it never opens on an empty month while older
  /// readings exist.
  void loadRecordsByType(String type) {
    currentType = type;
    _showMonthOf(latestRecordOfType(type)?.dateTime ?? DateTime.now());
  }

  /// Whether [currentType] has any entries at all, in any month.
  bool get currentTypeHasRecords =>
      allRecords.any((r) => r.type == currentType);

  /// Years offered by the filter: the last five, extended back to the
  /// earliest entry of [currentType], newest first.
  List<int> get selectableYears {
    final now = DateTime.now().year;
    var earliest = now - 4;
    var latest = now;
    for (final r in allRecords) {
      if (r.type != currentType) continue;
      if (r.dateTime.year < earliest) earliest = r.dateTime.year;
      if (r.dateTime.year > latest) latest = r.dateTime.year;
    }
    if (selectedYear < earliest) earliest = selectedYear;
    if (selectedYear > latest) latest = selectedYear;
    return [for (var y = latest; y >= earliest; y--) y];
  }

  /// All records, newest first — the overview's recent-entries list.
  List<MedicalRecord> get recentRecords =>
      allRecords.toList()..sort((a, b) => b.dateTime.compareTo(a.dateTime));

  void _showMonthOf(DateTime dt) {
    selectedMonth = dt.month;
    selectedYear = dt.year;
    _applyFilters();
  }

  void setMonth(int month) {
    selectedMonth = month;
    _applyFilters();
  }

  void setYear(int year) {
    selectedYear = year;
    _applyFilters();
  }

  void _applyFilters() {
    final records = allRecords
        .where((r) =>
            r.type == currentType &&
            r.dateTime.month == selectedMonth &&
            r.dateTime.year == selectedYear)
        .toList()
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    filteredRecords = List.of(records);
  }

  void _filterByCurrentType() {
    _applyFilters();
  }

  // ─── Add Record ──────────────────────────────────────────────────────────────
  Future<void> addRecord(String type) async {
    if (!_validateForm(type)) return;

    isLoading = true;
    try {
      final record = MedicalRecord(
        id: IdGenerator.generate(),
        type: type,
        category: selectedCategory.isEmpty ? null : selectedCategory,
        result: MedicalUnits.toStored(type, resultController.text.trim()),
        dateTime: selectedDateTime,
        notes: notesController.text.trim().isEmpty
            ? null
            : notesController.text.trim(),
      );

      await StorageService.to.addMedicalRecord(record);
      allRecords = [...allRecords, record];
      _showMonthOf(record.dateTime);

      _resetForm();
      AppNavigator.back();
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
      isLoading = false;
    }
  }

  // ─── Update Record ───────────────────────────────────────────────────────────
  Future<void> updateRecord(String type) async {
    if (editingRecord == null) return;
    if (!_validateForm(type)) return;

    isLoading = true;
    try {
      final updated = editingRecord!.copyWith(
        category: selectedCategory.isEmpty ? null : selectedCategory,
        result: MedicalUnits.toStored(type, resultController.text.trim()),
        dateTime: selectedDateTime,
        notes: notesController.text.trim().isEmpty
            ? null
            : notesController.text.trim(),
      );

      await StorageService.to.updateMedicalRecord(updated);
      final idx = allRecords.indexWhere((r) => r.id == updated.id);
      if (idx != -1) allRecords = [...allRecords]..[idx] = updated;
      _showMonthOf(updated.dateTime);

      _resetForm();
      AppNavigator.back();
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
      isLoading = false;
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

    isLoading = true;
    try {
      await StorageService.to.deleteMedicalRecord(record.id);
      allRecords = [...allRecords]..removeWhere((r) => r.id == record.id);
      _filterByCurrentType();
      AppUtils.showSuccess('medical_record_deleted'.tr, title: 'deleted'.tr);
    } catch (e) {
      AppUtils.showError('failed_delete_record'.tr);
    } finally {
      isLoading = false;
    }
  }

  // ─── Form Helpers ─────────────────────────────────────────────────────────────
  void prepareForAdd(String type) {
    editingRecord = null;
    _resetForm();
    currentType = type;
    // Set default category
    final categories = getCategoriesForType(type);
    if (categories.isNotEmpty) {
      selectedCategory = categories.first;
    }
  }

  void prepareForEdit(MedicalRecord record) {
    editingRecord = record;
    currentType = record.type;
    resultController.text =
        MedicalLabels.result(record.type, record.result);
    notesController.text = record.notes ?? '';
    selectedCategory = record.category ?? '';
    selectedDateTime = record.dateTime;
  }

  void setCategory(String category) => selectedCategory = category;

  void setDateTime(DateTime dt) => selectedDateTime = dt;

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
    selectedCategory = '';
    selectedDateTime = DateTime.now();
    editingRecord = null;
  }
}