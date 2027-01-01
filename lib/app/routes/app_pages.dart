import 'package:flutter/widgets.dart';

import '../../core/navigation/app_page_route.dart';
import '../modules/home/views/home_view.dart';
import '../modules/medicine/views/medicine_list_view.dart';
import '../modules/medicine/views/add_edit_medicine_view.dart';
import '../modules/meal/views/meal_list_view.dart';
import '../modules/meal/views/add_edit_meal_view.dart';
import '../modules/medical_records/views/medical_records_view.dart';
import '../modules/medical_records/views/medical_record_detail_view.dart';
import '../modules/medical_records/views/add_edit_medical_record_view.dart';
import '../modules/activity/views/activity_list_view.dart';
import '../modules/activity/views/add_edit_activity_view.dart';
import '../modules/prayer/views/add_edit_custom_prayer_view.dart';
import '../modules/prayer/views/add_edit_prayer_reminder_view.dart';
import '../modules/prayer/views/prayer_calendar_view.dart';
import '../modules/prayer/views/prayer_location_view.dart';
import '../modules/prayer/views/prayer_reminders_view.dart';
import '../modules/prayer/views/prayer_settings_view.dart';
import '../modules/prayer/views/prayer_times_view.dart';
import '../modules/repeat_reminder/views/add_edit_repeat_reminder_view.dart';
import '../modules/repeat_reminder/views/repeat_reminder_list_view.dart';
import '../modules/settings/views/settings_view.dart';
import '../modules/splash/views/splash_view.dart';

part 'app_routes.dart';

class AppPages {
  AppPages._();

  static const initial = Routes.splash;

  static final List<AppPage> routes = [
    AppPage(
      name: Routes.splash,
      page: () => const SplashView(),
      transition: PageTransition.fade,
    ),
    AppPage(
      name: Routes.home,
      page: () => const HomeView(),
      transition: PageTransition.fadeIn,
    ),
    AppPage(
      name: Routes.medicine,
      page: () => const MedicineListView(),
      transition: PageTransition.rightToLeft,
    ),
    AppPage(
      name: Routes.addEditMedicine,
      page: () => const AddEditMedicineView(),
      transition: PageTransition.downToUp,
    ),
    AppPage(
      name: Routes.meal,
      page: () => const MealListView(),
      transition: PageTransition.rightToLeft,
    ),
    AppPage(
      name: Routes.addEditMeal,
      page: () => const AddEditMealView(),
      transition: PageTransition.downToUp,
    ),
    AppPage(
      name: Routes.medicalRecords,
      page: () => const MedicalRecordsView(),
      transition: PageTransition.rightToLeft,
    ),
    AppPage(
      name: Routes.medicalRecordDetail,
      page: () => const MedicalRecordDetailView(),
      transition: PageTransition.rightToLeft,
    ),
    AppPage(
      name: Routes.addEditMedicalRecord,
      page: () => const AddEditMedicalRecordView(),
      transition: PageTransition.downToUp,
    ),
    AppPage(
      name: Routes.activity,
      page: () => const ActivityListView(),
      transition: PageTransition.rightToLeft,
    ),
    AppPage(
      name: Routes.addEditActivity,
      page: () => const AddEditActivityView(),
      transition: PageTransition.downToUp,
    ),
    AppPage(
      name: Routes.prayer,
      page: () => const PrayerTimesView(),
      transition: PageTransition.rightToLeft,
    ),
    AppPage(
      name: Routes.prayerCalendar,
      page: () => const PrayerCalendarView(),
      transition: PageTransition.rightToLeft,
    ),
    AppPage(
      name: Routes.prayerLocation,
      page: () => const PrayerLocationView(),
      transition: PageTransition.rightToLeft,
    ),
    AppPage(
      name: Routes.prayerSettings,
      page: () => const PrayerSettingsView(),
      transition: PageTransition.rightToLeft,
    ),
    AppPage(
      name: Routes.prayerReminders,
      page: () => const PrayerRemindersView(),
      transition: PageTransition.rightToLeft,
    ),
    AppPage(
      name: Routes.addEditPrayerReminder,
      page: () => const AddEditPrayerReminderView(),
      transition: PageTransition.downToUp,
    ),
    AppPage(
      name: Routes.addEditCustomPrayer,
      page: () => const AddEditCustomPrayerView(),
      transition: PageTransition.downToUp,
    ),
    AppPage(
      name: Routes.repeatReminder,
      page: () => const RepeatReminderListView(),
      transition: PageTransition.rightToLeft,
    ),
    AppPage(
      name: Routes.addEditRepeatReminder,
      page: () => const AddEditRepeatReminderView(),
      transition: PageTransition.downToUp,
    ),
    AppPage(
      name: Routes.settings,
      page: () => const SettingsView(),
      transition: PageTransition.rightToLeft,
    ),
  ];

  static Route<dynamic> onGenerateRoute(RouteSettings settings) => AppPageRoute(
        page: routes.firstWhere((page) => page.name == settings.name),
        settings: settings,
      );

  /// Just the one route. Flutter's default would also build a page for every
  /// parent path, and there is none at "/".
  static List<Route<dynamic>> onGenerateInitialRoutes(String name) =>
      [onGenerateRoute(RouteSettings(name: name))];
}
