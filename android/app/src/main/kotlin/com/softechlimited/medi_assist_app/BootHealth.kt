package com.softechlimited.medi_assist_app

import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.SystemClock
import android.provider.Settings
import android.util.Log

/**
 * Detects a phone that never told the app it had restarted, and opens the
 * screen that fixes it.
 *
 * A reboot wipes every alarm the OS was holding. The only thing that brings
 * reminders back with the app closed is the BOOT_COMPLETED broadcast — both
 * flutter_local_notifications' receiver and [DailyAlarmRearmReceiver] hang
 * off it. Several manufacturers (Tecno/Infinix/itel, Xiaomi, OPPO/Realme,
 * Vivo, Huawei…) withhold that broadcast from any app the user has not
 * allowed to "auto-start", which is the default for a newly installed app.
 * Nothing crashes and nothing is logged: reminders simply stay dead until
 * the user happens to open the app.
 *
 * No code can bypass that switch, so the app does the next best thing: the
 * receiver stamps the time it last ran ([recordHandled]), and on launch
 * [status] compares it with when the phone booted. A boot with no stamp
 * after it means the broadcast was blocked, and the UI sends the user to
 * the manufacturer's auto-start screen ([openAutoStartSettings]).
 */
object BootHealth {
    private const val TAG = "BootHealth"
    private const val PREFS = "mediassist_boot_health"
    private const val KEY_HANDLED_AT = "boot_handled_at"

    /**
     * BOOT_COMPLETED can arrive a minute or more after unlock on a busy
     * phone. Until this much uptime has passed, a missing stamp is not yet
     * evidence of anything.
     */
    private const val GRACE_MS = 5 * 60 * 1000L

    const val STATUS_OK = "ok"
    const val STATUS_BLOCKED = "blocked"
    const val STATUS_UNKNOWN = "unknown"

    /** Called by [DailyAlarmRearmReceiver] for boot and app-update broadcasts. */
    fun recordHandled(context: Context) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putLong(KEY_HANDLED_AT, System.currentTimeMillis())
            .apply()
    }

    /**
     * `ok`      — the receiver ran for the current boot;
     * `blocked` — the phone booted, enough time passed, and it never ran;
     * `unknown` — too early to tell, or the app was installed after the boot
     *             (a fresh install receives no broadcast to stamp with).
     */
    fun status(context: Context): Map<String, Any> {
        val now = System.currentTimeMillis()
        val uptime = SystemClock.elapsedRealtime()
        val bootAt = now - uptime
        val handledAt = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getLong(KEY_HANDLED_AT, 0L)

        val installedOrUpdatedAt = try {
            context.packageManager.getPackageInfo(context.packageName, 0).lastUpdateTime
        } catch (e: Exception) {
            0L
        }

        val status = when {
            handledAt >= bootAt -> STATUS_OK
            installedOrUpdatedAt >= bootAt -> STATUS_UNKNOWN
            uptime < GRACE_MS -> STATUS_UNKNOWN
            else -> STATUS_BLOCKED
        }
        return mapOf("status" to status, "bootAt" to bootAt)
    }

    /**
     * Manufacturer auto-start screens, most specific first. These are private
     * activities that move between OS versions, so each is tried in turn and
     * the app's own "App info" page is the last resort — from there every
     * one of these skins links to its battery/auto-start controls.
     */
    private val AUTO_START_COMPONENTS = listOf(
        // Tecno / Infinix / itel (Transsion HiOS / XOS) — Phone Master
        "com.transsion.phonemaster" to "com.cyin.himgr.autostart.AutoStartActivity",
        // Xiaomi / Redmi / POCO
        "com.miui.securitycenter" to "com.miui.permcenter.autostart.AutoStartManagementActivity",
        // OPPO / Realme / OnePlus (ColorOS)
        "com.coloros.safecenter" to "com.coloros.safecenter.permission.startup.StartupAppListActivity",
        "com.coloros.safecenter" to "com.coloros.safecenter.startupapp.StartupAppListActivity",
        "com.oplus.safecenter" to "com.oplus.safecenter.permission.startup.StartupAppListActivity",
        "com.oppo.safe" to "com.oppo.safe.permission.startup.StartupAppListActivity",
        // Vivo / iQOO
        "com.vivo.permissionmanager" to "com.vivo.permissionmanager.activity.BgStartUpManagerActivity",
        "com.iqoo.secure" to "com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity",
        // Huawei / Honor
        "com.huawei.systemmanager" to "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
        "com.huawei.systemmanager" to "com.huawei.systemmanager.optimize.process.ProtectActivity",
        // Asus
        "com.asus.mobilemanager" to "com.asus.mobilemanager.autostart.AutoStartActivity",
    )

    /** Returns `true` for a manufacturer screen, `false` for the App info fallback. */
    fun openAutoStartSettings(context: Context): Boolean {
        for ((pkg, cls) in AUTO_START_COMPONENTS) {
            val intent = Intent().setComponent(ComponentName(pkg, cls))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            try {
                context.startActivity(intent)
                Log.d(TAG, "Opened auto-start screen $pkg/$cls")
                return true
            } catch (e: ActivityNotFoundException) {
                // Not this manufacturer — try the next.
            } catch (e: SecurityException) {
                // Exists but not exported on this OS version.
            }
        }
        val details = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts("package", context.packageName, null),
        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(details)
        return false
    }
}
