import 'package:material_ui/material_ui.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/localized_digits.dart';
import '../../../../core/utils/app_utils.dart';
import '../../../../core/utils/time_utils.dart';
import '../../../../models/repeat_reminder_model.dart';
import '../../../routes/app_pages.dart';
import '../controllers/repeat_reminder_controller.dart';
import '../../../../core/state/live_consumer.dart';
import '../../../../core/localization/translator.dart';
import '../../../../core/themes/app_theme.dart';
import '../../../../core/navigation/app_navigator.dart';

class RepeatReminderListView extends LiveConsumerWidget {
  const RepeatReminderListView({super.key});

  @override
  Widget build(BuildContext context, LiveRef ref) {
    final controller = ref.watch(repeatReminderControllerProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: _buildAppBar(context, controller, isDark),
      floatingActionButton: _buildFAB(controller),
      body: LiveConsumer(builder: (ref) {
        ref.watch(repeatReminderControllerProvider.select(
            (s) => (s.isLoading, s.reminders)));
        if (controller.isLoading && controller.reminders.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.repeatColor),
          );
        }
        if (controller.reminders.isEmpty) {
          return _buildEmptyState(controller);
        }
        final now = DateTime.now();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          physics: const BouncingScrollPhysics(),
          children: controller.reminders
              .map((r) => _RepeatReminderCard(
                    key: ValueKey(r.id),
                    reminder: r,
                    controller: controller,
                    isDark: isDark,
                    now: now,
                  ))
              .toList(),
        );
      }),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    RepeatReminderController controller,
    bool isDark,
  ) {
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
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'repeat_title'.tr,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          LiveConsumer(builder: (ref) {
            ref.watch(repeatReminderControllerProvider.select(
                (s) => s.activeCount));
            return Text(
              'repeat_active_count'.trParams({
                'count': controller.activeCount.localizedDigits,
              }),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.repeatColor,
                fontWeight: FontWeight.w500,
              ),
            );
          }),
        ],
      ),
      actions: [
        Container(
          margin: const EdgeInsets.only(right: 16),
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            gradient: AppColors.repeatGradient,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.repeat_rounded, color: Colors.white, size: 22),
        ),
      ],
    );
  }

  Widget _buildEmptyState(RepeatReminderController controller) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: const BoxDecoration(
                color: AppColors.repeatColorLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.repeat_rounded,
                size: 52,
                color: AppColors.repeatColor,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'repeat_empty_title'.tr,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'repeat_empty_detail'.tr,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade500,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFAB(RepeatReminderController controller) {
    return FloatingActionButton.extended(
      onPressed: () {
        controller.prepareForAdd();
        AppNavigator.toNamed(Routes.addEditRepeatReminder);
      },
      backgroundColor: AppColors.repeatColor,
      foregroundColor: Colors.white,
      elevation: 4,
      icon: const Icon(Icons.add_rounded),
      label: Text(
        'repeat_add'.tr,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
  }
}

// ─── Card ─────────────────────────────────────────────────────────────────────
class _RepeatReminderCard extends StatelessWidget {
  const _RepeatReminderCard({
    super.key,
    required this.reminder,
    required this.controller,
    required this.isDark,
    required this.now,
  });

  final RepeatReminder reminder;
  final RepeatReminderController controller;
  final bool isDark;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Slidable(
        key: ValueKey(reminder.id),
        endActionPane: ActionPane(
          motion: const DrawerMotion(),
          extentRatio: 0.45,
          children: [
            SlidableAction(
              padding: AppTheme.swipeActionPadding,
              onPressed: (_) {
                controller.prepareForEdit(reminder);
                AppNavigator.toNamed(Routes.addEditRepeatReminder);
              },
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: Icons.edit_rounded,
              label: 'edit'.tr,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(14),
                bottomLeft: Radius.circular(14),
              ),
            ),
            SlidableAction(
              padding: AppTheme.swipeActionPadding,
              onPressed: (_) => controller.deleteReminder(reminder),
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
              icon: Icons.delete_rounded,
              label: 'delete'.tr,
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(14),
                bottomRight: Radius.circular(14),
              ),
            ),
          ],
        ),
        child: GestureDetector(
          onTap: () {
            controller.prepareForEdit(reminder);
            AppNavigator.toNamed(Routes.addEditRepeatReminder);
          },
          child: _buildCard(),
        ),
      ),
    );
  }

  Widget _buildCard() {
    final active = reminder.isActive;
    final notifColor = AppUtils.notifTypeColor(reminder.notificationType);
    final notifIcon = AppUtils.notifTypeIcon(reminder.notificationType);
    final notifLabel = AppUtils.notifTypeLabel(reminder.notificationType);
    final next = active ? reminder.nextOccurrence(now) : null;

    final window = reminder.isAllDay
        ? 'repeat_all_day'.tr
        : 'repeat_window_range'.trParams({
            'start': TimeUtils.formatTimeOfDay(reminder.startTime),
            'end': TimeUtils.formatTimeOfDay(reminder.endTime),
          });

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active
              ? AppColors.repeatColor.withValues(alpha: 0.25)
              : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
          width: 1.2,
        ),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: AppColors.repeatColor.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              gradient: active ? AppColors.repeatGradient : null,
              color: active
                  ? null
                  : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.repeat_rounded,
              color: active ? Colors.white : Colors.grey.shade400,
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reminder.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: active ? null : Colors.grey.shade500,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _chip(
                      icon: Icons.repeat_rounded,
                      label: 'repeat_every'.trParams({
                        'interval':
                            TimeUtils.formatInterval(reminder.intervalMinutes),
                      }),
                      color: AppColors.repeatColor,
                    ),
                    _chip(
                      icon: Icons.schedule_rounded,
                      label: window,
                      color: Colors.grey.shade600,
                    ),
                    _chip(
                      icon: Icons.calendar_month_rounded,
                      label: reminder.isEveryDay
                          ? 'repeat_days_every_day'.tr
                          : RepeatReminder.weekdayDisplayOrder
                              .where(reminder.days.contains)
                              .map((d) => 'weekday_short_$d'.tr)
                              .join(', '),
                      color: Colors.grey.shade600,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  next != null
                      ? '${'repeat_per_day'.trParams({
                            'count': reminder.firingsPerDay.localizedDigits,
                          })} · ${'repeat_next_at'.trParams({
                            'time': TimeUtils.formatDateTime(next),
                          })}'
                      : 'repeat_per_day'.trParams({
                          'count': reminder.firingsPerDay.localizedDigits,
                        }),
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(notifIcon, size: 12, color: notifColor),
                    const SizedBox(width: 4),
                    Text(
                      notifLabel,
                      style: TextStyle(
                        fontSize: 11,
                        color: notifColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Switch(
                value: active,
                onChanged: (_) => controller.toggleActive(reminder),
                activeThumbColor: AppColors.repeatColor,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              const SizedBox(height: 6),
              Text(
                'swipe_hint'.tr,
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey.shade400,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
