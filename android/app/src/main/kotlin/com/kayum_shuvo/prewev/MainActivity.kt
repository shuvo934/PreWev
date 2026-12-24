package com.kayum_shuvo.prewev

import android.app.KeyguardManager
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/// PreWev's own small Android code (ধাপ F-b): the Dart side is
/// lib/reminders/device_settings.dart, channel "prewev/device".
class MainActivity : FlutterActivity() {
    /// true while the alarm screen is showing (set from Dart).
    private var alarmOnScreen = false
    private var bringBackTries = 0

    /// Opened while the phone is locked = an alarm opened us (a person
    /// cannot open the app over the lock screen). Wake the screen and show
    /// over the lock at once, before Flutter starts. If no alarm screen
    /// follows within a few seconds, Dart turns this off again.
    override fun onCreate(savedInstanceState: Bundle?) {
        if (isLocked()) showOverLock(true)
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        if (isLocked()) showOverLock(true)
        super.onNewIntent(intent)
    }

    private fun isLocked(): Boolean =
        getSystemService(KeyguardManager::class.java)?.isKeyguardLocked ?: false

    /// Xiaomi: unlocking with a fingerprint can push the alarm screen to the
    /// background while it still rings. Bring it back to the front (twice
    /// at most), like a phone alarm. Never when the alarm is over.
    override fun onStop() {
        super.onStop()
        if (alarmOnScreen && !isFinishing && bringBackTries < 2) {
            bringBackTries++
            Handler(Looper.getMainLooper()).postDelayed({
                if (alarmOnScreen && !isFinishing) {
                    try {
                        startActivity(
                            Intent(this, MainActivity::class.java)
                                .addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or Intent.FLAG_ACTIVITY_NEW_TASK)
                        )
                    } catch (e: Exception) {
                        // The phone did not allow it; the notification still opens it.
                    }
                }
            }, 400)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "prewev/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canUseFullScreen" -> {
                        if (Build.VERSION.SDK_INT >= 34) {
                            val manager = getSystemService(NotificationManager::class.java)
                            result.success(manager.canUseFullScreenIntent())
                        } else {
                            result.success(true)
                        }
                    }
                    "openNotificationSettings" -> {
                        openSettings(
                            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                        )
                        result.success(null)
                    }
                    "openFullScreenSettings" -> {
                        if (Build.VERSION.SDK_INT >= 34) {
                            openSettings(
                                Intent(
                                    Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT,
                                    Uri.parse("package:$packageName")
                                )
                            )
                        } else {
                            openSettings(appDetails())
                        }
                        result.success(null)
                    }
                    "showOverLock" -> {
                        showOverLock(call.arguments as? Boolean ?: false)
                        result.success(null)
                    }
                    "deviceInfo" -> {
                        result.success(
                            mapOf("manufacturer" to Build.MANUFACTURER.lowercase(), "sdk" to Build.VERSION.SDK_INT)
                        )
                    }
                    "batteryExempt" -> {
                        val power = getSystemService(PowerManager::class.java)
                        result.success(power.isIgnoringBatteryOptimizations(packageName))
                    }
                    "openBatterySettings" -> {
                        // Xiaomi keeps "Battery saver" on the app's own page.
                        if (isBrand("xiaomi", "redmi", "poco")) openSettings(appDetails())
                        else openSettings(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                        result.success(null)
                    }
                    "openAutostart" -> {
                        openFirst(
                            listOf(
                                ComponentName("com.miui.securitycenter", "com.miui.permcenter.autostart.AutoStartManagementActivity"),
                                ComponentName("com.coloros.safecenter", "com.coloros.safecenter.permission.startup.StartupAppListActivity"),
                                ComponentName("com.coloros.safecenter", "com.coloros.safecenter.startupapp.StartupAppListActivity"),
                                ComponentName("com.oplus.safecenter", "com.oplus.safecenter.permission.startup.StartupAppListActivity"),
                                ComponentName("com.vivo.permissionmanager", "com.vivo.permissionmanager.activity.BgStartUpManagerActivity"),
                                ComponentName("com.iqoo.secure", "com.iqoo.secure.ui.phoneoptimize.BgStartUpManager"),
                                ComponentName("com.huawei.systemmanager", "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity")
                            )
                        )
                        result.success(null)
                    }
                    "openOtherPermissions" -> {
                        // Xiaomi: "Show on Lock screen", "Display pop-up windows…".
                        try {
                            startActivity(
                                Intent("miui.intent.action.APP_PERM_EDITOR")
                                    .setClassName("com.miui.securitycenter", "com.miui.permcenter.permissions.PermissionsEditorActivity")
                                    .putExtra("extra_pkgname", packageName)
                                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            )
                        } catch (e: Exception) {
                            openSettings(appDetails())
                        }
                        result.success(null)
                    }
                    "closeApp" -> {
                        result.success(null)
                        finishAndRemoveTask()
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun isBrand(vararg names: String) = Build.MANUFACTURER.lowercase() in names

    /// The first of these phone-maker pages that exists; else the app info page.
    private fun openFirst(components: List<ComponentName>) {
        for (component in components) {
            try {
                startActivity(Intent().setComponent(component).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                return
            } catch (e: Exception) {
                // Not this phone: try the next one.
            }
        }
        openSettings(appDetails())
    }

    private fun appDetails() =
        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))

    /// Opens a settings page; if this phone does not have it, the app info page.
    private fun openSettings(intent: Intent) {
        try {
            startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        } catch (e: Exception) {
            startActivity(appDetails().addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }

    @Suppress("DEPRECATION")
    private fun showOverLock(on: Boolean) {
        alarmOnScreen = on
        if (on) bringBackTries = 0
        if (Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(on)
            setTurnScreenOn(on)
        } else {
            val flags = WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            if (on) window.addFlags(flags) else window.clearFlags(flags)
        }
        if (on) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        else window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }
}
