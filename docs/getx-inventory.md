# GetX usage inventory

Generated from commit a581071 with GetX 4.7.3. Comment-only lines are left out. A number with `xN` means N uses on that line.

| Usage | Uses | Files |
|---|---|---|
| Imports of package:get | 69 | 69 |
| Imports of package:get_storage | 5 | 5 |
| App root (GetMaterialApp) | 1 | 1 |
| Route table (GetPage) | 21 | 1 |
| Transitions | 22 | 2 |
| Bindings classes | 9 | 9 |
| Get.put (permanent) | 8 | 1 |
| Get.lazyPut | 8 | 8 |
| Get.find | 41 | 36 |
| Get.isRegistered | 11 | 5 |
| GetxController classes | 8 | 8 |
| GetxService classes | 8 | 8 |
| onInit | 10 | 10 |
| onReady | 1 | 1 |
| onClose | 7 | 7 |
| Workers (ever) | 2 | 2 |
| Workers (once/debounce/interval/everAll) | 0 | 0 |
| GetBuilder / GetX widget / GetView | 0 | 0 |
| update() | 0 | 0 |
| Observable declarations (.obs / Rx) | 215 | 13 |
| Rx .refresh() | 2 | 1 |
| Obx | 80 | 26 |
| Get.toNamed | 30 | 12 |
| Get.offAllNamed | 1 | 1 |
| Get.back | 48 | 24 |
| Get.arguments | 4 | 3 |
| Get.dialog | 8 | 6 |
| Get.isDialogOpen | 3 | 1 |
| Get.snackbar | 4 | 1 |
| Bottom sheets (Get.bottomSheet) | 0 | 0 |
| Get.context | 5 | 5 |
| Get.width / height / theme / changeTheme | 0 | 0 |
| Get.locale / fallbackLocale / updateLocale / addTranslations | 5 | 2 |
| Translations class | 1 | 1 |
| .tr | 719 | 51 |
| .trParams | 111 | 29 |
| Middleware | 0 | 0 |
| GetConnect | 0 | 0 |
| GetStorage | 11 | 5 |

## Imports of package:get (69)

- `lib/app.dart`: 3
- `lib/app/modules/activity/bindings/activity_binding.dart`: 1
- `lib/app/modules/activity/controllers/activity_controller.dart`: 2
- `lib/app/modules/activity/views/activity_list_view.dart`: 3
- `lib/app/modules/activity/views/add_edit_activity_view.dart`: 2
- `lib/app/modules/home/bindings/home_binding.dart`: 1
- `lib/app/modules/home/controllers/home_controller.dart`: 1
- `lib/app/modules/home/views/home_view.dart`: 2
- `lib/app/modules/home/views/widgets/boot_warning_banner.dart`: 2
- `lib/app/modules/home/views/widgets/home_header.dart`: 2
- `lib/app/modules/home/views/widgets/module_card.dart`: 2
- `lib/app/modules/home/views/widgets/permission_banner.dart`: 3
- `lib/app/modules/home/views/widgets/reminder_status_card.dart`: 2
- `lib/app/modules/home/views/widgets/today_summary_card.dart`: 2
- `lib/app/modules/meal/bindings/meal_binding.dart`: 1
- `lib/app/modules/meal/controllers/meal_controller.dart`: 2
- `lib/app/modules/meal/views/add_edit_meal_view.dart`: 2
- `lib/app/modules/meal/views/meal_list_view.dart`: 3
- `lib/app/modules/medical_records/bindings/medical_records_binding.dart`: 1
- `lib/app/modules/medical_records/controllers/medical_records_controller.dart`: 2
- `lib/app/modules/medical_records/views/add_edit_medical_record_view.dart`: 2
- `lib/app/modules/medical_records/views/medical_record_detail_view.dart`: 3
- `lib/app/modules/medical_records/views/medical_records_view.dart`: 2
- `lib/app/modules/medicine/bindings/medicine_binding.dart`: 1
- `lib/app/modules/medicine/controllers/medicine_controller.dart`: 2
- `lib/app/modules/medicine/views/add_edit_medicine_view.dart`: 2
- `lib/app/modules/medicine/views/medicine_list_view.dart`: 3
- `lib/app/modules/prayer/bindings/prayer_binding.dart`: 1
- `lib/app/modules/prayer/controllers/prayer_controller.dart`: 4
- `lib/app/modules/prayer/views/add_edit_custom_prayer_view.dart`: 2
- `lib/app/modules/prayer/views/add_edit_prayer_reminder_view.dart`: 2
- `lib/app/modules/prayer/views/prayer_calendar_view.dart`: 2
- `lib/app/modules/prayer/views/prayer_location_view.dart`: 3
- `lib/app/modules/prayer/views/prayer_reminders_view.dart`: 2
- `lib/app/modules/prayer/views/prayer_settings_view.dart`: 2
- `lib/app/modules/prayer/views/prayer_times_view.dart`: 2
- `lib/app/modules/prayer/views/widgets/next_prayer_card.dart`: 2
- `lib/app/modules/prayer/views/widgets/prayer_row_tile.dart`: 2
- `lib/app/modules/repeat_reminder/bindings/repeat_reminder_binding.dart`: 1
- `lib/app/modules/repeat_reminder/controllers/repeat_reminder_controller.dart`: 2
- `lib/app/modules/repeat_reminder/views/add_edit_repeat_reminder_view.dart`: 3
- `lib/app/modules/repeat_reminder/views/repeat_reminder_list_view.dart`: 3
- `lib/app/modules/settings/bindings/settings_binding.dart`: 1
- `lib/app/modules/settings/controllers/settings_controller.dart`: 2
- `lib/app/modules/settings/views/settings_view.dart`: 2
- `lib/app/modules/splash/views/splash_view.dart`: 3
- `lib/app/routes/app_pages.dart`: 1
- `lib/core/bindings/initial_binding.dart`: 1
- `lib/core/localization/app_locales.dart`: 2
- `lib/core/localization/app_translations.dart`: 1
- `lib/core/localization/medical_labels.dart`: 1
- `lib/core/services/alarm_service.dart`: 6
- `lib/core/services/alarm_sound_service.dart`: 6
- `lib/core/services/backup_service.dart`: 4
- `lib/core/services/device_location_service.dart`: 5
- `lib/core/services/notification_service.dart`: 5
- `lib/core/services/permission_service.dart`: 3
- `lib/core/services/prayer_service.dart`: 2
- `lib/core/services/reminder_scheduler.dart`: 3
- `lib/core/services/storage_service.dart`: 2
- `lib/core/utils/app_utils.dart`: 2
- `lib/core/utils/medical_units.dart`: 1
- `lib/core/utils/time_utils.dart`: 2
- `lib/core/widgets/alarm_ringing_dialog.dart`: 3
- `lib/core/widgets/alarm_sound_picker.dart`: 2
- `lib/core/widgets/notif_type_selector.dart`: 2
- `lib/core/widgets/reminder_failure_notice.dart`: 1
- `lib/main.dart`: 6
- `lib/models/alarm_sound_model.dart`: 1

## Imports of package:get_storage (5)

- `lib/core/localization/app_locales.dart`: 3
- `lib/core/services/notification_service.dart`: 6
- `lib/core/services/storage_service.dart`: 3
- `lib/core/widgets/alarm_ringing_dialog.dart`: 4
- `lib/main.dart`: 7

## App root (GetMaterialApp) (1)

- `lib/app.dart`: 87

## Route table (GetPage) (21)

- `lib/app/routes/app_pages.dart`: 41, 46, 52, 58, 64, 70, 76, 82, 88, 94, 100, 106, 112, 118, 124, 130, 136, 142, 148, 154, 160

## Transitions (22)

- `lib/app.dart`: 124
- `lib/app/routes/app_pages.dart`: 44, 50, 56, 62, 68, 74, 80, 86, 92, 98, 104, 110, 116, 122, 128, 134, 140, 146, 152, 158, 164

## Bindings classes (9)

- `lib/app/modules/activity/bindings/activity_binding.dart`: 4
- `lib/app/modules/home/bindings/home_binding.dart`: 5
- `lib/app/modules/meal/bindings/meal_binding.dart`: 4
- `lib/app/modules/medical_records/bindings/medical_records_binding.dart`: 4
- `lib/app/modules/medicine/bindings/medicine_binding.dart`: 4
- `lib/app/modules/prayer/bindings/prayer_binding.dart`: 4
- `lib/app/modules/repeat_reminder/bindings/repeat_reminder_binding.dart`: 5
- `lib/app/modules/settings/bindings/settings_binding.dart`: 4
- `lib/core/bindings/initial_binding.dart`: 11

## Get.put (permanent) (8)

- `lib/core/bindings/initial_binding.dart`: 14, 15, 16, 17, 18, 19, 22, 23

## Get.lazyPut (8)

- `lib/app/modules/activity/bindings/activity_binding.dart`: 7
- `lib/app/modules/home/bindings/home_binding.dart`: 8
- `lib/app/modules/meal/bindings/meal_binding.dart`: 7
- `lib/app/modules/medical_records/bindings/medical_records_binding.dart`: 7
- `lib/app/modules/medicine/bindings/medicine_binding.dart`: 7
- `lib/app/modules/prayer/bindings/prayer_binding.dart`: 10
- `lib/app/modules/repeat_reminder/bindings/repeat_reminder_binding.dart`: 11
- `lib/app/modules/settings/bindings/settings_binding.dart`: 7

## Get.find (41)

- `lib/app/modules/activity/controllers/activity_controller.dart`: 14
- `lib/app/modules/activity/views/activity_list_view.dart`: 17
- `lib/app/modules/activity/views/add_edit_activity_view.dart`: 14, 119
- `lib/app/modules/home/controllers/home_controller.dart`: 10
- `lib/app/modules/home/views/home_view.dart`: 18
- `lib/app/modules/meal/controllers/meal_controller.dart`: 14
- `lib/app/modules/meal/views/add_edit_meal_view.dart`: 14, 119
- `lib/app/modules/meal/views/meal_list_view.dart`: 17
- `lib/app/modules/medical_records/controllers/medical_records_controller.dart`: 13
- `lib/app/modules/medical_records/views/add_edit_medical_record_view.dart`: 15
- `lib/app/modules/medical_records/views/medical_record_detail_view.dart`: 19
- `lib/app/modules/medical_records/views/medical_records_view.dart`: 16
- `lib/app/modules/medicine/controllers/medicine_controller.dart`: 15
- `lib/app/modules/medicine/views/add_edit_medicine_view.dart`: 14, 115
- `lib/app/modules/medicine/views/medicine_list_view.dart`: 18
- `lib/app/modules/prayer/controllers/prayer_controller.dart`: 30
- `lib/app/modules/prayer/views/add_edit_custom_prayer_view.dart`: 20
- `lib/app/modules/prayer/views/add_edit_prayer_reminder_view.dart`: 20
- `lib/app/modules/prayer/views/prayer_calendar_view.dart`: 18
- `lib/app/modules/prayer/views/prayer_location_view.dart`: 17
- `lib/app/modules/prayer/views/prayer_reminders_view.dart`: 23
- `lib/app/modules/prayer/views/prayer_settings_view.dart`: 17
- `lib/app/modules/prayer/views/prayer_times_view.dart`: 19
- `lib/app/modules/repeat_reminder/controllers/repeat_reminder_controller.dart`: 15
- `lib/app/modules/repeat_reminder/views/add_edit_repeat_reminder_view.dart`: 22, 125
- `lib/app/modules/repeat_reminder/views/repeat_reminder_list_view.dart`: 18
- `lib/app/modules/settings/controllers/settings_controller.dart`: 25, 249
- `lib/app/modules/settings/views/settings_view.dart`: 17
- `lib/core/services/alarm_service.dart`: 21
- `lib/core/services/alarm_sound_service.dart`: 51
- `lib/core/services/backup_service.dart`: 23
- `lib/core/services/device_location_service.dart`: 55
- `lib/core/services/notification_service.dart`: 16
- `lib/core/services/permission_service.dart`: 9
- `lib/core/services/prayer_service.dart`: 56
- `lib/core/services/storage_service.dart`: 23

## Get.isRegistered (11)

- `lib/app.dart`: 78
- `lib/app/modules/home/views/widgets/module_card.dart`: 100
- `lib/app/modules/prayer/controllers/prayer_controller.dart`: 344
- `lib/app/modules/settings/controllers/settings_controller.dart`: 248, 379, 382, 385, 388, 391, 394
- `lib/core/utils/medical_units.dart`: 24

## GetxController classes (8)

- `lib/app/modules/activity/controllers/activity_controller.dart`: 13
- `lib/app/modules/home/controllers/home_controller.dart`: 9
- `lib/app/modules/meal/controllers/meal_controller.dart`: 13
- `lib/app/modules/medical_records/controllers/medical_records_controller.dart`: 12
- `lib/app/modules/medicine/controllers/medicine_controller.dart`: 14
- `lib/app/modules/prayer/controllers/prayer_controller.dart`: 29
- `lib/app/modules/repeat_reminder/controllers/repeat_reminder_controller.dart`: 14
- `lib/app/modules/settings/controllers/settings_controller.dart`: 24

## GetxService classes (8)

- `lib/core/services/alarm_service.dart`: 20
- `lib/core/services/alarm_sound_service.dart`: 50
- `lib/core/services/backup_service.dart`: 22
- `lib/core/services/device_location_service.dart`: 54
- `lib/core/services/notification_service.dart`: 15
- `lib/core/services/permission_service.dart`: 8
- `lib/core/services/prayer_service.dart`: 55
- `lib/core/services/storage_service.dart`: 22

## onInit (10)

- `lib/app/modules/activity/controllers/activity_controller.dart`: 44
- `lib/app/modules/home/controllers/home_controller.dart`: 38
- `lib/app/modules/meal/controllers/meal_controller.dart`: 42
- `lib/app/modules/medical_records/controllers/medical_records_controller.dart`: 79
- `lib/app/modules/medicine/controllers/medicine_controller.dart`: 43
- `lib/app/modules/prayer/controllers/prayer_controller.dart`: 105
- `lib/app/modules/repeat_reminder/controllers/repeat_reminder_controller.dart`: 52
- `lib/app/modules/settings/controllers/settings_controller.dart`: 64
- `lib/core/services/prayer_service.dart`: 66
- `lib/core/services/storage_service.dart`: 30

## onReady (1)

- `lib/app/modules/settings/controllers/settings_controller.dart`: 146

## onClose (7)

- `lib/app/modules/activity/controllers/activity_controller.dart`: 54
- `lib/app/modules/meal/controllers/meal_controller.dart`: 48
- `lib/app/modules/medical_records/controllers/medical_records_controller.dart`: 85
- `lib/app/modules/medicine/controllers/medicine_controller.dart`: 49
- `lib/app/modules/prayer/controllers/prayer_controller.dart`: 125
- `lib/app/modules/repeat_reminder/controllers/repeat_reminder_controller.dart`: 61
- `lib/app/modules/settings/controllers/settings_controller.dart`: 139

## Workers (ever) (2)

- `lib/app/modules/prayer/controllers/prayer_controller.dart`: 121
- `lib/app/modules/settings/controllers/settings_controller.dart`: 150

## Workers (once/debounce/interval/everAll) (0)

None.

## GetBuilder / GetX widget / GetView (0)

None.

## update() (0)

None.

## Observable declarations (.obs / Rx) (215)

- `lib/app/modules/activity/controllers/activity_controller.dart`: 16x2, 17x2, 18x2, 20x2, 22x2, 25x2, 26x2, 31x2, 32x2
- `lib/app/modules/home/controllers/home_controller.dart`: 13x2, 14x2, 15x2, 19x2, 22x2, 23x2, 24x2, 25x2, 26x2, 29x2, 34x2
- `lib/app/modules/meal/controllers/meal_controller.dart`: 16x2, 17x2, 18x2, 20x2, 23x2, 24x2, 29x2, 30x2
- `lib/app/modules/medical_records/controllers/medical_records_controller.dart`: 16x2, 19x2, 20x2, 21x2, 23x2, 24x2, 29x2, 30x2
- `lib/app/modules/medicine/controllers/medicine_controller.dart`: 17x2, 18x2, 19x2, 21x2, 24x2, 25x2, 30x2, 31x2
- `lib/app/modules/prayer/controllers/prayer_controller.dart`: 37x2, 41x2, 43x2, 44x2, 47x2, 48x2, 49x2, 50x2, 51x2, 57x2, 58x2, 59x2, 62x2, 63x2, 64x2, 65x2, 68x2, 69x2, 70x2, 71x2, 72x2, 80x2, 81x2, 84x2, 85, 86, 87x2, 88x2, 89x2, 90x2, 91x2, 92x2, 99x2, 100x2, 101x2, 102x2
- `lib/app/modules/repeat_reminder/controllers/repeat_reminder_controller.dart`: 22x2, 23x2, 24x2, 31x2, 33x2, 34x2, 35x2, 36x2, 37x2, 40x2, 41x2, 42x2, 43x2, 47x2
- `lib/app/modules/repeat_reminder/views/add_edit_repeat_reminder_view.dart`: 382
- `lib/app/modules/settings/controllers/settings_controller.dart`: 28x2, 29x2, 30x2, 32x2, 35x2, 38x2, 44x2, 49x2, 54x2, 57x2, 60x2
- `lib/core/services/alarm_sound_service.dart`: 86x2
- `lib/core/services/prayer_service.dart`: 60x2
- `lib/core/widgets/alarm_sound_picker.dart`: 26
- `lib/core/widgets/notif_type_selector.dart`: 9

## Rx .refresh() (2)

- `lib/app/modules/settings/controllers/settings_controller.dart`: 250, 251

## Obx (80)

- `lib/app/modules/activity/views/activity_list_view.dart`: 28, 86, 130
- `lib/app/modules/activity/views/add_edit_activity_view.dart`: 232, 289, 399, 459
- `lib/app/modules/home/views/home_view.dart`: 44, 58, 91
- `lib/app/modules/home/views/widgets/home_header.dart`: 67, 101
- `lib/app/modules/home/views/widgets/reminder_status_card.dart`: 21
- `lib/app/modules/home/views/widgets/today_summary_card.dart`: 67
- `lib/app/modules/meal/views/add_edit_meal_view.dart`: 217, 331, 394, 454
- `lib/app/modules/meal/views/meal_list_view.dart`: 28, 81, 125
- `lib/app/modules/medical_records/views/add_edit_medical_record_view.dart`: 198, 306, 549
- `lib/app/modules/medical_records/views/medical_record_detail_view.dart`: 41, 152, 177, 207
- `lib/app/modules/medical_records/views/medical_records_view.dart`: 56, 175, 308, 494
- `lib/app/modules/medicine/views/add_edit_medicine_view.dart`: 215, 341, 401
- `lib/app/modules/medicine/views/medicine_list_view.dart`: 31, 93, 143
- `lib/app/modules/prayer/views/add_edit_custom_prayer_view.dart`: 104, 312
- `lib/app/modules/prayer/views/add_edit_prayer_reminder_view.dart`: 117, 177, 395, 509
- `lib/app/modules/prayer/views/prayer_calendar_view.dart`: 44, 109, 143
- `lib/app/modules/prayer/views/prayer_location_view.dart`: 65, 137, 186
- `lib/app/modules/prayer/views/prayer_reminders_view.dart`: 39
- `lib/app/modules/prayer/views/prayer_settings_view.dart`: 36, 101
- `lib/app/modules/prayer/views/prayer_times_view.dart`: 124, 167, 239
- `lib/app/modules/prayer/views/widgets/next_prayer_card.dart`: 29
- `lib/app/modules/repeat_reminder/views/add_edit_repeat_reminder_view.dart`: 246, 303, 388, 435, 589, 613, 663, 757, 861, 920
- `lib/app/modules/repeat_reminder/views/repeat_reminder_list_view.dart`: 25, 91
- `lib/app/modules/settings/views/settings_view.dart`: 250, 283, 315, 343, 419, 464, 502, 888
- `lib/core/widgets/alarm_sound_picker.dart`: 38, 193
- `lib/core/widgets/notif_type_selector.dart`: 55

## Get.toNamed (30)

- `lib/app/modules/activity/views/activity_list_view.dart`: 237, 327
- `lib/app/modules/home/views/widgets/home_header.dart`: 78
- `lib/app/modules/home/views/widgets/module_card.dart`: 97
- `lib/app/modules/meal/views/meal_list_view.dart`: 230, 320
- `lib/app/modules/medical_records/views/medical_record_detail_view.dart`: 368, 466
- `lib/app/modules/medical_records/views/medical_records_view.dart`: 503
- `lib/app/modules/medicine/views/medicine_list_view.dart`: 257, 351
- `lib/app/modules/prayer/views/prayer_reminders_view.dart`: 115, 181, 275, 322
- `lib/app/modules/prayer/views/prayer_times_view.dart`: 83, 89, 99, 259, 278, 288, 297
- `lib/app/modules/repeat_reminder/views/repeat_reminder_list_view.dart`: 170, 213, 240
- `lib/app/modules/settings/views/settings_view.dart`: 471, 481, 490
- `lib/core/services/notification_service.dart`: 128, 190

## Get.offAllNamed (1)

- `lib/app/modules/splash/views/splash_view.dart`: 89

## Get.back (48)

- `lib/app/modules/activity/controllers/activity_controller.dart`: 97, 142, 181
- `lib/app/modules/activity/views/activity_list_view.dart`: 56
- `lib/app/modules/activity/views/add_edit_activity_view.dart`: 99
- `lib/app/modules/meal/controllers/meal_controller.dart`: 89, 134, 172
- `lib/app/modules/meal/views/add_edit_meal_view.dart`: 99
- `lib/app/modules/meal/views/meal_list_view.dart`: 51
- `lib/app/modules/medical_records/controllers/medical_records_controller.dart`: 190, 229
- `lib/app/modules/medical_records/views/add_edit_medical_record_view.dart`: 97
- `lib/app/modules/medical_records/views/medical_record_detail_view.dart`: 71
- `lib/app/modules/medical_records/views/medical_records_view.dart`: 113
- `lib/app/modules/medicine/controllers/medicine_controller.dart`: 91, 137, 178
- `lib/app/modules/medicine/views/add_edit_medicine_view.dart`: 95
- `lib/app/modules/medicine/views/medicine_list_view.dart`: 59
- `lib/app/modules/prayer/controllers/prayer_controller.dart`: 735, 794, 890, 926
- `lib/app/modules/prayer/views/prayer_settings_view.dart`: 295, 302, 305, 332
- `lib/app/modules/prayer/views/prayer_times_view.dart`: 54
- `lib/app/modules/repeat_reminder/controllers/repeat_reminder_controller.dart`: 117, 153, 194
- `lib/app/modules/repeat_reminder/views/add_edit_repeat_reminder_view.dart`: 106, 404, 414
- `lib/app/modules/repeat_reminder/views/repeat_reminder_list_view.dart`: 62
- `lib/app/modules/settings/views/settings_view.dart`: 109
- `lib/core/services/backup_service.dart`: 316, 320
- `lib/core/services/permission_service.dart`: 117, 124
- `lib/core/utils/app_utils.dart`: 134, 145, 153, 213, 220
- `lib/core/widgets/alarm_ringing_dialog.dart`: 45, 125

## Get.arguments (4)

- `lib/app/modules/medical_records/views/add_edit_medical_record_view.dart`: 16
- `lib/app/modules/medical_records/views/medical_record_detail_view.dart`: 20
- `lib/app/modules/prayer/views/prayer_reminders_view.dart`: 26x2

## Get.dialog (8)

- `lib/app/modules/prayer/views/prayer_settings_view.dart`: 276, 324
- `lib/app/modules/repeat_reminder/views/add_edit_repeat_reminder_view.dart`: 384
- `lib/core/services/backup_service.dart`: 266
- `lib/core/services/permission_service.dart`: 76
- `lib/core/utils/app_utils.dart`: 93, 173
- `lib/core/widgets/alarm_ringing_dialog.dart`: 23

## Get.isDialogOpen (3)

- `lib/core/widgets/alarm_ringing_dialog.dart`: 16, 45, 125

## Get.snackbar (4)

- `lib/core/utils/app_utils.dart`: 11, 26, 41, 55

## Bottom sheets (Get.bottomSheet) (0)

None.

## Get.context (5)

- `lib/app/modules/activity/views/activity_list_view.dart`: 135
- `lib/app/modules/meal/views/meal_list_view.dart`: 130
- `lib/app/modules/medicine/views/medicine_list_view.dart`: 148
- `lib/core/widgets/alarm_ringing_dialog.dart`: 17
- `lib/core/widgets/notif_type_selector.dart`: 71

## Get.width / height / theme / changeTheme (0)

None.

## Get.locale / fallbackLocale / updateLocale / addTranslations (5)

- `lib/core/localization/app_locales.dart`: 88, 102
- `lib/main.dart`: 54, 55, 56

## Translations class (1)

- `lib/core/localization/app_translations.dart`: 15

## .tr (719)

- `lib/app.dart`: 95
- `lib/app/modules/activity/controllers/activity_controller.dart`: 71, 105, 112, 113, 148, 155, 156, 167, 169, 185, 188, 214, 240, 241, 248, 249
- `lib/app/modules/activity/views/activity_list_view.dart`: 79, 124, 206, 207, 217, 218, 244, 332, 344, 566, 608, 609, 610, 611, 613, 617, 619, 620
- `lib/app/modules/activity/views/add_edit_activity_view.dart`: 32, 42, 44, 52, 54, 67, 69, 115, 125x2, 158, 159, 168, 169, 198, 222, 223, 224, 225, 226, 227, 228, 229, 389, 390, 391, 392, 393, 394, 395, 434, 439, 440, 494x2
- `lib/app/modules/home/views/home_view.dart`: 77, 78, 87, 88, 119, 120, 129, 130, 139, 140, 149, 150, 162, 163, 173, 174
- `lib/app/modules/home/views/widgets/boot_warning_banner.dart`: 52, 61, 79, 85
- `lib/app/modules/home/views/widgets/home_header.dart`: 54, 113, 224x2
- `lib/app/modules/home/views/widgets/permission_banner.dart`: 50, 59
- `lib/app/modules/home/views/widgets/reminder_status_card.dart`: 35, 36, 38, 39, 41, 42, 44, 45, 113
- `lib/app/modules/home/views/widgets/today_summary_card.dart`: 54, 74, 81, 88, 105, 112, 120
- `lib/app/modules/meal/controllers/meal_controller.dart`: 64, 97, 104, 105, 140, 147, 148, 158, 160, 176, 179, 205, 230, 231, 238, 239
- `lib/app/modules/meal/views/add_edit_meal_view.dart`: 32, 37, 39, 46, 52, 54, 67, 69, 115, 125x2, 157x2, 166, 167, 196, 301, 302, 303, 304, 305, 326, 327, 328, 329, 429, 434, 435, 488x2
- `lib/app/modules/meal/views/meal_list_view.dart`: 74, 119, 199, 200, 210, 211, 237, 325, 336, 559, 583, 584, 585, 586, 587
- `lib/app/modules/medical_records/controllers/medical_records_controller.dart`: 99, 194, 199, 200, 232, 233, 238, 239, 249, 250, 251, 262x2, 264, 300, 301
- `lib/app/modules/medical_records/views/add_edit_medical_record_view.dart`: 44, 53, 66, 72, 347, 408, 515, 590
- `lib/app/modules/medical_records/views/medical_record_detail_view.dart`: 138, 162, 246, 252, 259, 268, 348, 378, 474, 486
- `lib/app/modules/medical_records/views/medical_records_view.dart`: 48, 136, 144, 216, 289, 327, 620, 633
- `lib/app/modules/medicine/controllers/medicine_controller.dart`: 65, 100, 107, 108, 143, 150, 151, 164, 166, 182, 185, 211, 245, 253, 263, 264, 271, 272
- `lib/app/modules/medicine/views/add_edit_medicine_view.dart`: 32, 37, 40, 47, 50, 63, 65, 111, 121x2, 154, 155, 164, 165, 194, 306, 307, 376, 381, 382, 436x2
- `lib/app/modules/medicine/views/medicine_list_view.dart`: 86, 98, 99, 137, 226, 227, 237, 238, 264, 356, 370
- `lib/app/modules/prayer/controllers/prayer_controller.dart`: 143, 304, 408, 435, 439, 448, 508, 520, 522, 524, 526, 528, 609, 610, 611, 674, 695, 696, 744x2, 752, 753, 771, 781, 784, 796x2, 798, 861, 862, 893, 899, 900, 911, 913, 930, 933
- `lib/app/modules/prayer/views/add_edit_custom_prayer_view.dart`: 29x2, 35, 54, 55, 63, 114, 123, 134, 158, 172, 200, 249, 265, 335x2
- `lib/app/modules/prayer/views/add_edit_prayer_reminder_view.dart`: 29x2, 35, 48, 52, 56, 64, 68, 77, 187, 196, 265, 305, 332, 386, 407, 411, 420, 424, 438, 443, 444, 453, 457, 477, 478, 488, 489, 496, 531x2
- `lib/app/modules/prayer/views/prayer_calendar_view.dart`: 26, 50, 59, 178, 179, 180, 181, 182, 183, 184, 243
- `lib/app/modules/prayer/views/prayer_location_view.dart`: 25, 35, 39, 43, 85, 129, 155, 156, 170, 198, 214, 227, 241, 266, 271, 296, 304, 313, 315, 330
- `lib/app/modules/prayer/views/prayer_reminders_view.dart`: 34, 51, 96, 118, 184, 196, 242, 283, 286, 288, 306, 381x2, 382, 397
- `lib/app/modules/prayer/views/prayer_settings_view.dart`: 25, 30, 48, 52, 56, 60, 64, 108, 112, 134, 173, 174, 195, 196, 202, 203, 225, 230, 236, 245, 251, 255, 287, 296, 309, 327, 335, 337, 377, 394, 440, 530
- `lib/app/modules/prayer/views/prayer_times_view.dart`: 73, 82, 88, 192, 194, 195, 276, 277, 284, 285, 295, 296
- `lib/app/modules/prayer/views/widgets/next_prayer_card.dart`: 41, 53, 102
- `lib/app/modules/prayer/views/widgets/prayer_row_tile.dart`: 100, 101
- `lib/app/modules/repeat_reminder/controllers/repeat_reminder_controller.dart`: 74, 125, 132, 133, 159, 166, 167, 178, 180, 198, 201, 230, 324, 326, 334, 343
- `lib/app/modules/repeat_reminder/views/add_edit_repeat_reminder_view.dart`: 40, 47, 49, 54, 56, 65, 70, 72, 83, 121, 131x2, 164, 165, 173x2, 228, 238, 239, 240, 241, 242, 243, 365, 387, 405, 420, 458, 461, 480, 491, 508, 587, 603x2, 644, 694, 766, 768, 779, 780, 788, 789, 852, 895, 900, 901, 954x2
- `lib/app/modules/repeat_reminder/views/repeat_reminder_list_view.dart`: 84, 142, 152, 177, 218, 229, 256, 339, 342, 391
- `lib/app/modules/settings/controllers/settings_controller.dart`: 128, 129, 227, 228, 241, 242, 266, 267, 272, 300, 301, 302, 306, 309, 316, 317, 318, 319, 337, 338, 341, 350, 354, 366, 367, 372
- `lib/app/modules/settings/views/settings_view.dart`: 34, 40, 48, 54, 73, 79, 85, 91, 129, 197, 225, 291, 292, 323, 324, 352, 353, 363, 364, 374, 375, 391, 392, 404, 405, 423, 425, 426, 440, 441, 449, 450, 469, 479, 480, 488, 489, 507, 546, 547, 565, 566, 574, 575, 592, 602, 603, 828, 846, 919, 927, 946
- `lib/app/modules/splash/views/splash_view.dart`: 238, 254, 269, 270, 271, 272, 325, 326, 327, 328
- `lib/core/localization/medical_labels.dart`: 72, 85, 93
- `lib/core/services/alarm_service.dart`: 18, 269, 292, 312
- `lib/core/services/alarm_sound_service.dart`: 179, 219, 279
- `lib/core/services/backup_service.dart`: 79, 80, 274, 282, 309, 317, 328
- `lib/core/services/notification_service.dart`: 272, 273, 286, 287, 300, 301, 314, 315, 328, 329, 375, 376, 393, 394, 611, 633, 652
- `lib/core/services/permission_service.dart`: 98, 104, 118, 125
- `lib/core/services/prayer_service.dart`: 42, 259
- `lib/core/services/reminder_scheduler.dart`: 451
- `lib/core/utils/app_utils.dart`: 12, 27, 42, 56, 146, 155, 214, 224, 242, 244, 246, 248, 250
- `lib/core/utils/time_utils.dart`: 25x2, 34, 35, 36, 37, 38, 39, 45, 84, 85, 86, 87, 112, 114
- `lib/core/widgets/alarm_ringing_dialog.dart`: 67, 119, 191, 241
- `lib/core/widgets/alarm_sound_picker.dart`: 82, 105, 206, 214, 220, 224, 231, 232, 238, 241, 242, 247, 248, 255, 291, 384, 445, 457, 486, 489, 503, 505, 507, 510
- `lib/core/widgets/notif_type_selector.dart`: 27, 28, 34, 35, 41, 42, 48, 49
- `lib/core/widgets/reminder_failure_notice.dart`: 18, 20, 30
- `lib/models/alarm_sound_model.dart`: 88, 90, 92

## .trParams (111)

- `lib/app/modules/activity/controllers/activity_controller.dart`: 106, 149, 168, 184, 207, 211
- `lib/app/modules/meal/controllers/meal_controller.dart`: 98, 141, 159, 175, 198, 202
- `lib/app/modules/medical_records/controllers/medical_records_controller.dart`: 193
- `lib/app/modules/medical_records/views/add_edit_medical_record_view.dart`: 112, 113, 150, 151, 160, 591
- `lib/app/modules/medical_records/views/medical_record_detail_view.dart`: 337, 349
- `lib/app/modules/medical_records/views/medical_records_view.dart`: 57, 248, 261
- `lib/app/modules/medicine/controllers/medicine_controller.dart`: 101, 144, 165, 181, 204, 208, 234
- `lib/app/modules/medicine/views/medicine_list_view.dart`: 95
- `lib/app/modules/prayer/controllers/prayer_controller.dart`: 510, 675, 746, 783, 828, 894, 912, 929
- `lib/app/modules/prayer/views/add_edit_custom_prayer_view.dart`: 267, 270, 273
- `lib/app/modules/prayer/views/add_edit_prayer_reminder_view.dart`: 304
- `lib/app/modules/prayer/views/prayer_location_view.dart`: 112
- `lib/app/modules/prayer/views/prayer_reminders_view.dart`: 337, 399, 401
- `lib/app/modules/prayer/views/prayer_settings_view.dart`: 147, 152, 253, 339
- `lib/app/modules/prayer/views/widgets/prayer_row_tile.dart`: 107
- `lib/app/modules/repeat_reminder/controllers/repeat_reminder_controller.dart`: 126, 160, 179, 197, 226, 284, 315, 329
- `lib/app/modules/repeat_reminder/views/add_edit_repeat_reminder_view.dart`: 394, 694, 709, 740
- `lib/app/modules/repeat_reminder/views/repeat_reminder_list_view.dart`: 93, 257, 325, 351, 353, 356
- `lib/app/modules/settings/controllers/settings_controller.dart`: 96, 181, 225, 239, 259
- `lib/app/modules/settings/views/settings_view.dart`: 206, 508, 593, 938, 960
- `lib/core/localization/medical_labels.dart`: 81
- `lib/core/services/alarm_service.dart`: 270, 293, 313
- `lib/core/services/backup_service.dart`: 287, 290, 293, 296, 299, 302
- `lib/core/services/notification_service.dart`: 612, 634, 653
- `lib/core/services/reminder_scheduler.dart`: 461, 466, 470, 473, 646
- `lib/core/utils/time_utils.dart`: 97, 100, 102
- `lib/core/widgets/alarm_ringing_dialog.dart`: 51, 81, 115, 214
- `lib/core/widgets/alarm_sound_picker.dart`: 92, 207, 488
- `lib/core/widgets/reminder_failure_notice.dart`: 19, 29

## Middleware (0)

None.

## GetConnect (0)

None.

## GetStorage (11)

- `lib/core/localization/app_locales.dart`: 78
- `lib/core/services/notification_service.dart`: 110, 176, 226
- `lib/core/services/storage_service.dart`: 26, 27, 32, 33
- `lib/core/widgets/alarm_ringing_dialog.dart`: 19
- `lib/main.dart`: 43, 44
