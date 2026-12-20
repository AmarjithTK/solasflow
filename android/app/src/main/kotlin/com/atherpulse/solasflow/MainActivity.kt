package com.atherpulse.solasflow

import android.app.PendingIntent
import android.app.PictureInPictureParams
import android.app.RemoteAction
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.graphics.drawable.Icon
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.util.Rational
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.util.UUID

class MainActivity : FlutterActivity() {
    private companion object {
        const val WIDGET_CHANNEL = "com.atherpulse.solasflow/widget"
        const val AUDIO_CHANNEL = "com.atherpulse.solasflow/audio"
        const val DESKTOP_CHANNEL = "com.atherpulse.solasflow/desktop"
        const val PIP_RESTORE_ACTION = "com.atherpulse.solasflow.action.RESTORE_FROM_PIP"
        const val PIP_ASPECT_WIDTH = 168
        const val PIP_ASPECT_HEIGHT = 72
        const val FLUTTER_PREFS = "FlutterSharedPreferences"
        const val ACTION_QUEUE_KEY = "native_widget_action_queue_v1"
    }

    private var widgetChannel: MethodChannel? = null
    private var desktopChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        window.decorView.setOnFocusChangeListener { _, hasFocus ->
            if (hasFocus) applyPendingBrightness()
        }
        widgetChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WIDGET_CHANNEL)
        widgetChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateWidgetState" -> {
                    val state = call.arguments as? Map<*, *>
                    if (state == null) {
                        result.error("invalid_state", "Widget state map is required", null)
                    } else {
                        updateWidgetState(state)
                        result.success(true)
                    }
                }
                "drainWidgetActions" -> result.success(readQueuedActions())
                "ackWidgetAction" -> {
                    val id = call.argument<String>("id")
                    if (id == null) {
                        result.error("missing_id", "Widget action id is required", null)
                    } else {
                        acknowledgeAction(id)
                        result.success(true)
                    }
                }
                else -> result.notImplemented()
            }
        }

        desktopChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            DESKTOP_CHANNEL
        )
        desktopChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "configure" -> result.success(false)
                "ultraSmallMode" -> {
                    val enabled = call.arguments as? Boolean
                    if (enabled == null) {
                        result.error(
                            "invalid_arguments",
                            "ultraSmallMode requires a boolean.",
                            null
                        )
                    } else {
                        val applied = if (enabled) {
                            enterUltraSmallPip()
                        } else {
                            requestRestoreFromPip()
                        }
                        result.success(applied)
                    }
                }
                "beginMove" -> result.success(null)
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUDIO_CHANNEL)
            .setMethodCallHandler { call, result ->
                try {
                    val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                    val max = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                    if (max <= 0) {
                        result.error("audio_max_zero", "Media max volume unavailable", null)
                        return@setMethodCallHandler
                    }
                    when (call.method) {
                        "getMediaVolumeRatio" -> {
                            val current = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
                            result.success(current.toDouble() / max.toDouble())
                        }
                        "setMediaVolumeRatio" -> {
                            val ratio = call.argument<Double>("ratio")?.coerceIn(0.0, 1.0)
                            if (ratio == null) {
                                result.error("missing_ratio", "ratio is required", null)
                            } else {
                                val target = (ratio * max).toInt().coerceIn(0, max)
                                audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, target, 0)
                                result.success(true)
                            }
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: SecurityException) {
                    result.error("audio_permission_denied", error.message, null)
                } catch (error: Exception) {
                    result.error("audio_failed", error.message, null)
                }
            }
    }


    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.action == PIP_RESTORE_ACTION) {
            intent.action = null
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                isInPictureInPictureMode
            ) {
                requestRestoreFromPip()
            }
        }
        widgetChannel?.invokeMethod("widgetActionsAvailable", null)
    }

    override fun onPictureInPictureModeChanged(
        isInPictureInPictureMode: Boolean,
        newConfig: Configuration
    ) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        val currentIntent = intent
        if (!isInPictureInPictureMode &&
            currentIntent?.action == PIP_RESTORE_ACTION
        ) {
            currentIntent.action = null
        }
        runOnUiThread {
            desktopChannel?.invokeMethod(
                "ultraSmallModeChanged",
                isInPictureInPictureMode
            )
        }
    }

    private fun enterUltraSmallPip(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        if (!packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)) {
            return false
        }
        if (isInPictureInPictureMode) return true
        return try {
            val builder = PictureInPictureParams.Builder()
                .setAspectRatio(Rational(PIP_ASPECT_WIDTH, PIP_ASPECT_HEIGHT))
                .setActions(listOf(buildPipRestoreAction()))
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                builder.setSeamlessResizeEnabled(true)
            }
            enterPictureInPictureMode(builder.build())
        } catch (error: Exception) {
            android.util.Log.w("SolasFlowPip", "Unable to enter PiP", error)
            false
        }
    }

    private fun buildPipRestoreAction(): RemoteAction {
        val intent = Intent(this, MainActivity::class.java).apply {
            action = PIP_RESTORE_ACTION
            addFlags(
                Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            )
        }
        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val icon = Icon.createWithResource(this, R.mipmap.ic_launcher_monochrome)
        val label = "Restore Solas Flow"
        return RemoteAction(icon, label, label, pendingIntent)
    }

    private fun requestRestoreFromPip(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return true
        if (!isInPictureInPictureMode) return true
        return try {
            // PiP has no public exit API; re-launching this singleTop activity
            // asks the system to bring its task back to full screen.
            val restoreIntent = Intent(this, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
            }
            startActivity(restoreIntent)
            false
        } catch (error: Exception) {
            android.util.Log.w("SolasFlowPip", "Unable to restore from PiP", error)
            false
        }
    }

    @Synchronized
    private fun readQueuedActions(): List<Map<String, String>> {
        val prefs = getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        val queue = parseQueue(prefs.getString(ACTION_QUEUE_KEY, null))
        return (0 until queue.length()).mapNotNull { index ->
            val item = queue.optJSONObject(index) ?: return@mapNotNull null
            val id = item.optString("id")
            val action = item.optString("action")
            if (id.isEmpty() || action.isEmpty()) null
            else mapOf(
                "id" to id,
                "action" to action,
                "receivedAtEpochMs" to item.optString("receivedAtEpochMs", "0")
            )
        }
    }

    @Synchronized
    private fun acknowledgeAction(id: String) {
        val prefs = getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        val queue = parseQueue(prefs.getString(ACTION_QUEUE_KEY, null))
        val remaining = JSONArray()
        for (index in 0 until queue.length()) {
            val item = queue.optJSONObject(index) ?: continue
            if (item.optString("id") != id) remaining.put(item)
        }
        prefs.edit().putString(ACTION_QUEUE_KEY, remaining.toString()).commit()
    }

    private fun parseQueue(raw: String?): JSONArray = try {
        if (raw.isNullOrBlank()) JSONArray() else JSONArray(raw)
    } catch (_: Exception) {
        JSONArray()
    }

    /**
     * Dims the window on the first focus gain after a widget launch.
     *
     * The dim level is a one-shot request from [WidgetActionReceiver]; it is
     * cleared immediately so only the widget-launched window is affected.
     * Flutter re-asserts or releases the same level when the fullscreen clock
     * opens or closes.
     */
    private fun applyPendingBrightness() {
        val prefs = getSharedPreferences("solasflow_native_launch", Context.MODE_PRIVATE)
        val level = prefs.getFloat(
            WidgetActionReceiver.PENDING_BRIGHTNESS_KEY, -1f
        )
        if (level <= 0f) return
        prefs.edit().remove(WidgetActionReceiver.PENDING_BRIGHTNESS_KEY).commit()
        val attributes = window.attributes
        attributes.screenBrightness = level.coerceIn(0.01f, 1f)
        window.attributes = attributes
        android.util.Log.i("SolasFlowWidget", "Launch brightness dimmed to $level")
    }

    private fun updateWidgetState(state: Map<*, *>) {
        val prefs = getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        prefs.edit()
            .putBoolean("flutter.widget_clock_on", state["clockOn"] as? Boolean ?: false)
            .putBoolean("flutter.widget_timer_speak", state["timerSpeakOn"] as? Boolean ?: true)
            .putBoolean("flutter.widget_stopwatch_speak", state["stopwatchSpeakOn"] as? Boolean ?: true)
            .putBoolean("flutter.widget_goals_on", state["goalReminderOn"] as? Boolean ?: false)
            .putBoolean("flutter.widget_speech_master", state["speechMasterOn"] as? Boolean ?: true)
            .putString("flutter.widget_timer_display", state["timerDisplay"]?.toString() ?: "00:00")
            .putString("flutter.widget_armed_action", state["armedAction"]?.toString() ?: "")
            .commit()
        TimerPresetsWidget.updateAllWidgets(applicationContext)
        SpeechControlsWidget.updateAllWidgets(applicationContext)
        LiveClockWidget.updateAllWidgets(applicationContext)
        FullscreenClockWidget.updateAllWidgets(applicationContext)
    }
}

class WidgetActionReceiver : android.content.BroadcastReceiver() {
    companion object {
        private const val SETTINGS_SNAPSHOT_KEY = "flutter.SettingsSnapshotV9"
        private const val DEFAULT_DIM_LEVEL = 0.08f
        const val PENDING_BRIGHTNESS_KEY = "pending_screen_brightness"
    }

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.getStringExtra("widget_action") ?: return
        val allowed = setOf(
            "open_app", "open_clock", "open_fullscreen_clock_direct",
            "toggle_speech_master", "open_fullscreen_clock",
            "start_1m", "start_2m", "start_3m", "start_5m", "start_7m",
            "start_10m", "start_12m", "start_15m", "start_20m", "start_25m",
            "start_30m", "start_35m", "start_45m", "start_60m", "start_90m"
        )
        if (action !in allowed) return
        // Dim before the app window exists so the immersive clock never flashes
        // at full brightness on launch.
        if (action == "open_fullscreen_clock_direct") {
            applyDimmedBrightness(context)
        }
        val prefs = context.getSharedPreferences(
            "FlutterSharedPreferences",
            Context.MODE_PRIVATE
        )
        val queueKey = "native_widget_action_queue_v1"
        val queue = try {
            JSONArray(prefs.getString(queueKey, null) ?: "[]")
        } catch (_: Exception) {
            JSONArray()
        }
        queue.put(
            JSONObject()
                .put("id", UUID.randomUUID().toString())
                .put("action", action)
                .put("receivedAtEpochMs", System.currentTimeMillis())
        )
        prefs.edit().putString(queueKey, queue.toString()).commit()
        context.startActivity(
            Intent(context, MainActivity::class.java).addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            )
        )
    }

    /**
     * Stores the user's saved fullscreen dim preference for this launch.
     *
     * The preference lives inside Flutter's settings snapshot JSON. It is only
     * stored when the user has dimming enabled, so the app otherwise keeps its
     * current screen brightness behaviour untouched.
     */
    private fun applyDimmedBrightness(context: Context) {
        val prefs = context.getSharedPreferences(
            "FlutterSharedPreferences",
            Context.MODE_PRIVATE
        )
        val snapshot = prefs.getString(SETTINGS_SNAPSHOT_KEY, null)
        val launchPrefs = context.getSharedPreferences(
            "solasflow_native_launch",
            Context.MODE_PRIVATE
        )
        var level: Float? = null
        if (!snapshot.isNullOrBlank()) {
            try {
                val json = JSONObject(snapshot)
                if (json.optBoolean("fullscreenDimBrightness", false)) {
                    level = json.optDouble(
                        "fullscreenDimBrightnessLevel",
                        DEFAULT_DIM_LEVEL.toDouble()
                    ).toFloat().coerceIn(0.01f, 1f)
                }
            } catch (error: Exception) {
                android.util.Log.w("SolasFlowWidget", "Dim preference read failed", error)
            }
        }
        if (level != null) {
            launchPrefs.edit().putFloat(PENDING_BRIGHTNESS_KEY, level).commit()
        } else {
            launchPrefs.edit().remove(PENDING_BRIGHTNESS_KEY).commit()
        }
    }
}
