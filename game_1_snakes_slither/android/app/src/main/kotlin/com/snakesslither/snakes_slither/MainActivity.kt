package com.snakesslither.snakes_slither

import android.content.ComponentCallbacks2
import android.os.Bundle
import android.os.SystemClock
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var flutterUiShown = false
    private var channel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        val splash = installSplashScreen()
        val shownAt = SystemClock.uptimeMillis()
        // Hold the system splash until Flutter draws Home (safety cap 4 s).
        splash.setKeepOnScreenCondition {
            !flutterUiShown && SystemClock.uptimeMillis() - shownAt < SPLASH_CAP_MS
        }
        splash.setOnExitAnimationListener { view ->
            SplashExit.play(view)
            // Dart runs before the activity exists, so the intro waits for the
            // splash to start fading instead of animating unseen behind it.
            channel?.invokeMethod("uiShown", null)
        }
        super.onCreate(savedInstanceState)
    }

    /**
     * Called each time the engine draws onto this activity's surface. Dart's
     * one-shot "firstFrame" call only comes once per process, so without this
     * a relaunch after Back (process and engine still alive) held the splash
     * for the full SPLASH_CAP_MS.
     */
    override fun onFlutterUiDisplayed() {
        super.onFlutterUiDisplayed()
        flutterUiShown = true
    }

    override fun getCachedEngineId(): String? = GameApp.ENGINE_ID

    override fun shouldDestroyEngineWithHost(): Boolean = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "snakes_slither/launch").also {
            it.setMethodCallHandler { call, result ->
                when (call.method) {
                    "firstFrame" -> {
                        flutterUiShown = true
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onTrimMemory(level: Int) {
        super.onTrimMemory(level)
        if (level >= ComponentCallbacks2.TRIM_MEMORY_RUNNING_LOW) {
            channel?.invokeMethod("memoryPressure", level)
        }
    }

    companion object {
        private const val SPLASH_CAP_MS = 4000L
    }
}
