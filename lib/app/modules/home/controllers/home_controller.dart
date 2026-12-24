import 'package:get/get.dart';

// ✅ FIXED: All relative imports — no package:medi_assist/
import '../../../../core/services/boot_health.dart';
import '../../../../core/services/permission_service.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/utils/time_utils.dart';

class HomeController extends GetxController {
  static HomeController get to => Get.find();

  // ─── Reactive state ──────────────────────────────────────────────────────────
  final RxString greeting = ''.obs;
  final RxMap<String, bool> permissionStatus = <String, bool>{}.obs;
  final RxBool showPermissionBanner = false.obs;

  /// The phone blocked the app from starting after its last restart, so
  /// reminders were off until now. See `BootHealth`.
  final RxBool showBootWarning = false.obs;

  // ─── Reactive summary counts ─────────────────────────────────────────────────
  final RxInt activeMedicineCount = 0.obs;
  final RxInt activeMealCount = 0.obs;
  final RxInt activeActivityCount = 0.obs;
  final RxInt totalRecordsCount = 0.obs;
  final RxInt activeRepeatCount = 0.obs;

  /// Active prayer reminders plus active custom prayer events.
  final RxInt activePrayerCount = 0.obs;

  /// Whether the prayer card belongs on the dashboard. Mirrored from the
  /// settings box so turning the module off in Settings removes the card
  /// without the user having to pull to refresh.
  final RxBool prayerModuleEnabled = true.obs;

  // ─── Lifecycle ───────────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    _init();
  }

  Future<void> _init() async {
    greeting.value = TimeUtils.getGreeting();
    refreshCounts();
    // Use cached permission status — don't spam Android permission APIs
    await _refreshPermissionsCached();
    await checkBootHealth();
  }

  // ─── Restart health ──────────────────────────────────────────────────────────
  Future<void> checkBootHealth() async {
    showBootWarning.value = await BootHealth.shouldWarn();
  }

  Future<void> openAutoStartSettings() => BootHealth.openAutoStartSettings();

  Future<void> dismissBootWarning() async {
    showBootWarning.value = false;
    await BootHealth.dismissForThisBoot();
  }

  // ─── Counts ──────────────────────────────────────────────────────────────────
  void refreshCounts() {
    try {
      activeMedicineCount.value =
          StorageService.to.getMedicines().where((m) => m.isActive).length;
      activeMealCount.value =
          StorageService.to.getMeals().where((m) => m.isActive).length;
      activeActivityCount.value =
          StorageService.to.getActivities().where((a) => a.isActive).length;
      totalRecordsCount.value = StorageService.to.getMedicalRecords().length;
      activeRepeatCount.value = StorageService.to
          .getRepeatReminders()
          .where((r) => r.isActive)
          .length;
      activePrayerCount.value = StorageService.to
              .getPrayerReminders()
              .where((r) => r.isActive)
              .length +
          StorageService.to.getCustomPrayers().where((c) => c.isActive).length;
      prayerModuleEnabled.value = StorageService.to.isPrayerModuleEnabled;
    } catch (e) {
      // Non-critical — counts stay at previous value
    }
  }

  // ─── Permissions ─────────────────────────────────────────────────────────────
  /// Fast check — uses Android API only if needed
  Future<void> _refreshPermissionsCached() async {
    try {
      final status = await PermissionService.to.checkAllPermissions();
      permissionStatus.assignAll(status);
      showPermissionBanner.value = !status.values.every((v) => v);
    } catch (_) {
      showPermissionBanner.value = false;
    }
  }

  /// Full check — always calls Android APIs (use for settings/manual refresh)
  Future<void> checkPermissions() async {
    final status = await PermissionService.to.checkAllPermissions();
    permissionStatus.assignAll(status);
    showPermissionBanner.value = !status.values.every((v) => v);
  }

  Future<void> requestPermissions() async {
    await PermissionService.to.requestAllPermissions();
    await checkPermissions();
  }

  // ─── Refresh greeting + counts ───────────────────────────────────────────────
  void refreshGreeting() {
    greeting.value = TimeUtils.getGreeting();
    refreshCounts();
  }
}
