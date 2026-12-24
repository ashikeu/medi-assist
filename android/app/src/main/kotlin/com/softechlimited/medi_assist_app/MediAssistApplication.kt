package com.softechlimited.medi_assist_app

import io.flutter.app.FlutterApplication

/**
 * Exists so [SilentModeGate] is installed in every process start — including
 * the cold start an alarm broadcast causes while the app is closed, which
 * never creates an Activity.
 */
class MediAssistApplication : FlutterApplication() {
    override fun onCreate() {
        super.onCreate()
        SilentModeGate.install(this)
    }
}
