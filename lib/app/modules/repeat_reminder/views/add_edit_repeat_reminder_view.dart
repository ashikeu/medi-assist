import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/localization/localized_digits.dart';
import '../../../../core/utils/time_utils.dart';
import '../../../../core/widgets/alarm_sound_picker.dart';
import '../../../../core/widgets/notif_type_selector.dart';
import '../../../../models/repeat_reminder_model.dart';
import '../controllers/repeat_reminder_controller.dart';
import '../../../../core/state/live_consumer.dart';
import '../../../../core/localization/translator.dart';
import '../../../../core/navigation/app_navigator.dart';

class AddEditRepeatReminderView extends LiveConsumerWidget {
  const AddEditRepeatReminderView({super.key});

  /// How many firing times the preview lists before collapsing to "+N more".
  static const int _previewLimit = 8;

  @override
  Widget build(BuildContext context, LiveRef ref) {
    final controller = ref.watch(repeatReminderControllerProvider.notifier);
    final isEditing = controller.editingReminder != null;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: _buildAppBar(context, isEditing, isDark),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeaderCard(isEditing),
              const SizedBox(height: 24),

              _sectionLabel('repeat_name'.tr, Icons.label_rounded),
              const SizedBox(height: 10),
              _buildTitleField(controller, isDark),
              const SizedBox(height: 12),
              _buildSuggestions(controller),
              const SizedBox(height: 24),

              _sectionLabel('repeat_interval'.tr, Icons.repeat_rounded),
              const SizedBox(height: 4),
              _hint('repeat_interval_hint'.tr),
              const SizedBox(height: 12),
              _buildIntervalChips(controller, context, isDark),
              const SizedBox(height: 24),

              _sectionLabel('repeat_window'.tr, Icons.schedule_rounded),
              const SizedBox(height: 4),
              _hint('repeat_window_hint'.tr),
              const SizedBox(height: 12),
              _buildWindow(controller, context, isDark),
              const SizedBox(height: 16),
              _buildPreview(controller, isDark),
              const SizedBox(height: 24),

              _buildDaysHeader(controller),
              const SizedBox(height: 4),
              _hint('repeat_days_hint'.tr),
              const SizedBox(height: 12),
              _buildDays(controller, isDark),
              const SizedBox(height: 24),

              _sectionLabel('reminder_type'.tr, Icons.notifications_rounded),
              const SizedBox(height: 4),
              _hint('notif_type_question'.tr),
              const SizedBox(height: 12),
              LiveConsumer(builder: (ref) {
                ref.watch(repeatReminderControllerProvider.select(
                    (s) => s.selectedNotifType));
                return NotifTypeSelector(
                  selectedNotifType: controller.selectedNotifType,
                  onChanged: controller.setNotifType,
                  isDark: isDark,
                );
              }),
              const SizedBox(height: 24),

              _buildAlarmOptions(controller, isDark),

              _sectionLabel('repeat_note'.tr, Icons.notes_rounded),
              const SizedBox(height: 10),
              _buildNoteField(controller, isDark),
              const SizedBox(height: 24),

              _buildActiveToggle(controller, isDark),
              const SizedBox(height: 32),

              _buildSaveButton(controller, isEditing),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Chrome ────────────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(
      BuildContext context, bool isEditing, bool isDark) {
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
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
          ),
          child: const Icon(Icons.close_rounded, size: 20),
        ),
      ),
      actions: [
        if (isEditing)
          IconButton(
            tooltip: 'delete'.tr,
            icon: const Icon(Icons.delete_outline_rounded,
                color: AppColors.danger),
            onPressed: () {
              final c = RepeatReminderController.to;
              c.deleteReminder(c.editingReminder!, closeEditor: true);
            },
          ),
      ],
      title: Text(
        isEditing ? 'repeat_edit'.tr : 'repeat_add'.tr,
        style: const TextStyle(
            fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.3),
      ),
    );
  }

  Widget _buildHeaderCard(bool isEditing) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.repeatGradient,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child:
                const Icon(Icons.repeat_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEditing
                      ? 'repeat_update_button'.tr
                      : 'repeat_new_reminder'.tr,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  isEditing ? 'repeat_modify_details'.tr : 'repeat_subtitle'.tr,
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String label, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.repeatColor),
        const SizedBox(width: 8),
        Text(label,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _hint(String text) =>
      Text(text, style: TextStyle(fontSize: 12, color: Colors.grey.shade500));

  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
    required bool isDark,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: AppColors.repeatColor, size: 20),
      filled: true,
      fillColor: isDark ? AppColors.darkCard : AppColors.lightCard,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.repeatColor, width: 1.8),
      ),
    );
  }

  // ─── Name ──────────────────────────────────────────────────────────────────
  Widget _buildTitleField(RepeatReminderController controller, bool isDark) {
    return TextField(
      controller: controller.titleController,
      textCapitalization: TextCapitalization.sentences,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      decoration: _fieldDecoration(
        hint: 'repeat_name_hint'.tr,
        icon: Icons.label_outline_rounded,
        isDark: isDark,
      ),
    );
  }

  Widget _buildSuggestions(RepeatReminderController controller) {
    // Each preset also carries a sensible interval, applied on tap.
    final suggestions = [
      ('💧', 'repeat_preset_water'.tr, 60),
      ('👀', 'repeat_preset_eye_break'.tr, 20),
      ('🤸', 'repeat_preset_stretch'.tr, 60),
      ('🪑', 'repeat_preset_posture'.tr, 30),
      ('🚶', 'repeat_preset_walk'.tr, 90),
      ('🌬️', 'repeat_preset_breathe'.tr, 120),
    ];

    return LiveConsumer(builder: (ref) {
      ref.watch(repeatReminderControllerProvider.select(
          (s) => s.titleInputRx));
      final current = controller.titleInputRx.trim();
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: suggestions.map((s) {
          final isSelected = current == s.$2;
          return GestureDetector(
            onTap: () {
              controller.titleController.text = s.$2;
              controller.setInterval(s.$3);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.repeatColor.withValues(alpha: 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected
                      ? AppColors.repeatColor
                      : Colors.grey.withValues(alpha: 0.25),
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(s.$1, style: const TextStyle(fontSize: 14)),
                  const SizedBox(width: 5),
                  Text(
                    s.$2,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? AppColors.repeatColor
                          : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      );
    });
  }

  // ─── Interval ──────────────────────────────────────────────────────────────
  Widget _buildIntervalChips(
    RepeatReminderController controller,
    BuildContext context,
    bool isDark,
  ) {
    return LiveConsumer(builder: (ref) {
      ref.watch(repeatReminderControllerProvider.select(
          (s) => s.intervalMinutes));
      final selected = controller.intervalMinutes;
      final isCustom = !AppConstants.repeatIntervalPresets.contains(selected);

      Widget chip({
        required String label,
        required bool isSelected,
        required VoidCallback onTap,
        IconData? icon,
      }) {
        return GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              gradient: isSelected ? AppColors.repeatGradient : null,
              color: isSelected
                  ? null
                  : (isDark ? AppColors.darkCard : AppColors.lightCard),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? Colors.transparent
                    : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon,
                      size: 14,
                      color: isSelected ? Colors.white : AppColors.repeatColor),
                  const SizedBox(width: 4),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : null,
                  ),
                ),
              ],
            ),
          ),
        );
      }

      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ...AppConstants.repeatIntervalPresets.map((m) => chip(
                label: TimeUtils.formatInterval(m),
                isSelected: selected == m,
                onTap: () => controller.setInterval(m),
              )),
          chip(
            label: isCustom
                ? TimeUtils.formatInterval(selected)
                : 'repeat_interval_custom'.tr,
            icon: Icons.tune_rounded,
            isSelected: isCustom,
            onTap: () => _pickCustomInterval(controller, context),
          ),
        ],
      );
    });
  }

  Future<void> _pickCustomInterval(
    RepeatReminderController controller,
    BuildContext context,
  ) async {
    final field = TextEditingController(
      text: controller.intervalMinutes.toString(),
    );
    final error = ValueNotifier<String?>(null);

    final result = await AppNavigator.dialog<int>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('repeat_interval_custom_title'.tr),
        content: ValueListenableBuilder<String?>(
          valueListenable: error,
          builder: (_, message, _) => TextField(
              controller: field,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'repeat_interval_custom_label'.trParams({
                  'min': AppConstants.minRepeatIntervalMinutes.localizedDigits,
                  'max': AppConstants.maxRepeatIntervalMinutes.localizedDigits,
                }),
                errorText: message,
                errorMaxLines: 3,
              ),
            ),
        ),
        actions: [
          TextButton(
            onPressed: () => AppNavigator.back(),
            child: Text('cancel'.tr),
          ),
          ElevatedButton(
            onPressed: () {
              final problem = controller.validateCustomInterval(field.text);
              if (problem != null) {
                error.value = problem;
                return;
              }
              AppNavigator.back(result: int.parse(field.text.trim()));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.repeatColor,
              foregroundColor: Colors.white,
            ),
            child: Text('ok'.tr),
          ),
        ],
      ),
    );
    field.dispose();
    if (result != null) controller.setInterval(result);
  }

  // ─── Active hours ──────────────────────────────────────────────────────────
  Widget _buildWindow(
    RepeatReminderController controller,
    BuildContext context,
    bool isDark,
  ) {
    return LiveConsumer(builder: (ref) {
      ref.watch(repeatReminderControllerProvider.select(
          (s) => (
            s.allDay, s.startTime, s.endTime, s.titleInputRx,
            s.intervalMinutes, s.selectedNotifType, s.selectedDays
          )));
      final allDay = controller.allDay;
      final start = controller.startTime;
      final end = controller.endTime;
      final overnight = !allDay && controller.draft.crossesMidnight;

      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : AppColors.lightCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('repeat_all_day'.tr,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700)),
                      Text('repeat_all_day_detail'.tr,
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade500)),
                    ],
                  ),
                ),
                Switch(
                  value: allDay,
                  onChanged: (v) => controller.allDay = v,
                  activeThumbColor: AppColors.repeatColor,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _timeTile(
                    label: 'repeat_start'.tr,
                    time: start,
                    isDark: isDark,
                    onTap: () => _pickTime(
                        context, start, controller.setStartTime),
                  ),
                ),
                if (!allDay) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: _timeTile(
                      label: 'repeat_end'.tr,
                      time: end,
                      isDark: isDark,
                      onTap: () =>
                          _pickTime(context, end, controller.setEndTime),
                    ),
                  ),
                ],
              ],
            ),
            if (overnight) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.nightlight_round,
                      size: 14, color: Colors.grey.shade500),
                  const SizedBox(width: 6),
                  Text('repeat_overnight'.tr,
                      style:
                          TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                ],
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _timeTile({
    required String label,
    required TimeOfDay time,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.repeatColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.repeatColor.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style:
                          TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                  const SizedBox(height: 2),
                  Text(
                    TimeUtils.formatTimeOfDay(time),
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            const Icon(Icons.edit_rounded,
                size: 16, color: AppColors.repeatColor),
          ],
        ),
      ),
    );
  }

  Future<void> _pickTime(
    BuildContext context,
    TimeOfDay initial,
    ValueChanged<TimeOfDay> onPicked,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(
                primary: AppColors.repeatColor,
                onPrimary: Colors.white,
              ),
        ),
        child: child!,
      ),
    );
    if (picked != null) onPicked(picked);
  }

  // ─── Days ──────────────────────────────────────────────────────────────────
  Widget _buildDaysHeader(RepeatReminderController controller) {
    return Row(
      children: [
        Expanded(
          child: _sectionLabel('repeat_days'.tr, Icons.calendar_month_rounded),
        ),
        LiveConsumer(builder: (ref) {
          ref.watch(repeatReminderControllerProvider.select(
              (s) => s.selectedDays));
          final all = controller.selectedDays.length ==
              RepeatReminder.allWeekdays.length;
          return TextButton.icon(
            onPressed: controller.toggleAllDays,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.repeatColor,
              visualDensity: VisualDensity.compact,
            ),
            icon: Icon(
              all ? Icons.deselect_rounded : Icons.select_all_rounded,
              size: 18,
            ),
            label: Text(
              all ? 'repeat_days_clear_all'.tr : 'repeat_days_select_all'.tr,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildDays(RepeatReminderController controller, bool isDark) {
    return LiveConsumer(builder: (ref) {
      ref.watch(repeatReminderControllerProvider.select(
          (s) => s.selectedDays));
      final selected = controller.selectedDays.toSet();
      return Row(
        children: RepeatReminder.weekdayDisplayOrder.map((day) {
          final isSelected = selected.contains(day);
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: GestureDetector(
                onTap: () => controller.toggleDay(day),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: isSelected ? AppColors.repeatGradient : null,
                    color: isSelected
                        ? null
                        : (isDark ? AppColors.darkCard : AppColors.lightCard),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? Colors.transparent
                          : (isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder),
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'weekday_short_$day'.tr,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? Colors.white : null,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      );
    });
  }

  // ─── Preview ───────────────────────────────────────────────────────────────
  Widget _buildPreview(RepeatReminderController controller, bool isDark) {
    return LiveConsumer(builder: (ref) {
      ref.watch(repeatReminderControllerProvider.select(
          (s) => (
            s.titleInputRx, s.intervalMinutes, s.startTime, s.endTime,
            s.allDay, s.selectedNotifType, s.selectedDays
          )));
      final draft = controller.draft;
      final times = draft.dailyTimes;
      final count = times.length;
      // Not a validation: an alarm has no per-firing cost, but notifications
      // do (see AppConstants.maxRepeatNotifications), so say so up front.
      final notifOverBudget = draft.usesNotification &&
          draft.notificationsNeeded > AppConstants.maxRepeatNotifications;
      const accent = AppColors.repeatColor;

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.event_repeat_rounded,
                  size: 16,
                  color: accent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${'repeat_preview_title'.tr} · ${'repeat_per_day'.trParams({
                          'count': count.localizedDigits,
                        })}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (notifOverBudget) ...[
              Text(
                'repeat_notif_budget_note'.trParams({
                  'max': AppConstants.maxRepeatNotifications.localizedDigits,
                }),
                style: const TextStyle(fontSize: 12, color: AppColors.warning),
              ),
              const SizedBox(height: 10),
            ],
            Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ...times.take(_previewLimit).map((t) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkCard
                              : AppColors.lightCard,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          TimeUtils.formatTimeOfDay(t),
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      )),
                  if (count > _previewLimit)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 4),
                      child: Text(
                        'repeat_preview_more'.trParams({
                          'count': (count - _previewLimit).localizedDigits,
                        }),
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ),
                ],
              ),
          ],
        ),
      );
    });
  }

  // ─── Alarm options ─────────────────────────────────────────────────────────
  Widget _buildAlarmOptions(RepeatReminderController controller, bool isDark) {
    return LiveConsumer(builder: (ref) {
      ref.watch(repeatReminderControllerProvider.select(
          (s) => (s.selectedNotifType, s.vibrate, s.loopAudio)));
      final type = controller.selectedNotifType;
      final usesAlarm = type == AppConstants.notifTypeAlarm ||
          type == AppConstants.notifTypeBoth;
      if (!usesAlarm) return const SizedBox.shrink();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionLabel('alarm_sound'.tr, Icons.music_note_rounded),
          const SizedBox(height: 4),
          _hint('alarm_sound_form_hint'.tr),
          const SizedBox(height: 12),
          LiveConsumer(builder: (ref) {
            ref.watch(repeatReminderControllerProvider.select(
                (s) => s.selectedAlarmSound));
            return AlarmSoundRow(
              selected: controller.selectedAlarmSound,
              onChanged: (sound) => controller.selectedAlarmSound = sound,
              isDark: isDark,
              accent: AppColors.repeatColor,
            );
          }),
          const SizedBox(height: 12),
          _switchTile(
            icon: Icons.vibration_rounded,
            title: 'repeat_vibrate'.tr,
            detail: 'repeat_vibrate_detail'.tr,
            value: controller.vibrate,
            onChanged: (v) => controller.vibrate = v,
            isDark: isDark,
          ),
          const SizedBox(height: 10),
          _switchTile(
            icon: Icons.all_inclusive_rounded,
            title: 'repeat_loop_audio'.tr,
            detail: 'repeat_loop_audio_detail'.tr,
            value: controller.loopAudio,
            onChanged: (v) => controller.loopAudio = v,
            isDark: isDark,
          ),
          const SizedBox(height: 24),
        ],
      );
    });
  }

  Widget _switchTile({
    required IconData icon,
    required String title,
    required String detail,
    required bool value,
    required ValueChanged<bool> onChanged,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.repeatColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
                Text(detail,
                    style:
                        TextStyle(fontSize: 12, color: Colors.grey.shade500)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.repeatColor,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }

  // ─── Note ──────────────────────────────────────────────────────────────────
  Widget _buildNoteField(RepeatReminderController controller, bool isDark) {
    return TextField(
      controller: controller.noteController,
      textCapitalization: TextCapitalization.sentences,
      maxLines: 2,
      maxLength: 120,
      decoration: _fieldDecoration(
        hint: 'repeat_note_hint'.tr,
        icon: Icons.chat_bubble_outline_rounded,
        isDark: isDark,
      ),
    );
  }

  // ─── Active + save ─────────────────────────────────────────────────────────
  Widget _buildActiveToggle(RepeatReminderController controller, bool isDark) {
    return LiveConsumer(builder: (ref) {
      ref.watch(repeatReminderControllerProvider.select(
          (s) => s.isActive));
      final active = controller.isActive;
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : AppColors.lightCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: active
                    ? AppColors.secondary.withValues(alpha: 0.1)
                    : Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                active
                    ? Icons.check_circle_outline_rounded
                    : Icons.pause_circle_outline_rounded,
                color: active ? AppColors.secondary : Colors.grey,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('enable_reminders'.tr,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700)),
                  Text(
                    active
                        ? 'repeat_reminders_active'.tr
                        : 'repeat_reminders_paused'.tr,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
            Switch(
              value: active,
              onChanged: (v) => controller.isActive = v,
              activeThumbColor: AppColors.secondary,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ],
        ),
      );
    });
  }

  Widget _buildSaveButton(RepeatReminderController controller, bool isEditing) {
    return LiveConsumer(builder: (ref) {
      ref.watch(repeatReminderControllerProvider.select(
          (s) => s.isLoading));
      return SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: controller.isLoading
                ? null
                : () => isEditing
                    ? controller.updateReminder()
                    : controller.addReminder(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.repeatColor,
              disabledBackgroundColor: AppColors.repeatColor.withValues(alpha: 0.5),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
            child: controller.isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2.5),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                          isEditing
                              ? Icons.save_rounded
                              : Icons.add_circle_rounded,
                          color: Colors.white,
                          size: 20),
                      const SizedBox(width: 10),
                      Text(
                        isEditing ? 'save_changes'.tr : 'repeat_add'.tr,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white),
                      ),
                    ],
                  ),
          ),
        );
    });
  }
}
