import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'storage_service.dart';

/// Spots a phone that blocked the app from starting after a reboot.
///
/// A reboot wipes every scheduled alarm, and only the BOOT_COMPLETED broadcast
/// re-arms them while the app is closed. Tecno/Infinix/itel, Xiaomi,
/// OPPO/Realme, Vivo, Huawei and others withhold that broadcast from apps the
/// user has not allowed to "auto-start" — the default for a new install — so
/// every reminder silently stays dead until the app is next opened. The native
/// side (`BootHealth.kt`) stamps each time the broadcast does arrive; this asks
/// whether it arrived for the current boot.
class BootHealth {
  BootHealth._();

  static const _channel = MethodChannel('com.softechlimited.medi_assist_app/boot_health');

  /// Whether the user should be warned: the phone booted, the broadcast never
  /// came, and the user has not dismissed the warning for this boot.
  static Future<bool> shouldWarn() async {
    try {
      final result =
          await _channel.invokeMapMethod<String, dynamic>('status');
      if (result == null || result['status'] != 'blocked') return false;
      final bootAt = (result['bootAt'] as num).toInt();
      return !_sameBoot(StorageService.to.bootWarningDismissedFor, bootAt);
    } catch (e) {
      debugPrint('BootHealth.shouldWarn failed: $e');
      return false;
    }
  }

  /// Hides the warning until the phone next reboots.
  static Future<void> dismissForThisBoot() async {
    try {
      final result =
          await _channel.invokeMapMethod<String, dynamic>('status');
      final bootAt = (result?['bootAt'] as num?)?.toInt();
      if (bootAt != null) {
        await StorageService.to.setBootWarningDismissedFor(bootAt);
      }
    } catch (e) {
      debugPrint('BootHealth.dismissForThisBoot failed: $e');
    }
  }

  /// Opens the manufacturer's auto-start screen, or App info if this phone
  /// has none the app knows of.
  static Future<void> openAutoStartSettings() async {
    try {
      await _channel.invokeMethod<bool>('openAutoStart');
    } catch (e) {
      debugPrint('BootHealth.openAutoStartSettings failed: $e');
    }
  }

  /// The boot time is derived from `now - uptime`, so two reads of the same
  /// boot differ by a few milliseconds; a minute apart is a different boot.
  static bool _sameBoot(int? a, int b) =>
      a != null && (a - b).abs() < const Duration(minutes: 1).inMilliseconds;
}
