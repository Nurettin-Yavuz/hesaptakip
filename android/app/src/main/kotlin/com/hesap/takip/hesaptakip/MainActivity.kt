package com.hesap.takip.hesaptakip

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val ICON_CHANNEL = "hesaptakip/app_icon"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ICON_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "setThemeIcon") {
                    val isDark = call.argument<Boolean>("isDark") ?: true
                    switchLauncherIcon(isDark)
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun switchLauncherIcon(isDark: Boolean) {
        val pm = packageManager
        val darkComponent = ComponentName(this, "$packageName.MainActivityDark")
        val lightComponent = ComponentName(this, "$packageName.MainActivityLight")

        val darkState = if (isDark) {
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED
        } else {
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED
        }
        val lightState = if (isDark) {
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED
        } else {
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED
        }

        if (pm.getComponentEnabledSetting(darkComponent) != darkState) {
            pm.setComponentEnabledSetting(darkComponent, darkState, PackageManager.DONT_KILL_APP)
        }
        if (pm.getComponentEnabledSetting(lightComponent) != lightState) {
            pm.setComponentEnabledSetting(lightComponent, lightState, PackageManager.DONT_KILL_APP)
        }
    }
}
