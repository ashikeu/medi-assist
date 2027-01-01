import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/alarm_sound_service.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/services/permission_service.dart';
import '../../../../core/services/prayer_service.dart';
import '../../../../core/services/reminder_scheduler.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/state/app_container.dart';
import '../../../../core/services/backup_service.dart';
import '../../../../core/utils/app_utils.dart';
import '../../../../core/widgets/reminder_failure_notice.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/localization/app_locales.dart';
import '../../../../core/localization/localized_digits.dart';
import '../../../../models/alarm_sound_model.dart';
import '../../activity/controllers/activity_controller.dart';
import '../../repeat_reminder/controllers/repeat_reminder_controller.dart';
import '../../home/controllers/home_controller.dart';
import '../../meal/controllers/meal_controller.dart';
import '../../medical_records/controllers/medical_records_controller.dart';
import '../../medicine/controllers/medicine_controller.dart';
import '../../../../core/state/live_notifier.dart';
import '../../../../core/localization/translator.dart';

/// What the Settings screens show.
@immutable
class SettingsState {
  const SettingsState({
    this.isLoadingPermissions = false,
    this.permissionStatus = const {},
    this.pendingNotifCount = 0,
    this.snoozeMinutes = AppConstants.defaultSnoozeMinutes,
    this.temperatureUnit = AppConstants.defaultTemperatureUnit,
    this.weightUnit = AppConstants.defaultWeightUnit,
    required this.languageTag,
    this.prayerLocationLabel = '',
    this.defaultAlarmSound,
    this.alarmVolume = AppConstants.defaultAlarmVolume,
    this.followSilentMode = false,
  });

  // ─── Observable state ────────────────────────────────────────────────────────
  final bool isLoadingPermissions;

  final Map<String, bool> permissionStatus;
  final int pendingNotifCount;
  final int snoozeMinutes;

  /// Unit body temperature is shown and typed in (Fahrenheit by default).
  final String temperatureUnit;

  /// Unit body weight is shown and typed in (kilograms by default).
  final String weightUnit;

  /// Language tag currently in effect, e.g. `bn_BD`.
  ///
  /// `Translator.locale` is the real source of truth; this mirrors it so the picker
  /// can repaint its tick the instant a row is tapped.
  final String languageTag;

  /// The prayer location, as the Settings row shows it. Mirrored into an
  /// observable so the row updates the moment the user picks somewhere new
  /// and comes back, without this screen having to be rebuilt from scratch.
  final String prayerLocationLabel;

  /// The app-wide default alarm sound, as an observable the picker row can
  /// drive directly. It is never null here — this *is* the default, so it has
  /// nothing to inherit from.
  final AlarmSound? defaultAlarmSound;

  /// Alarm loudness, 0.1–1.0. Tracks the slider live; persisted on release.
  final double alarmVolume;

  /// Silence notifications and alarms while the phone is on silent/vibrate.
  final bool followSilentMode;

  SettingsState copyWith({
    bool? isLoadingPermissions,
    Map<String, bool>? permissionStatus,
    int? pendingNotifCount,
    int? snoozeMinutes,
    String? temperatureUnit,
    String? weightUnit,
    String? languageTag,
    String? prayerLocationLabel,
    AlarmSound? Function()? defaultAlarmSound,
    double? alarmVolume,
    bool? followSilentMode,
  }) =>
      SettingsState(
        isLoadingPermissions: isLoadingPermissions ?? this.isLoadingPermissions,
        permissionStatus: permissionStatus ?? this.permissionStatus,
        pendingNotifCount: pendingNotifCount ?? this.pendingNotifCount,
        snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
        temperatureUnit: temperatureUnit ?? this.temperatureUnit,
        weightUnit: weightUnit ?? this.weightUnit,
        languageTag: languageTag ?? this.languageTag,
        prayerLocationLabel: prayerLocationLabel ?? this.prayerLocationLabel,
        defaultAlarmSound: defaultAlarmSound != null
            ? defaultAlarmSound()
            : this.defaultAlarmSound,
        alarmVolume: alarmVolume ?? this.alarmVolume,
        followSilentMode: followSilentMode ?? this.followSilentMode,
      );
}

final settingsControllerProvider =
    NotifierProvider.autoDispose<SettingsController, SettingsState>(
        SettingsController.new);

class SettingsController extends LiveNotifier<SettingsState> {
  static SettingsController get to =>
      appContainer.read(settingsControllerProvider.notifier);

  @override
  SettingsState get initialState => SettingsState(
        languageTag: AppLocales.fallback.tag,
      );

  bool get isLoadingPermissions => state.isLoadingPermissions;
  set isLoadingPermissions(bool value) =>
      state = state.copyWith(isLoadingPermissions: value);

  Map<String, bool> get permissionStatus => state.permissionStatus;
  set permissionStatus(Map<String, bool> value) =>
      state = state.copyWith(permissionStatus: value);

  int get pendingNotifCount => state.pendingNotifCount;
  set pendingNotifCount(int value) =>
      state = state.copyWith(pendingNotifCount: value);

  int get snoozeMinutes => state.snoozeMinutes;
  set snoozeMinutes(int value) => state = state.copyWith(snoozeMinutes: value);

  String get temperatureUnit => state.temperatureUnit;
  set temperatureUnit(String value) =>
      state = state.copyWith(temperatureUnit: value);

  String get weightUnit => state.weightUnit;
  set weightUnit(String value) => state = state.copyWith(weightUnit: value);

  String get languageTag => state.languageTag;
  set languageTag(String value) => state = state.copyWith(languageTag: value);

  String get prayerLocationLabel => state.prayerLocationLabel;
  set prayerLocationLabel(String value) =>
      state = state.copyWith(prayerLocationLabel: value);

  AlarmSound? get defaultAlarmSound => state.defaultAlarmSound;
  set defaultAlarmSound(AlarmSound? value) =>
      state = state.copyWith(defaultAlarmSound: () => value);

  double get alarmVolume => state.alarmVolume;
  set alarmVolume(double value) => state = state.copyWith(alarmVolume: value);

  bool get followSilentMode => state.followSilentMode;
  set followSilentMode(bool value) =>
      state = state.copyWith(followSilentMode: value);

  // ─── Lifecycle ───────────────────────────────────────────────────────────────
  ProviderSubscription<int>? _prayerRevisionSubscription;

  @override
  void onInit() {
    super.onInit();
    _loadPersistedSettings();
    _loadStatus();
  }

  // ─── Load persisted settings from storage on every open ──────────────────────
  // ✅ This ensures settings are NEVER reset — always loaded from persistent storage
  void _loadPersistedSettings() {
    snoozeMinutes = StorageService.to.snoozeMinutes;
    temperatureUnit = StorageService.to.temperatureUnit;
    weightUnit = StorageService.to.weightUnit;
    languageTag = AppLocales.current.tag;
    prayerLocationLabel = PrayerService.to.location.displayName;
    defaultAlarmSound = AlarmSoundService.to.defaultSound;
    alarmVolume = StorageService.to.alarmVolume;
    followSilentMode = StorageService.to.followSilentMode;
    // Restore any other persisted settings here
  }

  // ─── Alarm sound ─────────────────────────────────────────────────────────────
  /// Changes the sound every reminder that has not chosen its own will play.
  ///
  /// Already-scheduled alarms carry the old sound baked in — both in the OS
  /// schedule and in the native re-arm mirror — so they have to be re-armed,
  /// the same reason a language change reschedules everything.
  Future<void> setDefaultAlarmSound(AlarmSound? sound) async {
    final chosen = sound ?? AlarmSound.appDefault;
    defaultAlarmSound = chosen;
    await AlarmSoundService.to.setDefaultSound(chosen);
    await ReminderScheduler.rescheduleAllFromStorage(force: true);
    AppUtils.showSuccess(
      'alarm_sound_default_changed'.trParams({'sound': chosen.displayLabel}),
    );
  }

  // ─── Alarm volume ────────────────────────────────────────────────────────────
  /// Persists the level the slider was released at. Like a sound change, the
  /// level is baked into every armed alarm and its native re-arm mirror, so
  /// they are all re-armed with it.
  Future<void> setAlarmVolume(double volume) async {
    final level = volume.clamp(AppConstants.minAlarmVolume, 1.0);
    alarmVolume = level;
    if (level == StorageService.to.alarmVolume) return;
    await StorageService.to.setAlarmVolume(level);
    await ReminderScheduler.rescheduleAllFromStorage(force: true);
  }

  // ─── Silent mode ─────────────────────────────────────────────────────────────
  /// Whether reminders go quiet when the phone is on silent or vibrate.
  ///
  /// Three things carry this outside the widget tree, like a language change:
  /// the native alarm gate (which decides with no Flutter running), the
  /// notification channels (whose audio stream Android fixes at creation, so
  /// the other mode's set is swapped in), and every scheduled notification,
  /// which names its channel and so has to be re-armed onto the new one.
  Future<void> setFollowSilentMode(bool value) async {
    if (followSilentMode == value) return;
    followSilentMode = value;
    await StorageService.to.setFollowSilentMode(value);
    await AlarmSoundService.syncSilentModeSetting(value);
    await NotificationService.refreshChannels();
    await ReminderScheduler.rescheduleAllFromStorage(force: true);
    AppUtils.showSuccess(value
        ? 'settings_follow_silent_on'.tr
        : 'settings_follow_silent_off'.tr);
  }

  /// Plays the default alarm sound once at the slider's current level.
  Future<void> previewAlarmVolume() => AlarmSoundService.to.preview(
        AlarmSoundService.to.defaultSound,
        volume: alarmVolume,
      );

  @override
  void onClose() {
    // Ends any preview, which also puts the phone's alarm volume back.
    AlarmSoundService.to.stopPreview();
    _prayerRevisionSubscription?.close();
    super.onClose();
  }

  @override
  void onReady() {
    super.onReady();
    // The location screen is reached from here, so refresh the row's label
    // when this screen becomes visible again.
    _prayerRevisionSubscription =
        appContainer.listen<int>(prayerRevisionProvider, (_, _) {
      prayerLocationLabel = PrayerService.to.location.displayName;
    });
  }

  // ─── Language ────────────────────────────────────────────────────────────────
  /// Switches the app's language and persists the choice.
  ///
  /// Takes effect immediately: `AppLocales.change` calls
  /// `Translator.updateLocale`, which rebuilds every screen, so there is nothing for the user to restart.
  Future<void> changeLanguage(AppLanguage language) async {
    if (languageTag == language.tag) return;

    await AppLocales.change(language);
    languageTag = language.tag;

    // The screens repaint themselves, but two things live outside the widget
    // tree and would otherwise stay in the old language indefinitely:
    //
    //  * the Android notification channels, whose names and descriptions the
    //    user sees in system Settings;
    //  * every already-scheduled reminder, whose title and body were baked in
    //    when it was scheduled — including the copy mirrored to the native
    //    re-arm store, which is what keeps alarms repeating while the app is
    //    closed.
    await NotificationService.refreshChannels();
    await ReminderScheduler.rescheduleAllFromStorage(force: true);

    // Read after the switch, so the confirmation itself is already in the new
    // language — the first proof to the user that it worked.
    AppUtils.showSuccess(
      'settings_language_changed'.trParams({'language': language.name}),
    );
  }

  Future<void> _loadStatus() async {
    await refreshPermissions();
    await loadPendingNotifications();
  }

  // ─── Permissions ─────────────────────────────────────────────────────────────
  Future<void> refreshPermissions() async {
    isLoadingPermissions = true;
    try {
      final status = await PermissionService.to.checkAllPermissions();
      permissionStatus = Map.of(status);
    } finally {
      isLoadingPermissions = false;
    }
  }

  Future<void> requestAllPermissions() async {
    await PermissionService.to.requestAllPermissions();
    await StorageService.to.setPermissionAsked();
    await refreshPermissions();
  }

  Future<void> openBatterySettings() async {
    await PermissionService.to.requestBatteryOptimizationPermission();
    await refreshPermissions();
  }

  Future<void> openAlarmSettings() async {
    await PermissionService.to.requestExactAlarmPermission();
    await refreshPermissions();
  }

  // ─── Temperature unit ────────────────────────────────────────────────────────
  /// Only changes how temperatures are shown and typed — records keep storing
  /// Celsius, so nothing saved has to be rewritten.
  Future<void> setTemperatureUnit(String unit) async {
    if (temperatureUnit == unit) return;
    temperatureUnit = unit;
    await StorageService.to.setTemperatureUnit(unit);
    _repaintMedicalRecords();
    AppUtils.showSuccess('settings_temperature_unit_changed'.trParams({
      'unit': unit == AppConstants.temperatureCelsius
          ? 'unit_celsius'.tr
          : 'unit_fahrenheit'.tr,
    }));
  }

  // ─── Weight unit ─────────────────────────────────────────────────────────────
  /// Only changes how weights are shown and typed — records keep storing kg.
  Future<void> setWeightUnit(String unit) async {
    if (weightUnit == unit) return;
    weightUnit = unit;
    await StorageService.to.setWeightUnit(unit);
    _repaintMedicalRecords();
    AppUtils.showSuccess('settings_weight_unit_changed'.trParams({
      'unit': unit == AppConstants.weightPound
          ? 'unit_pound'.tr
          : 'unit_kilogram'.tr,
    }));
  }

  /// Repaints any medical-records screen still alive under this one.
  void _repaintMedicalRecords() {
    if (!appContainer.exists(medicalRecordsControllerProvider)) return;
    final records = MedicalRecordsController.to;
    // New lists, because the records themselves have not changed.
    records.allRecords = [...records.allRecords];
    records.filteredRecords = [...records.filteredRecords];
  }

  // ─── Snooze duration ─────────────────────────────────────────────────────────
  Future<void> setSnoozeMinutes(int minutes) async {
    snoozeMinutes = minutes;
    // ✅ Persist immediately — won't reset on app restart
    await StorageService.to.setSnoozeMinutes(minutes);
    AppUtils.showSuccess('settings_snooze_duration'.trParams({'minutes': minutes.localizedDigits}));
  }

  // ─── Test notification ────────────────────────────────────────────────────────
  Future<void> sendTestNotification() async {
    await NotificationService.to.showImmediateNotification(
      id: 9999,
      title: '🔔 ${'settings_test_notification_title'.tr}',
      body: 'settings_test_notification_body'.tr,
      channelId: AppConstants.medicineChannelId,
      channelName: AppConstants.medicineChannelName,
      payload: 'test',
    );
    AppUtils.showSuccess('settings_test_notification_sent'.tr);
  }

  // ─── Pending notifications ────────────────────────────────────────────────────
  Future<void> loadPendingNotifications() async {
    final pending = await NotificationService.to.getPending();
    pendingNotifCount = pending.length;
  }

  // ─── Reschedule all ───────────────────────────────────────────────────────────
  Future<void> rescheduleAll() async {
    try {
      // The same sweep the app runs on launch, not a second copy of it —
      // going through `rescheduleAllFromStorage` is what keeps this from
      // overlapping a sweep that is already in flight.
      final failure =
          await ReminderScheduler.rescheduleAllFromStorage(force: true);

      // ✅ Update last reschedule timestamp
      await StorageService.to.setLastRescheduleDate(DateTime.now());

      await loadPendingNotifications();
      // This button exists because reminders stopped working. Reporting
      // success when the OS refused half of them is how the user ends up
      // pressing it again tomorrow with the same result.
      if (failure != null) {
        AppUtils.showResultDialog(
          success: false,
          title: 'reminder_not_scheduled'.tr,
          message: 'reschedule_partial'.tr,
          actionLabel: 'open_settings'.tr,
          onAction: () => fixScheduleFailure(failure),
        );
      } else {
        AppUtils.showSuccess('settings_reschedule_success'.tr);
      }
    } catch (e) {
      AppUtils.showError('settings_reschedule_failed'.tr);
    }
  }

  // ─── Clear all data ───────────────────────────────────────────────────────────
  Future<void> clearAllData() async {
    final confirmed = await AppUtils.showConfirmDialog(
      title: 'settings_clear_data'.tr,
      message: 'settings_clear_data_message'.tr,
      confirmText: 'settings_clear_data_button'.tr,
      cancelText: 'cancel'.tr,
      confirmColor: Colors.red,
      icon: Icons.warning_amber_rounded,
    );

    if (!confirmed) return;

    try {
      // Must cancel alarms too, not just notifications. The entities are about
      // to be deleted, so anything left scheduled would keep ringing daily with
      // no UI left to turn it off.
      await ReminderScheduler.cancelEverything();

      // ✅ clearAllData() only clears user data, NOT settings
      await StorageService.to.clearAllData();

      await loadPendingNotifications();
      AppUtils.showSuccess(
        'settings_data_cleared_detail'.tr,
        title: 'settings_data_cleared'.tr,
      );
    } catch (e) {
      AppUtils.showError('settings_clear_data_failed'.tr);
    }
  }

  // ─── Export Backup ────────────────────────────────────────────────────────────
  Future<void> exportBackup() async {
    final result = await BackupService.to.exportData();
    switch (result) {
      case BackupResult.success:
        AppUtils.showSuccess('settings_export_success'.tr);
      case BackupResult.cancelled:
        break;
      case BackupResult.failed:
        AppUtils.showError('settings_export_failed'.tr);
    }
  }

  // ─── Import Backup ────────────────────────────────────────────────────────────
  Future<void> importBackup() async {
    final result = await BackupService.to.importData();
    switch (result) {
      case BackupResult.success:
        _reloadLiveControllers();
        await loadPendingNotifications();
        AppUtils.showSuccess(
          'settings_import_success'.tr,
          title: 'settings_import_complete'.tr,
        );
      case BackupResult.cancelled:
        break;
      case BackupResult.failed:
        AppUtils.showError('settings_import_failed'.tr);
    }
  }

  /// Refreshes whichever list controllers are currently alive so restored data
  /// shows immediately, instead of telling the user to restart the app.
  void _reloadLiveControllers() {
    if (appContainer.exists(medicineControllerProvider)) {
      MedicineController.to.loadMedicines();
    }
    if (appContainer.exists(mealControllerProvider)) {
      MealController.to.loadMeals();
    }
    if (appContainer.exists(activityControllerProvider)) {
      ActivityController.to.loadActivities();
    }
    if (appContainer.exists(repeatReminderControllerProvider)) {
      RepeatReminderController.to.loadReminders();
    }
    if (appContainer.exists(medicalRecordsControllerProvider)) {
      MedicalRecordsController.to.loadAllRecords();
    }
    if (appContainer.exists(homeControllerProvider)) {
      HomeController.to.refreshCounts();
    }
  }
}