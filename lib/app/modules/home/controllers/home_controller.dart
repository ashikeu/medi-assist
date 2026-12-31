import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get/get.dart';

// ✅ FIXED: All relative imports — no package:medi_assist/
import '../../../../core/services/boot_health.dart';
import '../../../../core/services/permission_service.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/utils/time_utils.dart';
import '../../../../core/state/app_container.dart';
import '../../../../core/state/live_notifier.dart';

/// What the Home screens show.
@immutable
class HomeState {
  const HomeState({
    this.greeting = '',
    this.permissionStatus = const {},
    this.showPermissionBanner = false,
    this.showBootWarning = false,
    this.activeMedicineCount = 0,
    this.activeMealCount = 0,
    this.activeActivityCount = 0,
    this.totalRecordsCount = 0,
    this.activeRepeatCount = 0,
    this.activePrayerCount = 0,
    this.prayerModuleEnabled = true,
  });

  // ─── Reactive state ──────────────────────────────────────────────────────────
  final String greeting;

  final Map<String, bool> permissionStatus;
  final bool showPermissionBanner;

  /// The phone blocked the app from starting after its last restart, so
  /// reminders were off until now. See `BootHealth`.
  final bool showBootWarning;

  // ─── Reactive summary counts ─────────────────────────────────────────────────
  final int activeMedicineCount;

  final int activeMealCount;
  final int activeActivityCount;
  final int totalRecordsCount;
  final int activeRepeatCount;

  /// Active prayer reminders plus active custom prayer events.
  final int activePrayerCount;

  /// Whether the prayer card belongs on the dashboard. Mirrored from the
  /// settings box so turning the module off in Settings removes the card
  /// without the user having to pull to refresh.
  final bool prayerModuleEnabled;

  HomeState copyWith({
    String? greeting,
    Map<String, bool>? permissionStatus,
    bool? showPermissionBanner,
    bool? showBootWarning,
    int? activeMedicineCount,
    int? activeMealCount,
    int? activeActivityCount,
    int? totalRecordsCount,
    int? activeRepeatCount,
    int? activePrayerCount,
    bool? prayerModuleEnabled,
  }) =>
      HomeState(
        greeting: greeting ?? this.greeting,
        permissionStatus: permissionStatus ?? this.permissionStatus,
        showPermissionBanner: showPermissionBanner ?? this.showPermissionBanner,
        showBootWarning: showBootWarning ?? this.showBootWarning,
        activeMedicineCount: activeMedicineCount ?? this.activeMedicineCount,
        activeMealCount: activeMealCount ?? this.activeMealCount,
        activeActivityCount: activeActivityCount ?? this.activeActivityCount,
        totalRecordsCount: totalRecordsCount ?? this.totalRecordsCount,
        activeRepeatCount: activeRepeatCount ?? this.activeRepeatCount,
        activePrayerCount: activePrayerCount ?? this.activePrayerCount,
        prayerModuleEnabled: prayerModuleEnabled ?? this.prayerModuleEnabled,
      );
}

final homeControllerProvider =
    NotifierProvider.autoDispose<HomeController, HomeState>(HomeController.new);

class HomeController extends LiveNotifier<HomeState> {
  static HomeController get to =>
      appContainer.read(homeControllerProvider.notifier);

  @override
  HomeState get initialState => const HomeState();

  String get greeting => state.greeting;
  set greeting(String value) => state = state.copyWith(greeting: value);

  Map<String, bool> get permissionStatus => state.permissionStatus;
  set permissionStatus(Map<String, bool> value) =>
      state = state.copyWith(permissionStatus: value);

  bool get showPermissionBanner => state.showPermissionBanner;
  set showPermissionBanner(bool value) =>
      state = state.copyWith(showPermissionBanner: value);

  bool get showBootWarning => state.showBootWarning;
  set showBootWarning(bool value) =>
      state = state.copyWith(showBootWarning: value);

  int get activeMedicineCount => state.activeMedicineCount;
  set activeMedicineCount(int value) =>
      state = state.copyWith(activeMedicineCount: value);

  int get activeMealCount => state.activeMealCount;
  set activeMealCount(int value) =>
      state = state.copyWith(activeMealCount: value);

  int get activeActivityCount => state.activeActivityCount;
  set activeActivityCount(int value) =>
      state = state.copyWith(activeActivityCount: value);

  int get totalRecordsCount => state.totalRecordsCount;
  set totalRecordsCount(int value) =>
      state = state.copyWith(totalRecordsCount: value);

  int get activeRepeatCount => state.activeRepeatCount;
  set activeRepeatCount(int value) =>
      state = state.copyWith(activeRepeatCount: value);

  int get activePrayerCount => state.activePrayerCount;
  set activePrayerCount(int value) =>
      state = state.copyWith(activePrayerCount: value);

  bool get prayerModuleEnabled => state.prayerModuleEnabled;
  set prayerModuleEnabled(bool value) =>
      state = state.copyWith(prayerModuleEnabled: value);

  // ─── Lifecycle ───────────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    _init();
  }

  Future<void> _init() async {
    greeting = TimeUtils.getGreeting();
    refreshCounts();
    // Use cached permission status — don't spam Android permission APIs
    await _refreshPermissionsCached();
    await checkBootHealth();
  }

  // ─── Restart health ──────────────────────────────────────────────────────────
  Future<void> checkBootHealth() async {
    showBootWarning = await BootHealth.shouldWarn();
  }

  Future<void> openAutoStartSettings() => BootHealth.openAutoStartSettings();

  Future<void> dismissBootWarning() async {
    showBootWarning = false;
    await BootHealth.dismissForThisBoot();
  }

  // ─── Counts ──────────────────────────────────────────────────────────────────
  void refreshCounts() {
    try {
      activeMedicineCount =
          StorageService.to.getMedicines().where((m) => m.isActive).length;
      activeMealCount =
          StorageService.to.getMeals().where((m) => m.isActive).length;
      activeActivityCount =
          StorageService.to.getActivities().where((a) => a.isActive).length;
      totalRecordsCount = StorageService.to.getMedicalRecords().length;
      activeRepeatCount = StorageService.to
          .getRepeatReminders()
          .where((r) => r.isActive)
          .length;
      activePrayerCount = StorageService.to
              .getPrayerReminders()
              .where((r) => r.isActive)
              .length +
          StorageService.to.getCustomPrayers().where((c) => c.isActive).length;
      prayerModuleEnabled = StorageService.to.isPrayerModuleEnabled;
    } catch (e) {
      // Non-critical — counts stay at previous value
    }
  }

  // ─── Permissions ─────────────────────────────────────────────────────────────
  /// Fast check — uses Android API only if needed
  Future<void> _refreshPermissionsCached() async {
    try {
      final status = await PermissionService.to.checkAllPermissions();
      permissionStatus = Map.of(status);
      showPermissionBanner = !status.values.every((v) => v);
    } catch (_) {
      showPermissionBanner = false;
    }
  }

  /// Full check — always calls Android APIs (use for settings/manual refresh)
  Future<void> checkPermissions() async {
    final status = await PermissionService.to.checkAllPermissions();
    permissionStatus = Map.of(status);
    showPermissionBanner = !status.values.every((v) => v);
  }

  Future<void> requestPermissions() async {
    await PermissionService.to.requestAllPermissions();
    await checkPermissions();
  }

  // ─── Refresh greeting + counts ───────────────────────────────────────────────
  void refreshGreeting() {
    greeting = TimeUtils.getGreeting();
    refreshCounts();
  }
}
