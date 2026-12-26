package io.github.nuson999.bogin

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Adds the daily reminder to the Flutter app; see lib/src/reminder.dart. */
class MainActivity : FlutterActivity() {
    private var asking: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bogin/reminder")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "allowed" -> result.success(Reminder.allowed(this))
                    "ask" -> ask(result)
                    "set" -> {
                        Reminder.save(this, call.argument<Int>("hour"), call.argument<Long>("from"))
                        result.success(null)
                    }
                    "openSettings" -> {
                        openNotificationSettings()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun ask(result: MethodChannel.Result) {
        if (asking != null || Reminder.allowed(this) || Build.VERSION.SDK_INT < 33) {
            result.success(Reminder.allowed(this))
            return
        }
        asking = result
        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), ASK)
    }

    override fun onRequestPermissionsResult(code: Int, names: Array<String>, granted: IntArray) {
        super.onRequestPermissionsResult(code, names, granted)
        if (code != ASK) return
        asking?.success(
            granted.firstOrNull() == PackageManager.PERMISSION_GRANTED && Reminder.allowed(this)
        )
        asking = null
    }

    private fun openNotificationSettings() {
        val intent = if (Build.VERSION.SDK_INT >= 26) {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                .setData(android.net.Uri.parse("package:$packageName"))
        }
        startActivity(intent)
    }

    override fun onResume() {
        super.onResume()
        Reminder.appOpen = true
        Reminder.clear(this)
    }

    override fun onPause() {
        Reminder.appOpen = false
        super.onPause()
    }

    private companion object {
        const val ASK = 1
    }
}
