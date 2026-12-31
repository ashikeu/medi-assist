# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

This is a Flutter app (Android-only; iOS/desktop targets exist as scaffolding but are not supported).

```bash
flutter pub get                     # install dependencies
flutter analyze                     # lint (rules: analysis_options.yaml, package:flutter_lints)
flutter test                        # run all tests
flutter test test/widget_test.dart  # run a single test file
flutter run                         # run on a connected Android device/emulator
flutter build apk --release         # release APK
flutter build appbundle --release   # .aab — what Play requires
```

Requires Flutter >=3.50.0 / Dart >=3.14.0, Gradle 9.5.0, AGP 9.3.1, Kotlin 2.4.20, compileSdk 36 / targetSdk 35.

`android/gradle.properties` keeps `android.builtInKotlin=false` / `android.newDsl=false` because `alarm`, `flutter_timezone`, `share_plus` and `shared_preferences_android` still apply the Kotlin Gradle Plugin; flip them only once those plugins support Built-in Kotlin. The root `android/build.gradle.kts` forces `compileSdk = 36` on every plugin module, because AGP 9 fails the build when one (e.g. `file_picker` 8.x, which pins 34) compiles against less than its dependencies require.

**JDK:** if Flutter picks up an unsuitable JDK, point it at one once per machine: `flutter config --jdk-dir="<path>"`. This is user-level config, deliberately not committed — do not reintroduce `org.gradle.java.home` into `android/gradle.properties`, since a machine-specific absolute path there breaks every other machine and CI.

**Release signing:** `android/app/build.gradle.kts` reads `android/key.properties` (git-ignored; see `key.properties.example`). If absent, release builds fall back to debug signing and print a warning — such an artifact cannot be uploaded to Play.

## Architecture

### Riverpod module pattern

Each feature lives under `lib/app/modules/<name>/` with `controllers/` and `views/`. Routes are declared in `lib/app/routes/app_pages.dart` (+ `app_routes.dart`, a `part` file with the `Routes` name constants) — every screen has an `AppPage` there wiring name + page + transition.

State is Riverpod 3 without code generation, in a shape that differs from most Riverpod apps (`lib/core/state/`):

- **One container, outside the widget tree.** `appContainer` is created with automatic retry off. The alarm listener, notification callbacks and `ReminderScheduler` have no `BuildContext`, so services and controllers are reached through static `ClassName.to` getters that read it. There is **no `ProviderScope`**, so a plain `ConsumerWidget` throws; use `LiveConsumer` / `LiveConsumerWidget`. Don't add a scope: it ties disposal to the next frame, and controllers still open when the tree goes away are then never closed.
- **`LiveConsumer` keeps listening while its screen is covered.** Riverpod's own `Consumer` pauses there, and screens here rely on staying current underneath a form.
- **Controllers are `NotifierProvider.autoDispose` over `LiveNotifier<XState>`**, with `onInit` / `onReady` / `onClose`. `XState` is immutable; the controller's getters and setters wrap it. Assign new lists and maps instead of mutating them, or nothing repaints. `LiveNotifier.state` keeps working after disposal, because a save must finish scheduling its reminders when the user has already left the screen. Every view watches its controller's provider, which is what keeps the controller alive; the prayer screens share one that way.
- Watch the narrowest thing a widget shows, with `provider.select(...)`.
- `alarmSoundRevisionProvider` and `prayerRevisionProvider` are counters that say "something changed" for services whose state is not itself a provider.

App-wide services are plain `Provider`s that never auto-dispose. `createServices()` in `lib/core/bindings/initial_binding.dart` creates them eagerly from `app.dart`'s `initState`. `PrayerService` reads its saved state when created, so it must stay after `StorageService`.

`ListView.builder` / `GridView.builder` must not call `ref.watch` inside `itemBuilder`: it runs after the build that owns the subscription. Watch outside and pass the values in, or use eager `.map().toList()`. New code is meant to use relative imports rather than `package:medi_assist/...`, though a fair amount of existing code (e.g. `lib/app/modules/**/controllers/*.dart`) still uses the package-style form — don't be surprised by the mix.

### Navigation, dialogs and snackbars

`AppNavigator` (`lib/core/navigation/app_navigator.dart`) navigates without a context: `toNamed`, `offAllNamed`, `back`, `dialog`, `arguments`, `isDialogOpen`. `AppSnackbar` shows the messages behind `AppUtils.showSuccess` and friends. They reproduce the GetX behaviour the app was built on, including parts that surprise:

- **`back()` closes only the snackbar while one is showing or queued.** Call `back()` first and show the message afterwards.
- `toNamed` does nothing when that route is already the current page.
- `arguments` belong to the top-most route, so read them once when a screen opens.
- `isDialogOpen` covers only dialogs opened through `AppNavigator.dialog`, not Flutter's pickers.

### Material widgets

Import `package:material_ui/material_ui.dart`, never `package:flutter/material.dart` — mixing them gives widgets that cannot see the app's theme. The version is **pinned at 1.0.1**, which is the same code as the SDK's own copy; later versions change how the app looks (see the note in `pubspec.yaml`).

`get` still shows up in `pubspec.lock` because `get_storage` depends on it. App code must not import it.

`test/behavior/` drives the real app from splash to screen with only the Android side faked. `shell_adapter.dart` is the only file there that knows how the app is wired.

### Storage: two isolated GetStorage boxes

`StorageService` (`lib/core/services/storage_service.dart`) wraps two `GetStorage` boxes:
- the **default box** — medicines, meals, activities, medical records, prayer reminders, custom prayer entries; wiped by "Clear All Data"
- the **settings box** (`AppConstants.settingsBoxName`) — first-launch flag, service-enabled flag, permission-asked flag, snooze duration, theme, pending notification route, last-reschedule date, prayer location / calculation settings / module-enabled flag / slot count; never cleared

The prayer **location and calculation settings live in the settings box on purpose**: they are things the user configured once about where they are, and "Clear All Data" sending the prayer screen back to the fallback city with no explanation would read as a bug. The reminders themselves are data and go in the data box, and `BackupService` carries them (`prayerReminders` / `customPrayers`, both optional so pre-prayer-module backups still import).

**Temperature records are always stored in Celsius and weight records in kilograms**, whatever the user picked. The unit settings (settings box; Fahrenheit and kg by default) only change how values are shown and typed, and `MedicalUnits` (`lib/core/utils/medical_units.dart`) is the only place that converts: `toDisplay` for anything rendered (`MedicalLabels.result`), `toStored` for anything saved. Older records and backups were °C / kg, so they stay valid. Never render `record.result` directly.

Both boxes are initialized in `main()` before `runApp`. Any new persisted field needs a key added to `AppConstants` and a typed getter/setter added to `StorageService`, mirroring the existing get/save/add/update/delete pattern per model type.

### Reminder scheduling

`ReminderScheduler` (`lib/core/services/reminder_scheduler.dart`) is the single entry point the UI/controllers call to schedule or cancel a medicine/meal/activity. Based on the item's `notificationType` (`notification` / `alarm` / `both` / `none`, see `AppConstants`) it fans out to `NotificationService` (daily exact `flutter_local_notifications`) and/or `AlarmService` (the `alarm` package, full-screen + sound).

Every schedule method **arms first and clears afterwards, never the reverse.** Re-using a notification or alarm ID replaces the schedule holding it, so arming is idempotent by itself; cancelling is then applied only to what the item does *not* use — the slots of a time it no longer has, the channel it is no longer on, or the item itself once deleted or switched off. Cancel-before-arm was the old shape and it lost reminders: `rescheduleAllFromStorage()` runs on resume, is not quick, and Android kills the isolate the instant the app is swiped out of recents, so everything the sweep had cancelled but not yet re-armed stayed cancelled until the user found "Reschedule all reminders" in Settings. Don't reintroduce a pre-cancel inside a schedule path — including inside `NotificationService.scheduleXNotification` / `AlarmService.scheduleXAlarm`, where it was removed for the same reason.

`rescheduleAllFromStorage()` is single-flight (a cold start alone calls it twice — the post-frame callback and the first `resumed`) and skips a repeat within `_sweepCooldown`. Pass `force: true` when something really changed: cold start, timezone change, language switch, restored backup, the Settings button.

**Every schedule path returns `ScheduleFailure?`** (`lib/core/services/schedule_outcome.dart`), `null` meaning armed. Failures are returned, never thrown, so one bad reminder cannot abort the sweep arming the rest — and never swallowed into a `debugPrint`, which is what used to let the app save a medicine, say "added", and leave the user to discover at the missed dose that Android had refused the alarm. `classifyScheduleError` maps what the plugins throw onto the three cases a user can act on (`exact_alarms_not_permitted` from `flutter_local_notifications`, a bare `SecurityException` from `alarm`, blocked notifications); anything else is `unknown`, which is still reported. Every save path routes a non-null failure through `showReminderFailure` / `showReminderFailureBrief` (`lib/core/widgets/reminder_failure_notice.dart`), which names the item and offers the system screen that fixes it. `test/schedule_outcome_test.dart` pins the classification and proves each failure has a `@name`-bearing message in both languages.

Notification/alarm IDs are derived deterministically from each entity's string `id` via `id.hashCode.abs() % N` offset from per-module base constants in `AppConstants`. **The ID helpers at the bottom of `ReminderScheduler` are the only place this arithmetic may live.** A second copy elsewhere produces a different ID for the same entity and shows up as duplicate notifications rather than an error — that was a real bug. Medicine slot `i` uses `base + i` with bases spaced 10 apart, hence `ReminderScheduler.maxMedicineTimes`.

Prayer is the exception to the hashing: its IDs are indexed by **slot**, the reminder's position in the stored list at the moment it was scheduled, because hashed IDs would collide between two reminders with no per-entity spacing to hash into. `StorageService.prayerSlotCount` records how many slots the last run used, and scheduling cancels exactly that many before re-arming — which is how a *deleted* reminder stops firing without sweeping the whole 2000-ID range.

There is **no polling or foreground service**. Delivery rests entirely on OS-level exact alarms:

- `zonedSchedule(..., matchDateTimeComponents: DateTimeComponents.time)` repeats notifications daily and survives reboot via `ScheduledNotificationBootReceiver`. This is entirely native — it needs no Flutter engine.
- The `alarm` package has **no repeat mode**: each `Alarm.set` arms exactly one firing. The daily repeat comes from `DailyAlarmRearmReceiver` (see below), not from the plugin.
- `ReminderScheduler.rescheduleAllFromStorage()` runs on launch and on every resume (`app.dart`) as the safety net that re-arms anything the OS dropped.

#### Native alarm re-arm (`android/app/src/main/kotlin/com/softechlimited/medi_assist_app/`)

Anything that keeps alarm-type reminders repeating has to work with **no Dart running at all** — the app being closed is the normal case, not the edge case. The `Alarm.ringing` listener in `main.dart` only shows the dialog. **Never re-arm an alarm from it**: tomorrow's alarm has the same ID, and `Alarm.set` on a ringing ID stops the ring (it once cut every open-app alarm off after half a second).

- `AlarmService.scheduleAlarm` mirrors each alarm into `DailyAlarmStore` (plain SharedPreferences, over the `com.softechlimited.medi_assist_app/daily_alarms` MethodChannel in `MainActivity.kt`) as an **hour + minute**, not an instant — which is also why reminders follow the device across timezone and DST changes for free.
- `DailyAlarmRearmReceiver` keeps a self-perpetuating AlarmManager "sweep" armed for 2 minutes after the earliest upcoming reminder. Each firing rolls every stored alarm to its next occurrence and schedules the next sweep. **Do not shorten that 2-minute lag**: re-arming before the alarm fires moves that firing to tomorrow and the user never hears it.
- The store is deliberately separate from the plugin's own: the plugin deletes an alarm as soon as it is stopped (including from the notification's Stop button), so it cannot say what tomorrow should look like. The sweep is also what repairs `Alarm.stop()` cancelling the next day's schedule along with the current ring.
- The same receiver handles `BOOT_COMPLETED` / `MY_PACKAGE_REPLACED`, and the plugin's own `BootReceiver` is removed with `tools:node="remove"` in the manifest — it re-armed alarms at their stale past `dateTime`, which `AlarmApiImpl` treats as "fire now", so every reminder rang at once on reboot. Don't restore it.
- **Reminders ring through silent/vibrate mode by default.** The Settings toggle "Silence reminders when phone is silent" (`StorageService.followSilentMode`, settings box, default off) changes that for both kinds. *Alarms:* the flag is mirrored to native prefs (`SilentModeGate.followsSilentMode`, re-synced on every launch from `AlarmSoundService.initialize`). While it is on and the ringer is anything other than `RINGER_MODE_NORMAL`, `SilentModeGate`, installed from the custom `MediAssistApplication` so it runs on alarm-triggered cold starts too, observes the plugin's `AlarmRingingLiveData` and stops the alarm through `AlarmService.handleStopAlarmCommand` just as it starts, before the 3 s fade-in is audible. This depends on every alarm using `androidFullScreenIntent: true`, because that is what makes the plugin publish the LiveData. The sweep re-arms tomorrow's firing exactly as it does after a Stop. The Dart ringing listener asks `AlarmSoundService.shouldSilenceAlarms()` and skips the dialog. *Notifications:* Android mutes the notification stream in silent/vibrate but not the alarm stream, and fixes a channel's stream when the channel is created. So each mode has its own channel set: `NotificationService.channelFor(baseId)` returns `baseId + AppConstants.alarmStreamChannelSuffix` (alarm stream) while the toggle is off and the bare ID (notification stream) while it is on. `_createChannels` deletes the other set. **Every channel ID must go through `channelFor`**, both when creating and when posting, or a notification lands on a deleted channel. Flipping the toggle refreshes the channels and force-reschedules everything.
- **Many manufacturers (Tecno/Infinix/itel, Xiaomi, OPPO/Realme, Vivo, Huawei) withhold `BOOT_COMPLETED` from apps not allowed to "auto-start"**, which is the default for a new install. Then nothing re-arms after a reboot — neither this receiver nor `ScheduledNotificationBootReceiver` — and nothing crashes or logs. No code can bypass that switch. `BootHealth.kt` makes it visible instead: the receiver stamps each boot/update it handles, `status` compares that with the boot time (`now - elapsedRealtime`, with a 5-min grace), and Home shows `BootWarningBanner` when a boot went unhandled. Settings has a permanent "Auto-start after restart" link. `openAutoStartSettings` tries known OEM activities in turn and falls back to App info.
- Any new path that cancels alarms must clear the mirror too (`AlarmService.cancelAlarm` / `clearDailySpecs`), or the sweep resurrects them the next day.
- `DatedAlarmStore` is the second native store, for alarms that fire at a **list of instants** instead of daily at a fixed clock time — prayer reminders, which move a minute or two every day. Dart pushes a 45-day horizon of timestamps (`AlarmService.scheduleDatedAlarm` → `saveDated`) and the same sweep arms only the next one, so a long horizon still costs one OS alarm per reminder. Reproducing the astronomical maths in Kotlin was the alternative and would have meant two implementations drifting apart. `MainActivity`'s `remove` and `clear` clear both stores.

### Repeating reminders (`lib/app/modules/repeat_reminder/`)

`RepeatReminder` fires every `intervalMinutes` inside an active window (`startTime`–`endTime`; equal means all day, end-before-start means past midnight). Each day's series is **anchored to the start time**, so firings land on the same clock times every day. The schedule maths (`dailyTimes`, `occurrences`) lives in the model and is pinned by `test/repeat_reminder_test.dart`.

- Notifications: one daily-repeating notification per firing — native, survives reboot.
- Alarms: **one** dated alarm per reminder through `DatedAlarmStore` (21-day horizon, refilled on every launch/resume), not one plugin alarm per firing.
- Alarm IDs are slot-indexed like prayer (`repeatSlotCount`); notification IDs are numbered sequentially across reminders (`repeatNotifCount`), both in the settings box. Any change re-runs `ReminderScheduler.scheduleRepeatReminders()` for all of them.
- `days` (a set of `DateTime.weekday` values, shown Saturday→Friday) limits which days a series runs. A day is the day the series **starts**, so a window past midnight carries into the next morning. Missing/empty means every day, which keeps old data and backups valid. When every day is selected, notifications stay daily-repeating. Otherwise each firing becomes one weekly notification per selected day (`dayOfWeekAndTime`), so it costs `firingsPerDay × days` of the notification budget (`notificationsNeeded`). Alarms just filter `occurrences`.
- There is **no per-reminder firings-per-day cap**. Alarms cost one OS alarm regardless, with the stored horizon bounded by `maxRepeatStoredFirings`. Notifications share a total budget, `maxRepeatNotifications` (200), against Android's ~500 pending-alarm cap; firings past it are not notified, and the form says so for notification-type reminders. `minRepeatIntervalMinutes` (5) must stay above the native sweep's 2-minute lag.

### Alarm sounds

`AlarmSound` (`lib/models/alarm_sound_model.dart`) is one of three things: the bundled tone, the device's default alarm (which the plugin picks when `assetAudioPath` is **null** — null is meaningful there, not missing), or a ringtone/audio file the user imported. Each reminder model carries a nullable `alarmSound`, where `null` means "follow the app-wide default" in the settings box. `AlarmSoundService.resolve`/`resolvedAudioPath` is the only place that fallback is applied, so it means the same thing on every screen and in the scheduler.

**An imported sound is copied into the app's documents directory** and stored as a path relative to it (`alarm_sounds/<id>.<ext>`). Not an optimisation — three things break otherwise: a `content://` ringtone URI is not reliably playable by `MediaPlayer.setDataSource(String)`, which is what the plugin calls; `DailyAlarmRearmReceiver` replays that same path days later with no Flutter engine and no URI grant; and the user can delete the original. It is also what keeps `READ_EXTERNAL_STORAGE` strippable in the manifest. If a custom sound's file has gone anyway, `resolvedAudioPath` falls back to the bundled tone — a silent alarm is the worst failure this app has, so nothing may resolve to nothing.

The ringtone picker, the `content://` copy and the preview player are native (`SoundChannel.kt`, `com.softechlimited.medi_assist_app/sound`), because all three need a `Context`. Note that a **backup carries the sound choice but not the audio file**, so importing on another device lands on that same fallback.

**Alarm volume** is one app-wide setting (`StorageService.alarmVolume`, 0.1–1.0, default 1.0; never 0, so it can't make an alarm silent). The plugin raises the phone's alarm stream to that level while ringing and restores it afterwards. Like the sound path, it is baked into each armed alarm *and* its native mirror (`volume` in `DailyAlarmSpec`/`DatedAlarmSpec`, defaulting to 1.0 for older specs), so changing it reschedules everything. Snoozes copy the fired alarm's own `volumeSettings`, and previews play at the alarm volume.

Custom sounds apply to **alarm-type** reminders. A notification's sound is a property of its Android channel, so it cannot vary per notification; the picker says so rather than pretending otherwise.

### Prayer times

`lib/core/prayer/` is a self-contained port of the Adhan algorithm (Meeus solar position → `SolarTime` → `PrayerTimes`), deliberately **not a package dependency**: it is pure Dart with no Flutter, storage or locale, so `test/prayer_times_test.dart` can pin it against published timetables. The Raleigh 2015-07-12 case in that file is the reference suite's own; if a change moves it, the change is wrong.

`PrayerService` is the only thing that converts between the location's wall clock and a UTC instant. Everything the engine returns is a **UTC instant**: reminders are scheduled from those (so they are right whichever zone the phone is in), and the screens render `wallClock(...)` (so someone in London checking Makkah sees Makkah's clock). `PrayerLocation.utcOffsetMinutes` is `null` for "follow the device", which is both the common case and what handles daylight saving for free; it is only pinned when the chosen place is more than an hour off the device.

A prayer time can be `null` — polar day and night are real, and the UI shows a dash rather than inventing one. The high-latitude rules cover the ordinary cases below that.

A prayer reminder fires either at an offset from its prayer (the default, which tracks the sun through the year) or at a fixed clock time (`PrayerReminder.exactTime`), for a personal routine or a mosque whose jamaat runs to the clock. An exact time is read on the **location's** wall clock via `PrayerService.instantFromWallClock`, not the phone's, and needs no prayer time at all — which is why the scheduler checks that branch before looking one up.

Location comes from a **bundled catalogue** (`lib/core/data/location_catalog.dart`), never a geocoding API: prayer times have to work on a phone that has been offline for a month, and reverse-geocoding would ship the user's coordinates to a third party for nothing they asked for. GPS is one fix through the app's own `com.softechlimited.medi_assist_app/location` channel over `LocationManager` — foreground only, no tracking, no plugin. A fix keeps its exact coordinate and borrows only the *name* of the nearest catalogue entry, and `nearest()` returns `null` past 150 km rather than mislabelling someone.

Four prayer notification channels exist because from Android 8 sound and vibration are fixed per channel, so "silent but vibrating" cannot be expressed on one — `AppConstants.prayerChannelFor` picks.

`notification_icon` is kept alive in release builds by `res/raw/keep.xml`; it is only ever referenced by name, so `shrinkResources` would otherwise be free to strip it.

Timezone is load-bearing: `NotificationService._setLocalTimeZone()` must run before any scheduling, or `tz.local` stays UTC and every reminder fires at the wrong wall-clock time. `refreshTimeZone()` is called on resume to handle travel and DST.

The `alarm` package's ringing stream is subscribed to at the top level in `main.dart`; it shows `showAlarmRingingDialog`, whose Stop and Snooze re-arm the daily alarm. Snoozes deliberately use a **separate ID range** (`AppConstants.snoozeIdFor`) — reusing the alarm's own ID overwrites the next day's schedule and walks the daily reminder later on every snooze. The dialog offers both the fixed snooze from Settings and "Snooze until…", which picks a clock time; both go through `_snoozeUntil`, and both carry the fired alarm's own `assetAudioPath` across rather than re-resolving it, so a snooze always sounds like the alarm it came from.

### Models

`lib/models/*.dart` (`Medicine`, `Meal`, `Activity`, `MedicalRecord`, `PrayerReminder`, `CustomPrayerEvent`, plus `PrayerLocation` and `PrayerSettings` for the settings box) are plain Dart classes with `toJson`/`fromJson`/`copyWith`, serialized as `List<Map>` into the GetStorage data box — there is no database/ORM layer.

### UI constraints that are easy to regress

- The app renders **edge-to-edge** (forced by targetSdk 35 on Android 15+). `app.dart`'s `builder` applies one bottom `SafeArea` above the navigator — don't add per-screen bottom insets on top of it.
- The same `builder` clamps `textScaler` to 1.3×. The dashboard grid sizes its cells from the text scale rather than a fixed `childAspectRatio`, because a ratio-based cell clips its own content at large system font sizes.
- Notification icons must be white-on-transparent silhouettes (`@drawable/notification_icon`). Pointing `AndroidInitializationSettings` at `@mipmap/ic_launcher` renders a grey blob in the status bar.

### Localization (English / বাংলা)

`lib/core/localization/` holds the whole language system. `AppTranslations` carries one map per language keyed `en_US` / `bn_BD`; `AppLocales` is the catalogue of supported languages and the only place that switches one. Adding a language means an entry in `AppLocales.supported`, a matching map in `AppTranslations`, and its tag in `resourceConfigurations` in `android/app/build.gradle.kts` — nothing else.

- **Every user-facing string goes through `.tr`** (or `.trParams` when it interpolates a value — never string interpolation, because word order differs between the languages). `test/localization_test.dart` enforces that the two maps hold identical key sets, no blank values, and matching `@placeholder` sets; it fails the build rather than letting a missing key ship as a raw `medicine_add` on a button.
- **A `Text` showing a `.tr` string cannot be `const`** — it would keep whichever language it was first built in. Move the `const` onto the `TextStyle` instead.
- `AppLocales.change()` persists the choice (settings box, so "Clear All Data" leaves it alone) and calls `Translator.updateLocale`, which rebuilds everything — no restart.
- **`.tr` silently returns the raw key until `Translator.locale` is set** (`translator.dart`). Three places depend on that order — don't undo them:
  - `main()` sets `Translator.locale` and `fallbackLocale` before `NotificationService.initialize()` creates the notification channels. Without it those channels are named `channel_medicine_name` in Android's settings.
  - `AppLocales.initial` reads the settings box **directly rather than via `StorageService`**, because `main()` needs it before `runApp` and the services are only created after.
  - The window title uses `onGenerateTitle`, not `title`, so it is resolved again on a language switch.
- Three things live outside the widget tree and do **not** repaint themselves on a language switch, so `SettingsController.changeLanguage` handles them explicitly: the Android notification channels (`NotificationService.refreshChannels()` — Android updates an existing channel's name and description in place), every already-scheduled reminder, and the native alarm mirror. Forgetting these leaves the user's actual reminders in the old language indefinitely.
- Bangla is not just different words: `TimeUtils` names the part of the day and puts it *before* the clock ("সকাল ৮:০০"), and `localizedDigits` renders displayed numbers in Bengali digits. Anything the **user typed** — measurement values, search terms — and anything parsed back into a number is left in ASCII.
- Medical-record types and categories stay English in `AppConstants` because those values are **stored**, and a backup taken in Bangla has to import in English. `MedicalLabels` maps the stored string to its display name. The prayer enums work the same way: `PrayerKind`, `Madhab`, `HighLatitudeRule`, `CalculationMethod` and `PrayerLocationSource` each carry a stable `id` that is what gets persisted, with `nameKey` (`prayer_fajr`, `calc_method_karachi`, …) for display. Those keys are built from the id rather than written as literals, so `test/localization_test.dart` walks the enums to prove each one has a translation.

### Constants

`lib/core/constants/app_constants.dart` centralizes storage keys, notification channel IDs, notification/alarm ID base ranges, notification-type strings, and medical-record type/category/unit/icon lookup tables. `lib/core/constants/app_colors.dart` holds the light/dark color system. Prefer extending these tables over hardcoding new literals in views/controllers.
