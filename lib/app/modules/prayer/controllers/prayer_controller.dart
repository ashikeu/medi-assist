import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/data/location_catalog.dart';
import '../../../../core/prayer/calculation_params.dart';
import '../../../../core/services/device_location_service.dart';
import '../../../../core/services/prayer_service.dart';
import '../../../../core/services/reminder_scheduler.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/state/app_container.dart';
import '../../../../core/utils/app_utils.dart';
import '../../../../core/widgets/reminder_failure_notice.dart';
import '../../../../core/utils/id_generator.dart';
import '../../../../core/utils/time_utils.dart';
import '../../home/controllers/home_controller.dart';
import '../../../../models/alarm_sound_model.dart';
import '../../../../models/prayer_location_model.dart';
import '../../../../models/prayer_reminder_model.dart';
import '../../../../models/prayer_settings_model.dart';
import '../../../../core/state/live_notifier.dart';
import '../../../../core/localization/translator.dart';
import '../../../../core/navigation/app_navigator.dart';

/// What the Prayer screens show.
@immutable
class PrayerState {
  const PrayerState({
    required this.selectedDate,
    this.schedule = const [],
    this.locationLabel = '',
    this.methodLabel = '',
    this.nextPrayerId = '',
    this.nextPrayerName = '',
    this.nextPrayerTime = '',
    this.countdown = '',
    this.currentPrayerId = '',
    required this.calendarMonth,
    this.calendarIsMonthly = true,
    this.calendarRows = const [],
    this.reminders = const [],
    this.customEvents = const [],
    this.isBusy = false,
    this.moduleEnabled = true,
    this.pickerCountryCode = '',
    this.pickerDivision = '',
    this.pickerDistrict = '',
    this.pickerArea = '',
    this.isLocating = false,
    required this.formPrayerId,
    this.formOffsetMinutes = 0,
    this.formUsesExactTime = false,
    this.formExactTime = const TimeOfDay(hour: 5, minute: 0),
    this.formAlarmSound,
    this.formNotifType = AppConstants.notifTypeNotification,
    this.formPlaySound = true,
    this.formVibrate = true,
    this.formLoopAudio = false,
    this.formActive = true,
    this.customIsAnchored = true,
    required this.customAnchorId,
    this.customOffsetMinutes = 30,
    this.customFixedTime = const TimeOfDay(hour: 21, minute: 0),
  });

  /// The date being shown, in the *location's* calendar.
  final DateTime selectedDate;

  /// Today's schedule rows. A plain list rather than a computed getter so the
  /// astronomical maths runs once per change, not once per rebuild.
  final List<PrayerScheduleEntry> schedule;

  final String locationLabel;
  final String methodLabel;

  // ─── Next prayer ──────────────────────────────────────────────────────────
  final String nextPrayerId;

  final String nextPrayerName;
  final String nextPrayerTime;
  final String countdown;
  final String currentPrayerId;

  // ─── Calendar ─────────────────────────────────────────────────────────────
  /// First day of the month the calendar is showing.
  final DateTime calendarMonth;

  final bool calendarIsMonthly;
  final List<PrayerDayRow> calendarRows;

  // ─── Reminders ────────────────────────────────────────────────────────────
  final List<PrayerReminder> reminders;

  final List<CustomPrayerEvent> customEvents;
  final bool isBusy;
  final bool moduleEnabled;

  // ─── Location picker state ────────────────────────────────────────────────
  final String pickerCountryCode;

  final String pickerDivision;
  final String pickerDistrict;
  final String pickerArea;
  final bool isLocating;
  final String formPrayerId;
  final int formOffsetMinutes;

  /// Whether the reminder being edited fires at a fixed clock time rather than
  /// relative to its prayer.
  final bool formUsesExactTime;

  final TimeOfDay formExactTime;
  final AlarmSound? formAlarmSound;
  final String formNotifType;
  final bool formPlaySound;
  final bool formVibrate;
  final bool formLoopAudio;
  final bool formActive;
  final bool customIsAnchored;
  final String customAnchorId;
  final int customOffsetMinutes;
  final TimeOfDay customFixedTime;

  PrayerState copyWith({
    DateTime? selectedDate,
    List<PrayerScheduleEntry>? schedule,
    String? locationLabel,
    String? methodLabel,
    String? nextPrayerId,
    String? nextPrayerName,
    String? nextPrayerTime,
    String? countdown,
    String? currentPrayerId,
    DateTime? calendarMonth,
    bool? calendarIsMonthly,
    List<PrayerDayRow>? calendarRows,
    List<PrayerReminder>? reminders,
    List<CustomPrayerEvent>? customEvents,
    bool? isBusy,
    bool? moduleEnabled,
    String? pickerCountryCode,
    String? pickerDivision,
    String? pickerDistrict,
    String? pickerArea,
    bool? isLocating,
    String? formPrayerId,
    int? formOffsetMinutes,
    bool? formUsesExactTime,
    TimeOfDay? formExactTime,
    AlarmSound? Function()? formAlarmSound,
    String? formNotifType,
    bool? formPlaySound,
    bool? formVibrate,
    bool? formLoopAudio,
    bool? formActive,
    bool? customIsAnchored,
    String? customAnchorId,
    int? customOffsetMinutes,
    TimeOfDay? customFixedTime,
  }) =>
      PrayerState(
        selectedDate: selectedDate ?? this.selectedDate,
        schedule: schedule ?? this.schedule,
        locationLabel: locationLabel ?? this.locationLabel,
        methodLabel: methodLabel ?? this.methodLabel,
        nextPrayerId: nextPrayerId ?? this.nextPrayerId,
        nextPrayerName: nextPrayerName ?? this.nextPrayerName,
        nextPrayerTime: nextPrayerTime ?? this.nextPrayerTime,
        countdown: countdown ?? this.countdown,
        currentPrayerId: currentPrayerId ?? this.currentPrayerId,
        calendarMonth: calendarMonth ?? this.calendarMonth,
        calendarIsMonthly: calendarIsMonthly ?? this.calendarIsMonthly,
        calendarRows: calendarRows ?? this.calendarRows,
        reminders: reminders ?? this.reminders,
        customEvents: customEvents ?? this.customEvents,
        isBusy: isBusy ?? this.isBusy,
        moduleEnabled: moduleEnabled ?? this.moduleEnabled,
        pickerCountryCode: pickerCountryCode ?? this.pickerCountryCode,
        pickerDivision: pickerDivision ?? this.pickerDivision,
        pickerDistrict: pickerDistrict ?? this.pickerDistrict,
        pickerArea: pickerArea ?? this.pickerArea,
        isLocating: isLocating ?? this.isLocating,
        formPrayerId: formPrayerId ?? this.formPrayerId,
        formOffsetMinutes: formOffsetMinutes ?? this.formOffsetMinutes,
        formUsesExactTime: formUsesExactTime ?? this.formUsesExactTime,
        formExactTime: formExactTime ?? this.formExactTime,
        formAlarmSound:
            formAlarmSound != null ? formAlarmSound() : this.formAlarmSound,
        formNotifType: formNotifType ?? this.formNotifType,
        formPlaySound: formPlaySound ?? this.formPlaySound,
        formVibrate: formVibrate ?? this.formVibrate,
        formLoopAudio: formLoopAudio ?? this.formLoopAudio,
        formActive: formActive ?? this.formActive,
        customIsAnchored: customIsAnchored ?? this.customIsAnchored,
        customAnchorId: customAnchorId ?? this.customAnchorId,
        customOffsetMinutes: customOffsetMinutes ?? this.customOffsetMinutes,
        customFixedTime: customFixedTime ?? this.customFixedTime,
      );
}

final prayerControllerProvider =
    NotifierProvider.autoDispose<PrayerController, PrayerState>(
        PrayerController.new);

/// Drives every prayer screen: the daily schedule, the calendar, the location
/// picker, the calculation settings and the reminders.
///
/// One controller rather than five because they all read the same two pieces
/// of state — the location and the calculation settings — and every one of
/// them has to repaint when either changes.
class PrayerController extends LiveNotifier<PrayerState> {
  static PrayerController get to =>
      appContainer.read(prayerControllerProvider.notifier);

  @override
  PrayerState get initialState => PrayerState(
        selectedDate: DateTime.now(),
        calendarMonth: DateTime.now(),
        formPrayerId: PrayerKind.fajr.id,
        customAnchorId: PrayerKind.maghrib.id,
      );

  DateTime get selectedDate => state.selectedDate;
  set selectedDate(DateTime value) =>
      state = state.copyWith(selectedDate: value);

  List<PrayerScheduleEntry> get schedule => state.schedule;
  set schedule(List<PrayerScheduleEntry> value) =>
      state = state.copyWith(schedule: value);

  String get locationLabel => state.locationLabel;
  set locationLabel(String value) =>
      state = state.copyWith(locationLabel: value);

  String get methodLabel => state.methodLabel;
  set methodLabel(String value) => state = state.copyWith(methodLabel: value);

  String get nextPrayerId => state.nextPrayerId;
  set nextPrayerId(String value) => state = state.copyWith(nextPrayerId: value);

  String get nextPrayerName => state.nextPrayerName;
  set nextPrayerName(String value) =>
      state = state.copyWith(nextPrayerName: value);

  String get nextPrayerTime => state.nextPrayerTime;
  set nextPrayerTime(String value) =>
      state = state.copyWith(nextPrayerTime: value);

  String get countdown => state.countdown;
  set countdown(String value) => state = state.copyWith(countdown: value);

  String get currentPrayerId => state.currentPrayerId;
  set currentPrayerId(String value) =>
      state = state.copyWith(currentPrayerId: value);

  DateTime get calendarMonth => state.calendarMonth;
  set calendarMonth(DateTime value) =>
      state = state.copyWith(calendarMonth: value);

  bool get calendarIsMonthly => state.calendarIsMonthly;
  set calendarIsMonthly(bool value) =>
      state = state.copyWith(calendarIsMonthly: value);

  List<PrayerDayRow> get calendarRows => state.calendarRows;
  set calendarRows(List<PrayerDayRow> value) =>
      state = state.copyWith(calendarRows: value);

  List<PrayerReminder> get reminders => state.reminders;
  set reminders(List<PrayerReminder> value) =>
      state = state.copyWith(reminders: value);

  List<CustomPrayerEvent> get customEvents => state.customEvents;
  set customEvents(List<CustomPrayerEvent> value) =>
      state = state.copyWith(customEvents: value);

  bool get isBusy => state.isBusy;
  set isBusy(bool value) => state = state.copyWith(isBusy: value);

  bool get moduleEnabled => state.moduleEnabled;
  set moduleEnabled(bool value) => state = state.copyWith(moduleEnabled: value);

  String get pickerCountryCode => state.pickerCountryCode;
  set pickerCountryCode(String value) =>
      state = state.copyWith(pickerCountryCode: value);

  String get pickerDivision => state.pickerDivision;
  set pickerDivision(String value) =>
      state = state.copyWith(pickerDivision: value);

  String get pickerDistrict => state.pickerDistrict;
  set pickerDistrict(String value) =>
      state = state.copyWith(pickerDistrict: value);

  String get pickerArea => state.pickerArea;
  set pickerArea(String value) => state = state.copyWith(pickerArea: value);

  bool get isLocating => state.isLocating;
  set isLocating(bool value) => state = state.copyWith(isLocating: value);

  String get formPrayerId => state.formPrayerId;
  set formPrayerId(String value) => state = state.copyWith(formPrayerId: value);

  int get formOffsetMinutes => state.formOffsetMinutes;
  set formOffsetMinutes(int value) =>
      state = state.copyWith(formOffsetMinutes: value);

  bool get formUsesExactTime => state.formUsesExactTime;
  set formUsesExactTime(bool value) =>
      state = state.copyWith(formUsesExactTime: value);

  TimeOfDay get formExactTime => state.formExactTime;
  set formExactTime(TimeOfDay value) =>
      state = state.copyWith(formExactTime: value);

  AlarmSound? get formAlarmSound => state.formAlarmSound;
  set formAlarmSound(AlarmSound? value) =>
      state = state.copyWith(formAlarmSound: () => value);

  String get formNotifType => state.formNotifType;
  set formNotifType(String value) =>
      state = state.copyWith(formNotifType: value);

  bool get formPlaySound => state.formPlaySound;
  set formPlaySound(bool value) => state = state.copyWith(formPlaySound: value);

  bool get formVibrate => state.formVibrate;
  set formVibrate(bool value) => state = state.copyWith(formVibrate: value);

  bool get formLoopAudio => state.formLoopAudio;
  set formLoopAudio(bool value) => state = state.copyWith(formLoopAudio: value);

  bool get formActive => state.formActive;
  set formActive(bool value) => state = state.copyWith(formActive: value);

  bool get customIsAnchored => state.customIsAnchored;
  set customIsAnchored(bool value) =>
      state = state.copyWith(customIsAnchored: value);

  String get customAnchorId => state.customAnchorId;
  set customAnchorId(String value) =>
      state = state.copyWith(customAnchorId: value);

  int get customOffsetMinutes => state.customOffsetMinutes;
  set customOffsetMinutes(int value) =>
      state = state.copyWith(customOffsetMinutes: value);

  TimeOfDay get customFixedTime => state.customFixedTime;
  set customFixedTime(TimeOfDay value) =>
      state = state.copyWith(customFixedTime: value);

  PrayerService get _prayer => PrayerService.to;

  // ─── Schedule ─────────────────────────────────────────────────────────────

  Timer? _ticker;
  ProviderSubscription<int>? _revisionSubscription;

  final latitudeController = TextEditingController();
  final longitudeController = TextEditingController();
  final offsetController = TextEditingController();

  // ─── Reminder form state ──────────────────────────────────────────────────
  PrayerReminder? editingReminder;
  final reminderTitleController = TextEditingController();
  final reminderMessageController = TextEditingController();

  // ─── Custom event form state ──────────────────────────────────────────────
  CustomPrayerEvent? editingCustomEvent;
  final customNameController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    selectedDate = _prayer.currentDate;
    calendarMonth =
        DateTime(_prayer.currentDate.year, _prayer.currentDate.month, 1);
    moduleEnabled = StorageService.to.isPrayerModuleEnabled;
    _syncPickerFromLocation();
    refreshAll();

    // A one-second tick is what a countdown needs, and it is the only thing
    // in the app that polls. It is cancelled in onClose, so it stops with the
    // screen rather than running for the life of the process.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());

    // Any change to the location or the calculation settings invalidates every
    // time on screen.
    _revisionSubscription = appContainer.listen<int>(
        prayerRevisionProvider, (_, _) => refreshAll());
  }

  @override
  void onClose() {
    _ticker?.cancel();
    _revisionSubscription?.close();
    latitudeController.dispose();
    longitudeController.dispose();
    offsetController.dispose();
    reminderTitleController.dispose();
    reminderMessageController.dispose();
    customNameController.dispose();
    super.onClose();
  }

  // ─── Loading ──────────────────────────────────────────────────────────────

  void refreshAll() {
    loadSchedule();
    loadReminders();
    loadCalendar();
    locationLabel = _prayer.location.displayName;
    methodLabel = _prayer.settings.method.nameKey.tr;
    // The location or the settings may have moved every prayer, so the cached
    // next-prayer instant is no longer trustworthy — and the back-off must not
    // hold a stale "no next prayer" over a change that creates one.
    _nextPrayerStart = null;
    _lastProbe = null;
    _tick();
  }

  void loadSchedule() {
    schedule = List.of(_prayer.scheduleForDate(selectedDate));
  }

  void loadReminders() {
    reminders = List.of(StorageService.to.getPrayerReminders());
    customEvents = List.of(StorageService.to.getCustomPrayers());
  }

  /// Reminders attached to one prayer, earliest offset first.
  List<PrayerReminder> remindersFor(String prayerId) =>
      reminders.where((r) => r.prayerId == prayerId).toList()
        ..sort((a, b) => a.offsetMinutes.compareTo(b.offsetMinutes));

  int activeReminderCountFor(String prayerId) =>
      reminders.where((r) => r.prayerId == prayerId && r.isActive).length;

  // ─── Countdown ────────────────────────────────────────────────────────────

  /// The instant the countdown is counting down to, kept so the per-second
  /// tick can format a string instead of recomputing the day's solar position.
  DateTime? _nextPrayerStart;

  /// When the next prayer was last derived. Only consulted when there is no
  /// next prayer at all, to keep the retry off the per-second path.
  DateTime? _lastProbe;

  void _tick() {
    final now = DateTime.now().toUtc();
    // Only re-derive which prayer is next when the one we had has arrived.
    // Recomputing every second would run the astronomical maths sixty times a
    // minute to produce the same answer — and at a polar latitude, where
    // there is no next prayer to cache, it would do so forever, hence the
    // minute-long back-off.
    final expired = _nextPrayerStart != null && !_nextPrayerStart!.isAfter(now);
    final shouldProbe = _nextPrayerStart == null &&
        (_lastProbe == null ||
            now.difference(_lastProbe!) >= const Duration(minutes: 1));

    if (expired || shouldProbe) {
      _lastProbe = now;
      _recomputeNextPrayer();
    }

    final start = _nextPrayerStart;
    countdown =
        start == null ? '' : _formatCountdown(_prayer.timeUntil(start));
  }

  void _recomputeNextPrayer() {
    final next = _prayer.nextPrayer();
    if (next == null || next.start == null) {
      _nextPrayerStart = null;
      nextPrayerId = '';
      nextPrayerName = '';
      nextPrayerTime = '';
    } else {
      _nextPrayerStart = next.start;
      nextPrayerId = next.id;
      nextPrayerName = next.displayName;
      nextPrayerTime = formatInstant(next.start);
    }
    // The current prayer only changes when the next one arrives, which is
    // exactly when this runs.
    currentPrayerId = _prayer.currentPrayer()?.id ?? '';
  }

  /// "02:14:09" — deliberately not localised into words, because a countdown
  /// is read at a glance rather than sentence by sentence.
  static String _formatCountdown(Duration remaining) {
    final hours = remaining.inHours.toString().padLeft(2, '0');
    final minutes = remaining.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = remaining.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  // ─── Date navigation ──────────────────────────────────────────────────────

  void selectDate(DateTime date) {
    selectedDate = DateTime(date.year, date.month, date.day);
    loadSchedule();
  }

  void showToday() => selectDate(_prayer.currentDate);

  void showTomorrow() =>
      selectDate(_prayer.currentDate.add(const Duration(days: 1)));

  void shiftDay(int days) =>
      selectDate(selectedDate.add(Duration(days: days)));

  bool get isShowingToday => _isSameDay(selectedDate, _prayer.currentDate);

  bool get isShowingTomorrow => _isSameDay(
      selectedDate, _prayer.currentDate.add(const Duration(days: 1)));

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // ─── Calendar ─────────────────────────────────────────────────────────────

  void setCalendarMonthly(bool monthly) {
    calendarIsMonthly = monthly;
    loadCalendar();
  }

  void shiftCalendar(int step) {
    if (calendarIsMonthly) {
      final month = calendarMonth;
      calendarMonth = DateTime(month.year, month.month + step, 1);
    } else {
      calendarMonth = calendarMonth.add(Duration(days: 7 * step));
    }
    loadCalendar();
  }

  void loadCalendar() {
    final rows = <PrayerDayRow>[];
    if (calendarIsMonthly) {
      final month = calendarMonth;
      final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
      for (var day = 1; day <= daysInMonth; day++) {
        rows.add(_dayRow(DateTime(month.year, month.month, day)));
      }
    } else {
      // The week the anchor falls in, starting on its own weekday rather than
      // on an arbitrary Sunday — the user navigated here from a date.
      final start = calendarMonth;
      for (var day = 0; day < 7; day++) {
        rows.add(_dayRow(start.add(Duration(days: day))));
      }
    }
    calendarRows = List.of(rows);
  }

  PrayerDayRow _dayRow(DateTime date) {
    final times = _prayer.timesForDate(date);
    return PrayerDayRow(
      date: date,
      isToday: _isSameDay(date, _prayer.currentDate),
      times: {
        for (final kind in PrayerKind.obligatory)
          kind.id: formatInstant(times.timeFor(kind)),
      },
      sunrise: formatInstant(times.sunrise),
    );
  }

  /// The month or week the calendar header names.
  String get calendarTitle {
    if (calendarIsMonthly) {
      final month = calendarMonth;
      return '${'month_short_${month.month}'.tr} ${month.year}';
    }
    final start = calendarMonth;
    final end = start.add(const Duration(days: 6));
    return '${TimeUtils.formatDate(start)} — ${TimeUtils.formatDate(end)}';
  }

  // ─── Formatting ───────────────────────────────────────────────────────────

  /// A UTC instant as the location's wall clock, in the app's language.
  String formatInstant(DateTime? instant) {
    if (instant == null) return '—';
    return TimeUtils.formatDateTime(_prayer.wallClock(instant));
  }

  String formatDateLabel(DateTime date) => TimeUtils.formatDate(date);

  /// Whether the times on screen are in a different zone from the phone.
  bool get usesForeignTimeZone => _prayer.usesForeignTimeZone;

  String get timeZoneLabel {
    final minutes = _prayer.offsetMinutes;
    final sign = minutes < 0 ? '-' : '+';
    final hours = (minutes.abs() ~/ 60).toString().padLeft(2, '0');
    final rest = (minutes.abs() % 60).toString().padLeft(2, '0');
    return 'UTC$sign$hours:$rest';
  }

  // ─── Module toggle ────────────────────────────────────────────────────────

  Future<void> setModuleEnabled(bool enabled) async {
    moduleEnabled = enabled;
    await StorageService.to.setPrayerModuleEnabled(enabled);
    if (enabled) {
      await ReminderScheduler.schedulePrayerReminders();
    } else {
      await ReminderScheduler.cancelAllPrayerReminders();
    }
    // The dashboard reads this flag to decide whether to show the card, and it
    // is not rebuilt by navigating back to it.
    if (appContainer.exists(homeControllerProvider)) {
      HomeController.to.refreshCounts();
    }
  }

  // ─── Location ─────────────────────────────────────────────────────────────

  PrayerLocation get location => _prayer.location;

  void _syncPickerFromLocation() {
    final current = _prayer.location;
    pickerCountryCode = current.countryCode ?? '';
    pickerDivision = current.division ?? '';
    pickerDistrict = current.district ?? '';
    pickerArea = current.area ?? '';
    latitudeController.text = current.latitude.toStringAsFixed(6);
    longitudeController.text = current.longitude.toStringAsFixed(6);
    offsetController.text = current.utcOffsetMinutes?.toString() ?? '';
  }

  List<CatalogCountry> get countries => LocationCatalog.countries;

  CatalogCountry? get selectedCountry =>
      LocationCatalog.countryByCode(pickerCountryCode);

  List<CatalogDivision> get divisions => selectedCountry?.divisions ?? const [];

  CatalogDivision? get selectedDivision =>
      LocationCatalog.divisionByName(selectedCountry, pickerDivision);

  List<CatalogDistrict> get districts =>
      selectedDivision?.districts ?? const [];

  CatalogDistrict? get selectedDistrict =>
      LocationCatalog.districtByName(selectedDivision, pickerDistrict);

  List<CatalogArea> get areas => selectedDistrict?.areas ?? const [];

  void setPickerCountry(String code) {
    pickerCountryCode = code;
    pickerDivision = '';
    pickerDistrict = '';
    pickerArea = '';
  }

  void setPickerDivision(String name) {
    pickerDivision = name;
    pickerDistrict = '';
    pickerArea = '';
  }

  void setPickerDistrict(String name) {
    pickerDistrict = name;
    pickerArea = '';
  }

  void setPickerArea(String name) => pickerArea = name;

  /// Saves the country/division/district/area currently selected.
  Future<void> applyCatalogSelection() async {
    final country = selectedCountry;
    final division = selectedDivision;
    final district = selectedDistrict;
    if (country == null || division == null || district == null) {
      AppUtils.showError('prayer_location_incomplete'.tr);
      return;
    }
    final area = LocationCatalog.areaByName(district, pickerArea);

    await _applyLocation(
      PrayerLocation.fromCatalog(
        CatalogPlace(
          country: country,
          division: division,
          district: district,
          area: area,
          latitude: area?.latitude ?? district.latitude,
          longitude: area?.longitude ?? district.longitude,
        ),
        deviceOffsetMinutes: _prayer.deviceOffsetMinutes,
      ),
      offerRegionalMethod: true,
    );
  }

  /// Saves whatever is in the latitude/longitude/offset fields.
  Future<void> applyManualCoordinates() async {
    final latitude = double.tryParse(latitudeController.text.trim());
    final longitude = double.tryParse(longitudeController.text.trim());

    if (latitude == null || latitude < -90 || latitude > 90) {
      AppUtils.showError('prayer_latitude_invalid'.tr);
      return;
    }
    if (longitude == null || longitude < -180 || longitude > 180) {
      AppUtils.showError('prayer_longitude_invalid'.tr);
      return;
    }

    final rawOffset = offsetController.text.trim();
    int? offsetMinutes;
    if (rawOffset.isNotEmpty) {
      offsetMinutes = int.tryParse(rawOffset);
      if (offsetMinutes == null || offsetMinutes < -720 || offsetMinutes > 840) {
        AppUtils.showError('prayer_offset_invalid'.tr);
        return;
      }
    }

    // Hand-entered coordinates keep whatever place name the nearest catalogue
    // entry suggests, so the screen still says somewhere recognisable — but
    // the coordinate itself is used exactly as typed.
    final nearest = LocationCatalog.nearest(latitude, longitude);

    await _applyLocation(
      PrayerLocation(
        latitude: latitude,
        longitude: longitude,
        countryCode: nearest?.country.code,
        countryName: nearest?.country.name,
        division: nearest?.division.name,
        district: nearest?.district.name,
        area: nearest?.area?.name,
        utcOffsetMinutes: offsetMinutes,
        source: PrayerLocationSource.manual,
      ),
      offerRegionalMethod: false,
    );
  }

  /// Takes a GPS fix and names it from the nearest catalogue entry.
  Future<void> useCurrentLocation() async {
    if (isLocating) return;
    isLocating = true;
    try {
      final result = await DeviceLocationService.to.currentPosition();
      if (!result.isSuccess) {
        _reportLocationFailure(result.failure!);
        return;
      }

      final latitude = result.latitude!;
      final longitude = result.longitude!;
      final nearest = LocationCatalog.nearest(latitude, longitude);

      await _applyLocation(
        PrayerLocation(
          latitude: latitude,
          longitude: longitude,
          countryCode: nearest?.country.code,
          countryName: nearest?.country.name,
          division: nearest?.division.name,
          district: nearest?.district.name,
          area: nearest?.area?.name,
          // A GPS fix is where the phone is, so the phone's own clock is the
          // right one — including through daylight saving.
          utcOffsetMinutes: null,
          source: PrayerLocationSource.gps,
        ),
        offerRegionalMethod: true,
      );

      AppUtils.showSuccess(
        nearest == null
            ? 'prayer_location_gps_unnamed'.tr
            : 'prayer_location_detected'
                .trParams({'place': _prayer.location.displayName}),
      );
    } finally {
      isLocating = false;
    }
  }

  void _reportLocationFailure(LocationFailure failure) {
    switch (failure) {
      case LocationFailure.permissionDenied:
        AppUtils.showWarning('prayer_location_permission_denied'.tr);
      case LocationFailure.permissionPermanentlyDenied:
        AppUtils.showWarning('prayer_location_permission_blocked'.tr);
      case LocationFailure.servicesDisabled:
        AppUtils.showWarning('prayer_location_services_off'.tr);
      case LocationFailure.timeout:
        AppUtils.showError('prayer_location_timeout'.tr);
      case LocationFailure.unavailable:
        AppUtils.showError('prayer_location_failed'.tr);
    }
  }

  Future<void> _applyLocation(
    PrayerLocation newLocation, {
    required bool offerRegionalMethod,
  }) async {
    await _prayer.setLocation(newLocation);

    // A location in a country with its own published method adopts it, unless
    // the user has already hand-tuned the angles — in which case silently
    // overwriting their work would be worse than leaving the method alone.
    if (offerRegionalMethod && !_prayer.settings.hasCustomAngles) {
      await _prayer.applyRegionalMethod();
    }

    _syncPickerFromLocation();
    // Every scheduled prayer reminder was computed for the old coordinate.
    await ReminderScheduler.schedulePrayerReminders();
    refreshAll();
  }

  // ─── Calculation settings ─────────────────────────────────────────────────

  PrayerSettings get settings => _prayer.settings;

  Future<void> setMethod(CalculationMethod method) async {
    await _prayer.setSettings(settings.copyWith(
      method: method,
      // The overrides belonged to the previous method's angles; carrying them
      // across would make the new method's name a lie.
      clearCustomFajrAngle: true,
      clearCustomIshaAngle: true,
      clearCustomIshaInterval: true,
    ));
    await _afterSettingsChange();
  }

  Future<void> setMadhab(Madhab madhab) async {
    await _prayer.setSettings(settings.copyWith(madhab: madhab));
    await _afterSettingsChange();
  }

  Future<void> setHighLatitudeRule(HighLatitudeRule? rule) async {
    await _prayer.setSettings(rule == null
        ? settings.copyWith(clearHighLatitudeRule: true)
        : settings.copyWith(highLatitudeRule: rule));
    await _afterSettingsChange();
  }

  Future<void> setFajrAngle(double? angle) async {
    await _prayer.setSettings(angle == null
        ? settings.copyWith(clearCustomFajrAngle: true)
        : settings.copyWith(customFajrAngle: angle));
    await _afterSettingsChange();
  }

  Future<void> setIshaAngle(double? angle) async {
    await _prayer.setSettings(angle == null
        ? settings.copyWith(clearCustomIshaAngle: true)
        : settings.copyWith(customIshaAngle: angle));
    await _afterSettingsChange();
  }

  Future<void> setIshaInterval(int? minutes) async {
    await _prayer.setSettings(minutes == null
        ? settings.copyWith(clearCustomIshaInterval: true)
        : settings.copyWith(customIshaInterval: minutes));
    await _afterSettingsChange();
  }

  Future<void> setAdjustment(PrayerKind kind, int minutes) async {
    await _prayer.setSettings(settings.copyWith(
      adjustments: settings.adjustments.withPrayer(kind, minutes),
    ));
    await _afterSettingsChange();
  }

  Future<void> resetSettings() async {
    final confirmed = await AppUtils.showConfirmDialog(
      title: 'prayer_settings_reset'.tr,
      message: 'prayer_settings_reset_message'.tr,
      confirmText: 'prayer_settings_reset_confirm'.tr,
      icon: Icons.restart_alt_rounded,
    );
    if (!confirmed) return;
    await _prayer.setSettings(settings.resetToMethodDefaults());
    await _afterSettingsChange();
  }

  /// Every scheduled reminder was computed from the old settings, so they all
  /// have to be re-derived — the same reason a language change reschedules.
  Future<void> _afterSettingsChange() async {
    await ReminderScheduler.schedulePrayerReminders();
    refreshAll();
  }

  // ─── Reminder CRUD ────────────────────────────────────────────────────────

  void prepareReminderForAdd(String prayerId) {
    editingReminder = null;
    formPrayerId = prayerId;
    formOffsetMinutes = 0;
    formUsesExactTime = false;
    // Seed the time picker with when that prayer actually falls today, so
    // switching to exact mode starts somewhere sensible rather than at 5am.
    final start = _prayer.targetInstant(prayerId, selectedDate);
    formExactTime = start == null
        ? const TimeOfDay(hour: 5, minute: 0)
        : TimeOfDay.fromDateTime(_prayer.wallClock(start));
    formAlarmSound = null;
    formNotifType = AppConstants.notifTypeNotification;
    formPlaySound = true;
    formVibrate = true;
    formLoopAudio = false;
    formActive = true;
    reminderTitleController.clear();
    reminderMessageController.clear();
  }

  void prepareReminderForEdit(PrayerReminder reminder) {
    editingReminder = reminder;
    formPrayerId = reminder.prayerId;
    formOffsetMinutes = reminder.offsetMinutes;
    formUsesExactTime = reminder.usesExactTime;
    formExactTime =
        reminder.exactTime ?? const TimeOfDay(hour: 5, minute: 0);
    formAlarmSound = reminder.alarmSound;
    formNotifType = reminder.notificationType;
    formPlaySound = reminder.playSound;
    formVibrate = reminder.vibrate;
    formLoopAudio = reminder.loopAudio;
    formActive = reminder.isActive;
    reminderTitleController.text = reminder.title ?? '';
    reminderMessageController.text = reminder.message ?? '';
  }

  Future<void> saveReminder() async {
    final prayerId = formPrayerId;
    final existingForPrayer = remindersFor(prayerId);
    final isNew = editingReminder == null;

    if (isNew && existingForPrayer.length >= AppConstants.maxRemindersPerPrayer) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'prayer_reminder_limit'.trParams(
            {'count': '${AppConstants.maxRemindersPerPrayer}'}),
      );
      return;
    }

    // Two reminders at the same offset — or at the same clock time — would
    // fire twice at the same instant for the same prayer, which reads as a bug
    // rather than a choice.
    final usesExact = formUsesExactTime;
    final duplicate = existingForPrayer.any((r) {
      if (r.id == editingReminder?.id) return false;
      if (r.usesExactTime != usesExact) return false;
      return usesExact
          ? r.exactTime == formExactTime
          : r.offsetMinutes == formOffsetMinutes;
    });
    if (duplicate) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'prayer_reminder_duplicate'.tr,
      );
      return;
    }

    isBusy = true;
    try {
      final title = reminderTitleController.text.trim();
      final message = reminderMessageController.text.trim();

      final reminder = (editingReminder ??
              PrayerReminder(id: IdGenerator.generate(), prayerId: prayerId))
          .copyWith(
        prayerId: prayerId,
        offsetMinutes: usesExact ? 0 : formOffsetMinutes,
        exactTime: usesExact ? formExactTime : null,
        clearExactTime: !usesExact,
        notificationType: formNotifType,
        isActive: formActive,
        playSound: formPlaySound,
        vibrate: formVibrate,
        loopAudio: formLoopAudio,
        alarmSound: formAlarmSound,
        clearAlarmSound: formAlarmSound == null,
        title: title.isEmpty ? null : title,
        clearTitle: title.isEmpty,
        message: message.isEmpty ? null : message,
        clearMessage: message.isEmpty,
      );

      if (isNew) {
        await StorageService.to.addPrayerReminder(reminder);
      } else {
        await StorageService.to.updatePrayerReminder(reminder);
      }

      loadReminders();
      final failure = await ReminderScheduler.schedulePrayerReminders();

      AppNavigator.back();
      // Saved either way — but a reminder the OS refused has to be said out
      // loud, not reported as a success.
      if (failure != null) {
        showReminderFailure(failure, name: _prayer.targetName(prayerId));
      } else {
        AppUtils.showResultDialog(
          success: true,
          title:
              isNew ? 'prayer_reminder_added'.tr : 'prayer_reminder_updated'.tr,
          message: 'prayer_reminder_saved_detail'
              .trParams({'prayer': _prayer.targetName(prayerId)}),
        );
      }
    } catch (e) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'prayer_reminder_save_failed'.tr,
      );
    } finally {
      isBusy = false;
    }
  }

  Future<void> toggleReminder(PrayerReminder reminder) async {
    try {
      final updated = reminder.copyWith(isActive: !reminder.isActive);
      await StorageService.to.updatePrayerReminder(updated);
      loadReminders();
      final failure = await ReminderScheduler.schedulePrayerReminders();
      if (failure != null && updated.isActive) {
        showReminderFailureBrief(failure,
            name: _prayer.targetName(updated.prayerId));
      }
    } catch (e) {
      AppUtils.showError('prayer_reminder_save_failed'.tr);
    }
  }

  /// [closeEditor] is set when called from the edit screen, which closes
  /// before the success message so `AppNavigator.back()` pops the route, not the
  /// snackbar.
  Future<void> deleteReminder(PrayerReminder reminder,
      {bool closeEditor = false}) async {
    final confirmed = await AppUtils.showConfirmDialog(
      title: 'prayer_reminder_delete_title'.tr,
      message: 'prayer_reminder_delete_message'
          .trParams({'prayer': _prayer.targetName(reminder.prayerId)}),
      confirmText: 'delete'.tr,
    );
    if (!confirmed) return;

    try {
      await StorageService.to.deletePrayerReminder(reminder.id);
      loadReminders();
      await ReminderScheduler.schedulePrayerReminders();
      if (closeEditor) {
        editingReminder = null;
        AppNavigator.back();
      }
      AppUtils.showSuccess('prayer_reminder_deleted'.tr, title: 'deleted'.tr);
    } catch (e) {
      AppUtils.showError('prayer_reminder_save_failed'.tr);
    }
  }

  /// Adds the before / at / after set the spec describes in one go, for a
  /// prayer that has no reminders yet.
  Future<void> addDefaultReminderSet(String prayerId) async {
    if (remindersFor(prayerId).isNotEmpty) return;
    isBusy = true;
    try {
      for (final offset in const [-15, 0, 10]) {
        await StorageService.to.addPrayerReminder(PrayerReminder(
          // IdGenerator derives its id from the millisecond clock, so three
          // calls inside one loop can collide. The offset is unique within the
          // set by construction, which is enough to separate them.
          id: '${IdGenerator.generate()}_$offset',
          prayerId: prayerId,
          offsetMinutes: offset,
          notificationType: offset == 0
              ? AppConstants.notifTypeBoth
              : AppConstants.notifTypeNotification,
          loopAudio: offset == 0,
        ));
      }
      loadReminders();
      final failure = await ReminderScheduler.schedulePrayerReminders();
      if (failure != null) {
        showReminderFailureBrief(failure, name: _prayer.targetName(prayerId));
      } else {
        AppUtils.showSuccess('prayer_reminder_set_added'
            .trParams({'prayer': _prayer.targetName(prayerId)}));
      }
    } finally {
      isBusy = false;
    }
  }

  // ─── Custom prayer entries ────────────────────────────────────────────────

  void prepareCustomForAdd() {
    editingCustomEvent = null;
    customNameController.clear();
    customIsAnchored = true;
    customAnchorId = PrayerKind.maghrib.id;
    customOffsetMinutes = 30;
    customFixedTime = const TimeOfDay(hour: 21, minute: 0);
  }

  void prepareCustomForEdit(CustomPrayerEvent event) {
    editingCustomEvent = event;
    customNameController.text = event.name;
    customIsAnchored = event.isAnchored;
    customAnchorId = event.anchorPrayerId ?? PrayerKind.maghrib.id;
    customOffsetMinutes = event.offsetMinutes;
    customFixedTime =
        event.fixedTime ?? const TimeOfDay(hour: 21, minute: 0);
  }

  Future<void> saveCustomEvent() async {
    final name = customNameController.text.trim();
    if (name.length < 2) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'prayer_custom_name_required'.tr,
      );
      return;
    }

    isBusy = true;
    try {
      final anchored = customIsAnchored;
      final event = CustomPrayerEvent(
        id: editingCustomEvent?.id ?? IdGenerator.generate(),
        name: name,
        anchorPrayerId: anchored ? customAnchorId : null,
        offsetMinutes: anchored ? customOffsetMinutes : 0,
        fixedTime: anchored ? null : customFixedTime,
        isActive: editingCustomEvent?.isActive ?? true,
        createdAt: editingCustomEvent?.createdAt,
      );

      if (editingCustomEvent == null) {
        await StorageService.to.addCustomPrayer(event);
      } else {
        await StorageService.to.updateCustomPrayer(event);
      }

      loadReminders();
      await ReminderScheduler.schedulePrayerReminders();
      refreshAll();

      AppNavigator.back();
      AppUtils.showResultDialog(
        success: true,
        title: 'prayer_custom_saved'.tr,
        message: 'prayer_custom_saved_detail'.trParams({'name': name}),
      );
    } catch (e) {
      AppUtils.showResultDialog(
        success: false,
        title: 'save_failed'.tr,
        message: 'prayer_custom_save_failed'.tr,
      );
    } finally {
      isBusy = false;
    }
  }

  /// See [deleteReminder] for [closeEditor].
  Future<void> deleteCustomEvent(CustomPrayerEvent event,
      {bool closeEditor = false}) async {
    final confirmed = await AppUtils.showConfirmDialog(
      title: 'prayer_custom_delete_title'.tr,
      message: 'delete_confirm_message'.trParams({'name': event.name}),
      confirmText: 'delete'.tr,
    );
    if (!confirmed) return;

    try {
      // Storage removes the reminders that pointed at it too — they would
      // otherwise keep firing for something with no screen left to edit.
      await StorageService.to.deleteCustomPrayer(event.id);
      loadReminders();
      await ReminderScheduler.schedulePrayerReminders();
      refreshAll();
      if (closeEditor) {
        editingCustomEvent = null;
        AppNavigator.back();
      }
      AppUtils.showSuccess(
        'item_deleted'.trParams({'name': event.name}),
        title: 'deleted'.tr,
      );
    } catch (e) {
      AppUtils.showError('prayer_custom_save_failed'.tr);
    }
  }

  Future<void> toggleCustomEvent(CustomPrayerEvent event) async {
    await StorageService.to
        .updateCustomPrayer(event.copyWith(isActive: !event.isActive));
    loadReminders();
    await ReminderScheduler.schedulePrayerReminders();
    refreshAll();
  }

  /// Every target a reminder can be attached to, for the picker.
  List<PrayerScheduleEntry> get reminderTargets =>
      _prayer.reminderTargetsForDate(selectedDate);

  String targetName(String prayerId) => _prayer.targetName(prayerId);
}

/// One row of the weekly or monthly calendar.
class PrayerDayRow {
  const PrayerDayRow({
    required this.date,
    required this.isToday,
    required this.times,
    required this.sunrise,
  });

  final DateTime date;
  final bool isToday;

  /// Formatted start times, keyed by [PrayerKind.id].
  final Map<String, String> times;
  final String sunrise;
}
