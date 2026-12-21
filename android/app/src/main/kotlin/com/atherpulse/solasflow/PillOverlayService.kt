package com.atherpulse.solasflow

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import org.json.JSONObject
import java.util.Date
import java.util.Locale
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.roundToInt

class PillOverlayService : Service() {
    companion object {
        const val ACTION_SHOW = "com.atherpulse.solasflow.action.SHOW_PILL"
        const val ACTION_HIDE = "com.atherpulse.solasflow.action.HIDE_PILL"
        const val EXTRA_MODE = "pill_mode"
        private const val CHANNEL_ID = "solasflow_pill_overlay"
        private const val NOTIFICATION_ID = 4102
        private const val PREFS_NAME = "FlutterSharedPreferences"
        private const val TIMER_KEY = "flutter.TimerRuntimeV1"
        private const val STOPWATCH_KEY = "flutter.StopwatchRuntimeV1"

        @Volatile
        var isRunning: Boolean = false
            private set

        fun show(context: Context, mode: String): Boolean {
            val intent = Intent(context, PillOverlayService::class.java).apply {
                action = ACTION_SHOW
                putExtra(EXTRA_MODE, mode)
            }
            return try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
                true
            } catch (error: Exception) {
                android.util.Log.w("SolasFlowPill", "Unable to start pill", error)
                false
            }
        }

        fun hide(context: Context) {
            try {
                context.stopService(Intent(context, PillOverlayService::class.java))
            } catch (_: Exception) {}
        }
    }

    private var windowManager: WindowManager? = null
    private var overlayView: View? = null
    private var valueView: TextView? = null
    private var mode: String = "clock"
    private val handler = Handler(Looper.getMainLooper())
    private var ticker: Runnable? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_HIDE -> {
                hideOverlay()
                stopForegroundCompat()
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_SHOW -> {
                mode = intent.getStringExtra(EXTRA_MODE) ?: "clock"
                startForegroundCompat()
                showOverlay()
                if (overlayView != null) {
                    isRunning = true
                }
            }
            else -> {
                stopSelf()
                return START_NOT_STICKY
            }
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        isRunning = false
        hideOverlay()
        super.onDestroy()
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        hideOverlay()
        stopForegroundCompat()
        stopSelf()
        super.onTaskRemoved(rootIntent)
    }

    private fun startForegroundCompat() {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                getString(R.string.pill_channel_name),
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = getString(R.string.pill_channel_description)
                setShowBadge(false)
                setSound(null, null)
            }
            manager.createNotificationChannel(channel)
        }
        val restoreIntent = restoreIntent()
        val pendingIntent = PendingIntent.getActivity(
            this,
            1,
            restoreIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val notification = builder
            .setSmallIcon(R.mipmap.ic_launcher_monochrome)
            .setContentTitle(getString(R.string.app_name))
            .setContentText(getString(R.string.pill_notification_text))
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .build()
        startForeground(NOTIFICATION_ID, notification)
    }

    private fun stopForegroundCompat() {
        stopForeground(STOP_FOREGROUND_REMOVE)
    }

    private fun restoreIntent(): Intent {
        return Intent(this, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            )
        }
    }

    private fun dp(value: Int): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            resources.displayMetrics
        ).roundToInt()
    }

    private fun showOverlay() {
        if (overlayView != null) {
            updateValue()
            return
        }
        val wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        windowManager = wm
        val metrics = resources.displayMetrics
        val pillWidth = dp(120)
        val pillHeight = dp(40)
        val view = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(14), 0, dp(12), 0)
            background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = dp(20).toFloat()
                setColor(Color.parseColor("#0E0E10"))
                setStroke(dp(1), Color.parseColor("#34343A"))
            }
            elevation = dp(6).toFloat()
        }
        val value = TextView(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                0,
                LinearLayout.LayoutParams.WRAP_CONTENT,
                1f
            )
            setTextColor(Color.parseColor("#E6E6EA"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            typeface = Typeface.create("sans-serif", Typeface.BOLD)
            fontFeatureSettings = "tnum"
            includeFontPadding = false
            maxLines = 1
            gravity = Gravity.CENTER
        }
        val expand = ImageView(this).apply {
            layoutParams = LinearLayout.LayoutParams(dp(15), dp(15)).apply {
                marginStart = dp(6)
            }
            setImageResource(R.drawable.ic_pill_expand)
            contentDescription = getString(R.string.pill_restore_content_description)
        }
        view.addView(value)
        view.addView(expand)
        valueView = value

        val params = WindowManager.LayoutParams(
            pillWidth,
            pillHeight,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_PHONE
            },
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = max(0, metrics.widthPixels - pillWidth - dp(16))
            y = dp(96)
        }
        attachDrag(view, params, wm)
        try {
            wm.addView(view, params)
        } catch (error: Exception) {
            android.util.Log.w("SolasFlowPill", "Unable to add overlay", error)
            valueView = null
            hideOverlay()
            stopForegroundCompat()
            stopSelf()
            return
        }
        overlayView = view
        val runnable = object : Runnable {
            override fun run() {
                if (overlayView == null) return
                updateValue()
                handler.postDelayed(this, 1000L)
            }
        }
        ticker = runnable
        updateValue()
        handler.postDelayed(runnable, 1000L)
    }

    private fun attachDrag(
        view: View,
        params: WindowManager.LayoutParams,
        wm: WindowManager
    ) {
        val touchSlop = dp(8)
        var downRawX = 0f
        var downRawY = 0f
        var startX = 0
        var startY = 0
        var dragging = false
        view.setOnTouchListener { _, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    downRawX = event.rawX
                    downRawY = event.rawY
                    startX = params.x
                    startY = params.y
                    dragging = false
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = event.rawX - downRawX
                    val dy = event.rawY - downRawY
                    if (!dragging && (abs(dx) > touchSlop || abs(dy) > touchSlop)) {
                        dragging = true
                    }
                    if (dragging) {
                        val metrics = resources.displayMetrics
                        val maxX = max(0, metrics.widthPixels - params.width)
                        val maxY = max(0, metrics.heightPixels - params.height)
                        params.x = (startX + dx.toInt()).coerceIn(0, maxX)
                        params.y = (startY + dy.toInt()).coerceIn(0, maxY)
                        try {
                            wm.updateViewLayout(view, params)
                        } catch (_: Exception) {}
                    }
                    true
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    if (!dragging && event.actionMasked == MotionEvent.ACTION_UP) {
                        restoreApp()
                    }
                    true
                }
                else -> true
            }
        }
    }

    private fun restoreApp() {
        try {
            startActivity(restoreIntent())
        } catch (error: Exception) {
            android.util.Log.w("SolasFlowPill", "Unable to restore app", error)
        }
    }

    private fun updateValue() {
        val text = when (mode) {
            "timer" -> formatTimer()
            "stopwatch" -> formatStopwatch()
            else -> java.text.DateFormat.getTimeInstance(
                java.text.DateFormat.SHORT,
                Locale.getDefault()
            ).format(Date())
        }
        valueView?.text = text
    }

    private fun formatTimer(): String {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(TIMER_KEY, null) ?: return "00:00"
        var totalSeconds = 0
        try {
            val json = JSONObject(raw)
            val status = json.optString("status", "idle")
            val duration = json.optInt("durationSeconds", 0)
            if (duration <= 0) return "00:00"
            if (status == "running") {
                val endAt = json.optLong("endAtEpochMs", 0L)
                if (endAt > 0) {
                    val remainingMs = max(0L, endAt - System.currentTimeMillis())
                    totalSeconds = ((remainingMs + 999L) / 1000L).toInt()
                } else {
                    totalSeconds = json.optInt("remainingSeconds", 0)
                }
            } else if (status == "paused" || status == "finished") {
                totalSeconds = json.optInt("remainingSeconds", 0)
            }
        } catch (_: Exception) {
            return "00:00"
        }
        val mins = totalSeconds / 60
        val secs = totalSeconds % 60
        return "%02d:%02d".format(Locale.US, mins, secs)
    }

    private fun formatStopwatch(): String {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(STOPWATCH_KEY, null) ?: return "00:00"
        var elapsedMs = 0L
        try {
            val json = JSONObject(raw)
            val running = json.optBoolean("isRunning", false)
            val accumulated = json.optLong("accumulatedMs", 0L)
            val startedAt = json.optLong("startedAtEpochMs", 0L)
            elapsedMs = if (running && startedAt > 0) {
                accumulated + max(0L, System.currentTimeMillis() - startedAt)
            } else {
                accumulated
            }
        } catch (_: Exception) {
            return "00:00"
        }
        val totalSeconds = elapsedMs / 1000L
        val hours = totalSeconds / 3600L
        val minutes = (totalSeconds % 3600L) / 60L
        val seconds = totalSeconds % 60L
        return if (hours > 0) {
            "%02d:%02d:%02d".format(Locale.US, hours, minutes, seconds)
        } else {
            "%02d:%02d".format(Locale.US, minutes, seconds)
        }
    }

    private fun hideOverlay() {
        ticker?.let { handler.removeCallbacks(it) }
        ticker = null
        overlayView?.let { view ->
            try {
                windowManager?.removeView(view)
            } catch (_: Exception) {}
        }
        overlayView = null
        valueView = null
        windowManager = null
    }
}
