package com.glowcycle.glow_cycle

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat

/**
 * Android Foreground Service (type: health) that tracks hardware steps 24/7
 * even when the screen is OFF, phone is locked, app is backgrounded, or offline.
 */
class StepTrackingService : Service(), SensorEventListener {

    companion object {
        const val ACTION_STEP_UPDATE = "com.glowcycle.glow_cycle.STEP_UPDATE"
        const val EXTRA_STEPS = "steps"
        const val EXTRA_ACTIVE_SECONDS = "active_seconds"
        const val EXTRA_DATE_KEY = "date_key"

        private const val CHANNEL_ID = "glow_step_service"
        private const val NOTIFICATION_ID = 4001

        @Volatile
        var isRunning: Boolean = false
            private set

        fun start(context: Context) {
            val appCtx = context.applicationContext
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
                ContextCompat.checkSelfPermission(
                    appCtx,
                    Manifest.permission.ACTIVITY_RECOGNITION
                ) != PackageManager.PERMISSION_GRANTED
            ) {
                return
            }
            val intent = Intent(appCtx, StepTrackingService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                appCtx.startForegroundService(intent)
            } else {
                appCtx.startService(intent)
            }
        }

        fun stop(context: Context) {
            val appCtx = context.applicationContext
            appCtx.stopService(Intent(appCtx, StepTrackingService::class.java))
        }
    }

    private var sensorManager: SensorManager? = null
    private var stepCounterSensor: Sensor? = null
    private var stepDetectorSensor: Sensor? = null
    private lateinit var dbHelper: StepDatabaseHelper

    private var lastNotificationSteps: Int = -1
    private var lastNotificationUpdateMs: Long = 0L

    override fun onCreate() {
        super.onCreate()
        dbHelper = StepDatabaseHelper.getInstance(this)
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        stepCounterSensor = sensorManager?.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        stepDetectorSensor = sensorManager?.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR)

        createNotificationChannel()
        val today = dbHelper.getTodayRecord()
        val notification = buildNotification(today.steps)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_HEALTH
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }

        isRunning = true
        registerSensors()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        registerSensors()
        val today = dbHelper.getTodayRecord()
        updateNotificationIfNeeded(today.steps, force = true)
        return START_STICKY
    }

    private fun registerSensors() {
        val sm = sensorManager ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.ACTIVITY_RECOGNITION
            ) != PackageManager.PERMISSION_GRANTED
        ) {
            return
        }
        val sensor = stepCounterSensor ?: stepDetectorSensor ?: return
        sm.unregisterListener(this)
        // Hardware step counter batches efficiently in the sensor hub without holding a WakeLock
        sm.registerListener(this, sensor, SensorManager.SENSOR_DELAY_NORMAL)
    }

    override fun onSensorChanged(event: SensorEvent?) {
        val e = event ?: return
        val record = when (e.sensor.type) {
            Sensor.TYPE_STEP_COUNTER -> {
                if (e.values.isEmpty()) return
                dbHelper.recordHardwareCounterReading(e.values[0].toInt())
            }
            Sensor.TYPE_STEP_DETECTOR -> {
                val delta = if (e.values.isNotEmpty()) e.values[0].toInt().coerceAtLeast(1) else 1
                dbHelper.recordDetectorSteps(delta)
            }
            else -> return
        }

        updateNotificationIfNeeded(record.steps, force = false)

        val broadcast = Intent(ACTION_STEP_UPDATE).apply {
            setPackage(packageName)
            putExtra(EXTRA_STEPS, record.steps)
            putExtra(EXTRA_ACTIVE_SECONDS, record.activeSeconds)
            putExtra(EXTRA_DATE_KEY, record.dateKey)
        }
        sendBroadcast(broadcast)
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val mgr = getSystemService(NotificationManager::class.java)
            val channel = NotificationChannel(
                CHANNEL_ID,
                "24/7 Step Tracking",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Keeps offline step counting active when screen is locked"
                setShowBadge(false)
            }
            mgr?.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(steps: Int): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val pendingIntent = PendingIntent.getActivity(this, 0, openIntent, piFlags)

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Glow Cycle • Step Tracker Active")
            .setContentText("$steps steps today (offline sensor tracking)")
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setContentIntent(pendingIntent)
            .build()
    }

    private fun updateNotificationIfNeeded(steps: Int, force: Boolean) {
        val now = System.currentTimeMillis()
        if (!force &&
            kotlin.math.abs(steps - lastNotificationSteps) < 20 &&
            (now - lastNotificationUpdateMs) < 30_000L
        ) {
            return
        }
        lastNotificationSteps = steps
        lastNotificationUpdateMs = now
        val mgr = getSystemService(NotificationManager::class.java)
        mgr?.notify(NOTIFICATION_ID, buildNotification(steps))
    }

    override fun onDestroy() {
        isRunning = false
        sensorManager?.unregisterListener(this)
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
