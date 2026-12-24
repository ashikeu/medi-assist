package com.softechlimited.medi_assist_app

import android.content.Context
import android.media.AudioManager
import android.util.Log
import com.gdelataillade.alarm.alarm.AlarmService
import com.gdelataillade.alarm.services.AlarmRingingLiveData

/**
 * Keeps alarm-type reminders quiet while the phone itself is set to silent —
 * when the user has asked for that in Settings ([followsSilentMode]).
 *
 * The `alarm` plugin plays on the alarm stream, which Android deliberately
 * lets through silent mode. By default that is what the app wants: a medicine
 * reminder rings regardless. A user who would rather the phone's silent
 * switch silence reminders too turns the setting on, and this gate enforces it.
 *
 * The decision has to be made at ring time and with no Flutter engine running,
 * because the app being closed is the normal case. The plugin offers no hook
 * before it starts ringing, so this listens to the one signal it does publish
 * natively: [AlarmRingingLiveData] goes `true` from inside
 * `AlarmService.onStartCommand` (every alarm this app sets uses
 * `androidFullScreenIntent = true`, which is what makes the plugin publish
 * it). `postValue` delivers on the main looper *after* `onStartCommand`
 * returns, so by then [AlarmService.ringingAlarmIds] is populated, and the
 * plugin's 3-second fade-in means nothing audible has played yet.
 *
 * Stopping goes through the same path as the notification's Stop button, so
 * the daily repeat is repaired the same way: [DailyAlarmRearmReceiver]'s sweep
 * re-arms tomorrow's firing a couple of minutes later.
 *
 * Anything other than [AudioManager.RINGER_MODE_NORMAL] counts as silent:
 * both silent and vibrate mode suppress the alarm while the setting is on.
 */
object SilentModeGate {
    private const val TAG = "SilentModeGate"

    private var installed = false

    /** Call once, from [MediAssistApplication.onCreate] (main thread). */
    fun install(context: Context) {
        if (installed) return
        installed = true

        val appContext = context.applicationContext
        AlarmRingingLiveData.instance.observeForever { ringing ->
            if (ringing != true) return@observeForever
            if (!shouldSilence(appContext)) return@observeForever

            val service = AlarmService.instance ?: return@observeForever
            val ids = AlarmService.ringingAlarmIds.toList()
            for (id in ids) {
                Log.d(TAG, "Phone is on silent — suppressing alarm $id")
                service.handleStopAlarmCommand(id)
            }
        }
    }

    private const val PREFS = "mediassist_silent_mode"
    private const val KEY_FOLLOW = "follow_silent_mode"

    /**
     * The user's choice from Settings, mirrored here from Dart because this
     * gate runs with no Flutter engine. Off by default: alarms ring through
     * silent mode unless the user asked otherwise.
     */
    fun followsSilentMode(context: Context): Boolean =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getBoolean(KEY_FOLLOW, false)

    fun setFollowsSilentMode(context: Context, value: Boolean) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit().putBoolean(KEY_FOLLOW, value).apply()
    }

    /** Whether an alarm starting right now should be stopped. */
    fun shouldSilence(context: Context): Boolean =
        followsSilentMode(context) && isSilent(context)

    /** Whether the phone's ringer is set to silent or vibrate. */
    fun isSilent(context: Context): Boolean {
        val audio = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            ?: return false
        return audio.ringerMode != AudioManager.RINGER_MODE_NORMAL
    }
}
