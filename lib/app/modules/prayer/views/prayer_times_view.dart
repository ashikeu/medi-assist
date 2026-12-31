import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/prayer/calculation_params.dart';
import '../../../../core/services/prayer_service.dart';
import '../../../routes/app_pages.dart';
import '../controllers/prayer_controller.dart';
import 'widgets/next_prayer_card.dart';
import 'widgets/prayer_row_tile.dart';
import '../../../../core/state/live_consumer.dart';
import '../../../../core/localization/translator.dart';
import '../../../../core/navigation/app_navigator.dart';

/// The prayer module's home: today's schedule, the countdown to the next
/// prayer, and the way in to everything else.
class PrayerTimesView extends LiveConsumerWidget {
  const PrayerTimesView({super.key});

  @override
  Widget build(BuildContext context, LiveRef ref) {
    final controller = ref.watch(prayerControllerProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: _buildAppBar(context, isDark),
      body: RefreshIndicator(
        onRefresh: () async => controller.refreshAll(),
        color: AppColors.prayerColor,
        child: ListView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            NextPrayerCard(controller: controller),
            const SizedBox(height: 16),
            _buildLocationCard(controller, isDark),
            const SizedBox(height: 16),
            _buildDateBar(context, controller, isDark),
            const SizedBox(height: 12),
            _buildScheduleList(controller, isDark),
            const SizedBox(height: 20),
            _buildActions(controller, isDark),
          ],
        ),
      ),
    );
  }

  // ─── AppBar ───────────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(BuildContext context, bool isDark) {
    return AppBar(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      leading: GestureDetector(
        onTap: () => AppNavigator.back(),
        child: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : AppColors.lightCard,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
          ),
          child: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color:
                isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
          ),
        ),
      ),
      title: Text(
        'module_prayer_title'.tr,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      actions: [
        IconButton(
          tooltip: 'prayer_calendar_title'.tr,
          onPressed: () => AppNavigator.toNamed(Routes.prayerCalendar),
          icon: const Icon(Icons.calendar_month_rounded,
              color: AppColors.prayerColor),
        ),
        IconButton(
          tooltip: 'prayer_settings_title'.tr,
          onPressed: () => AppNavigator.toNamed(Routes.prayerSettings),
          icon: const Icon(Icons.tune_rounded, color: AppColors.prayerColor),
        ),
      ],
    );
  }

  // ─── Location ─────────────────────────────────────────────────────────────
  Widget _buildLocationCard(PrayerController controller, bool isDark) {
    return InkWell(
      onTap: () => AppNavigator.toNamed(Routes.prayerLocation),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : AppColors.lightCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.prayerColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.place_outlined,
                  color: AppColors.prayerColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: LiveConsumer(builder: (ref) {
                ref.watch(prayerControllerProvider.select(
                    (s) => (s.locationLabel, s.methodLabel)));
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      controller.locationLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      controller.usesForeignTimeZone
                          ? '${controller.methodLabel} • ${controller.timeZoneLabel}'
                          : controller.methodLabel,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                );
              }),
            ),
            Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }

  // ─── Date selector ────────────────────────────────────────────────────────
  Widget _buildDateBar(
    BuildContext context,
    PrayerController controller,
    bool isDark,
  ) {
    return LiveConsumer(builder: (ref) {
      ref.watch(prayerControllerProvider.select((s) => s.selectedDate));
      final date = controller.selectedDate;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : AppColors.lightCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
        child: Row(
          children: [
            IconButton(
              onPressed: () => controller.shiftDay(-1),
              icon: const Icon(Icons.chevron_left_rounded),
              color: AppColors.prayerColor,
            ),
            Expanded(
              child: GestureDetector(
                onTap: () => _pickDate(context, controller),
                child: Column(
                  children: [
                    Text(
                      controller.isShowingToday
                          ? 'prayer_today'.tr
                          : controller.isShowingTomorrow
                              ? 'prayer_tomorrow'.tr
                              : 'prayer_selected_date'.tr,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.prayerColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      controller.formatDateLabel(date),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              onPressed: () => controller.shiftDay(1),
              icon: const Icon(Icons.chevron_right_rounded),
              color: AppColors.prayerColor,
            ),
          ],
        ),
      );
    });
  }

  Future<void> _pickDate(
      BuildContext context, PrayerController controller) async {
    final current = controller.selectedDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(current.year - 5),
      lastDate: DateTime(current.year + 5),
    );
    if (picked != null) controller.selectDate(picked);
  }

  // ─── Schedule ─────────────────────────────────────────────────────────────
  Widget _buildScheduleList(PrayerController controller, bool isDark) {
    return LiveConsumer(builder: (ref) {
      ref.watch(prayerControllerProvider.select(
          (s) => (s.schedule, s.currentPrayerId, s.nextPrayerId, s.reminders)));
      final rows = controller.schedule.toList();
      final currentId = controller.currentPrayerId;
      final nextId = controller.nextPrayerId;

      return Column(
        children: rows
            .map((entry) => PrayerRowTile(
                  entry: entry,
                  isDark: isDark,
                  isCurrent: entry.id == currentId,
                  isNext: entry.id == nextId,
                  startLabel: controller.formatInstant(entry.start),
                  endLabel: entry.end == null
                      ? null
                      : controller.formatInstant(entry.end),
                  reminderCount: controller.activeReminderCountFor(entry.id),
                  onTap: () => AppNavigator.toNamed(
                    Routes.prayerReminders,
                    arguments: entry.id,
                  ),
                ))
            .toList(),
      );
    });
  }

  // ─── Actions ──────────────────────────────────────────────────────────────
  Widget _buildActions(PrayerController controller, bool isDark) {
    return Column(
      children: [
        _ActionTile(
          isDark: isDark,
          icon: Icons.notifications_active_outlined,
          title: 'prayer_reminders_title'.tr,
          subtitle: 'prayer_reminders_subtitle'.tr,
          onTap: () => AppNavigator.toNamed(Routes.prayerReminders),
        ),
        const SizedBox(height: 10),
        _ActionTile(
          isDark: isDark,
          icon: Icons.add_circle_outline_rounded,
          title: 'prayer_custom_add'.tr,
          subtitle: 'prayer_custom_subtitle'.tr,
          onTap: () {
            controller.prepareCustomForAdd();
            AppNavigator.toNamed(Routes.addEditCustomPrayer);
          },
        ),
        const SizedBox(height: 10),
        _ActionTile(
          isDark: isDark,
          icon: Icons.explore_outlined,
          title: 'prayer_settings_title'.tr,
          subtitle: 'prayer_settings_subtitle'.tr,
          onTap: () => AppNavigator.toNamed(Routes.prayerSettings),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.isDark,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final bool isDark;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : AppColors.lightCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.prayerColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }
}

/// Icon for each prayer, shared by the schedule and the reminder screens.
IconData prayerIconFor(PrayerScheduleEntry entry) {
  switch (entry.kind) {
    case PrayerKind.fajr:
      return Icons.wb_twilight_rounded;
    case PrayerKind.sunrise:
      return Icons.wb_sunny_outlined;
    case PrayerKind.dhuhr:
      return Icons.light_mode_rounded;
    case PrayerKind.asr:
      return Icons.wb_cloudy_outlined;
    case PrayerKind.maghrib:
      return Icons.nights_stay_outlined;
    case PrayerKind.sunset:
      return Icons.wb_twilight_rounded;
    case PrayerKind.isha:
      return Icons.dark_mode_rounded;
    case PrayerKind.midnight:
      return Icons.bedtime_outlined;
    case PrayerKind.tahajjud:
      return Icons.auto_awesome_outlined;
    case null:
      return Icons.star_outline_rounded;
  }
}
