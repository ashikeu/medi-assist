import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import '../constants/app_constants.dart';
import '../localization/translator.dart';

/// Reusable notification type selector used in medicine, meal & activity forms.
class NotifTypeSelector extends StatelessWidget {
  final String selectedNotifType;
  final Function(String) onChanged;
  final bool isDark;

  const NotifTypeSelector({
    super.key,
    required this.selectedNotifType,
    required this.onChanged,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    // Rebuilt every build rather than const, so the labels follow the
    // language the user has selected.
    final types = [
      (
        AppConstants.notifTypeNotification,
        'notif_type_notification'.tr,
        'notif_type_notification_detail'.tr,
        Icons.notifications_outlined,
        AppColors.primary,
      ),
      (
        AppConstants.notifTypeAlarm,
        'notif_type_alarm'.tr,
        'notif_type_alarm_detail'.tr,
        Icons.alarm_rounded,
        AppColors.warning,
      ),
      (
        AppConstants.notifTypeBoth,
        'notif_type_both_short'.tr,
        'notif_type_both'.tr,
        Icons.notifications_active_rounded,
        AppColors.secondary,
      ),
      (
        AppConstants.notifTypeNone,
        'notif_type_none'.tr,
        'notif_type_none_detail'.tr,
        Icons.notifications_off_outlined,
        Colors.grey,
      ),
    ];

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: types.map((type) {
        final isSelected = selectedNotifType == type.$1;
        return GestureDetector(
          onTap: () => onChanged(type.$1),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: (MediaQuery.of(context).size.width - 52) / 2,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? type.$5.withOpacity(0.1)
                  : (isDark ? AppColors.darkCard : AppColors.lightCard),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? type.$5
                    : (isDark
                        ? AppColors.darkBorder
                        : AppColors.lightBorder),
                width: isSelected ? 1.8 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  type.$4,
                  color: isSelected ? type.$5 : Colors.grey.shade400,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        type.$2,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? type.$5 : null,
                        ),
                      ),
                      Text(
                        type.$3,
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  Icon(
                    Icons.check_circle_rounded,
                    color: type.$5,
                    size: 16,
                  ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}