package com.trungsmail.kiem_hiep

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.view.Display
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var sfx: Sfx? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        preferSixtyHz()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val s = Sfx()
        sfx = s
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kh/sfx")
            .setMethodCallHandler { call, result -> s.handle(call, result) }
        // Keep the screen on while fighting (1.13.0: a review said the
        // phone dimmed and slept during auto-fight, which stops the game).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kh/screen")
            .setMethodCallHandler { call, result ->
                if (call.method == "keepOn") {
                    val on = call.arguments as? Boolean ?: false
                    runOnUiThread {
                        if (on) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        }
                    }
                    result.success(null)
                } else if (call.method == "soc") {
                    // Đo độ mượt (1.31.1): the chip, to tell which phones
                    // lag. Not the GL renderer: that needs an extra EGL
                    // context, a known crash spot on PowerVR drivers.
                    val soc = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                        Build.SOC_MODEL.isNotBlank() && Build.SOC_MODEL != Build.UNKNOWN) {
                        "${Build.SOC_MANUFACTURER} ${Build.SOC_MODEL}"
                    } else {
                        "${Build.HARDWARE}/${Build.BOARD}"
                    }
                    result.success(soc)
                } else if (call.method == "dim") {
                    // Treo máy (1.32): this window only, no permission;
                    // the phone's brightness is back once it is off.
                    val on = call.arguments as? Boolean ?: false
                    runOnUiThread {
                        val attrs = window.attributes
                        attrs.screenBrightness = if (on) 0.01f
                            else WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
                        window.attributes = attrs
                    }
                    result.success(null)
                } else if (call.method == "sharedScreen") {
                    // Beside another app (split screen, floating
                    // window, PiP) with the screen on, the game is still
                    // seen even when Android calls it stopped.
                    val shared = Build.VERSION.SDK_INT >= Build.VERSION_CODES.N &&
                        (isInMultiWindowMode || isInPictureInPictureMode)
                    val pm = getSystemService(POWER_SERVICE) as? PowerManager
                    result.success(shared && (pm?.isInteractive ?: true))
                } else if (call.method == "openStore") {
                    // Bắt buộc cập nhật (1.16.2): the game's Play page, or
                    // the web one when the Play Store app is missing.
                    val id = packageName
                    val ok = try {
                        startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=$id")))
                        true
                    } catch (e: Exception) {
                        try {
                            startActivity(Intent(Intent.ACTION_VIEW,
                                Uri.parse("https://play.google.com/store/apps/details?id=$id")))
                            true
                        } catch (e2: Exception) {
                            false
                        }
                    }
                    result.success(ok)
                } else if (call.method == "openUrl") {
                    // Bảng tin (1.16.3): a notice's button, a store page or
                    // a web page. A market:// link falls back to the web.
                    val url = call.arguments as? String ?: ""
                    fun view(u: String): Boolean = try {
                        startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(u)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                        true
                    } catch (e: Exception) {
                        false
                    }
                    val ok = url.isNotEmpty() && (view(url) ||
                        (url.startsWith("market://") &&
                            view(url.replaceFirst("market://", "https://play.google.com/store/apps/"))))
                    result.success(ok)
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        sfx?.release()
        sfx = null
        super.onDestroy()
    }

    /**
     * The game steps at 60 per second. On 90/120 Hz screens (Xiaomi Pad 5,
     * many Redmi phones) drawing twice as many frames only heats the chip
     * until it slows down, and walking stutters (1.11.0). Ask for the 60 Hz
     * mode at the current resolution; phones without one keep their own.
     */
    private fun preferSixtyHz() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        try {
            @Suppress("DEPRECATION")
            val display: Display = (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) this.display else windowManager.defaultDisplay)
                ?: return
            val now = display.mode
            if (now.refreshRate <= 61f) return
            val sixty = display.supportedModes
                .filter {
                    it.physicalWidth == now.physicalWidth &&
                        it.physicalHeight == now.physicalHeight &&
                        it.refreshRate in 59f..61f
                }
                .firstOrNull() ?: return
            val attrs = window.attributes
            attrs.preferredDisplayModeId = sixty.modeId
            window.attributes = attrs
        } catch (e: Exception) {
            // Some vendors refuse; the default rate is fine then.
        }
    }
}
