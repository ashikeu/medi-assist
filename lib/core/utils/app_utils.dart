import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import '../widgets/app_snackbar.dart';
import '../localization/translator.dart';
import '../navigation/app_navigator.dart';

class AppUtils {
  AppUtils._();

  // ─── Snackbars ───────────────────────────────────────────────────────────────

  static void showSuccess(String message, {String? title}) {
    AppSnackbar.show(
      title: title ?? 'success'.tr,
      message: message,
      backgroundColor: AppColors.secondary,
      icon: Icons.check_circle_rounded,
      animationDuration: const Duration(milliseconds: 400),
    );
  }

  static void showError(String message, {String? title}) {
    AppSnackbar.show(
      title: title ?? 'error'.tr,
      message: message,
      backgroundColor: AppColors.danger,
      icon: Icons.error_rounded,
      animationDuration: const Duration(milliseconds: 400),
    );
  }

  static void showWarning(String message, {String? title}) {
    AppSnackbar.show(
      title: title ?? 'warning'.tr,
      message: message,
      backgroundColor: AppColors.warning,
      icon: Icons.warning_rounded,
    );
  }

  static void showInfo(String message, {String? title}) {
    AppSnackbar.show(
      title: title ?? 'info'.tr,
      message: message,
      backgroundColor: AppColors.primary,
      icon: Icons.info_rounded,
    );
  }

  // ─── Dialogs ─────────────────────────────────────────────────────────────────

  /// Modal outcome popup for save actions — the success/failure counterpart to
  /// [showConfirmDialog].
  ///
  /// Deliberately fire-and-forget (`void`, not `Future`): callers show it right
  /// after `AppNavigator.back()`, and awaiting it inside a `try` would hold the save
  /// method's `finally` — and so `isLoading` — until the user taps OK, leaving a
  /// spinner running behind the dialog. It is also queued to the next frame so
  /// the dialog route is never pushed in the same frame the form is popped.
  /// [actionLabel] adds a second button above OK — used to send the user
  /// straight to the system screen that would fix a failure, rather than
  /// telling them something is wrong and leaving them to find it.
  static void showResultDialog({
    required bool success,
    required String title,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final color = success ? AppColors.secondary : AppColors.danger;
    final icon =
        success ? Icons.check_circle_rounded : Icons.error_outline_rounded;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppNavigator.dialog(
        AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          contentPadding: const EdgeInsets.all(24),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 32),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              if (actionLabel != null) ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      AppNavigator.back();
                      onAction?.call();
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: color),
                    child: Text(actionLabel),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => AppNavigator.back(),
                    child: Text('ok'.tr),
                  ),
                ),
              ] else
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => AppNavigator.back(),
                    style: ElevatedButton.styleFrom(backgroundColor: color),
                    child: Text('ok'.tr),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }

  static Future<bool> showConfirmDialog({
    required String title,
    required String message,
    String? confirmText,
    String? cancelText,
    Color confirmColor = AppColors.danger,
    IconData icon = Icons.delete_outline_rounded,
  }) async {
    final result = await AppNavigator.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.all(24),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: confirmColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: confirmColor, size: 32),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => AppNavigator.back(result: false),
                    child: Text(cancelText ?? 'cancel'.tr),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => AppNavigator.back(result: true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: confirmColor,
                    ),
                    child: Text(confirmText ?? 'delete'.tr),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      barrierDismissible: false,
    );
    return result ?? false;
  }

  // ─── Notification Type Helpers ───────────────────────────────────────────────

  static String notifTypeLabel(String type) {
    switch (type) {
      case 'notification':
        return 'notif_type_notification'.tr;
      case 'alarm':
        return 'notif_type_alarm'.tr;
      case 'both':
        return 'notif_type_both'.tr;
      case 'none':
        return 'notif_type_none'.tr;
      default:
        return 'notif_type_notification'.tr;
    }
  }

  static IconData notifTypeIcon(String type) {
    switch (type) {
      case 'notification':
        return Icons.notifications_outlined;
      case 'alarm':
        return Icons.alarm_outlined;
      case 'both':
        return Icons.notifications_active_outlined;
      case 'none':
        return Icons.notifications_off_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }

  static Color notifTypeColor(String type) {
    switch (type) {
      case 'notification':
        return AppColors.primary;
      case 'alarm':
        return AppColors.warning;
      case 'both':
        return AppColors.secondary;
      case 'none':
        return Colors.grey;
      default:
        return AppColors.primary;
    }
  }

  // ─── Module Color/Icon Helpers ───────────────────────────────────────────────

  static Color moduleColor(String module) {
    switch (module) {
      case 'medicine':
        return AppColors.medicineColor;
      case 'meal':
        return AppColors.mealColor;
      case 'medical':
        return AppColors.medicalColor;
      case 'activity':
        return AppColors.activityColor;
      case 'prayer':
        return AppColors.prayerColor;
      default:
        return AppColors.primary;
    }
  }
}