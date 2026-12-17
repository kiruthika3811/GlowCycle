package com.glowcycle.glow_cycle

import android.Manifest
import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.hardware.Sensor
import android.hardware.SensorManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.MediaStore
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import kotlin.math.max

class MainActivity : FlutterActivity() {

    private val sensorChannelName = "com.glowcycle.glow_cycle/sensors"
    private val stepStreamName = "com.glowcycle.glow_cycle/step_stream"
    private val mediaChannelName = "com.glowcycle.glow_cycle/media"

    private val reqActivityPerm = 2001
    private val reqCameraPerm = 2002
    private val reqPickGallery = 3001
    private val reqCaptureCamera = 3002

    private var sensorManager: SensorManager? = null
    private var stepCounterSensor: Sensor? = null
    private var stepDetectorSensor: Sensor? = null
    private var stepEventSink: EventChannel.EventSink? = null
    private var stepBroadcastReceiver: BroadcastReceiver? = null

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingMediaResult: MethodChannel.Result? = null
    private var pendingCameraFile: File? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val dbHelper = StepDatabaseHelper.getInstance(this)
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        stepCounterSensor = sensorManager?.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        stepDetectorSensor = sensorManager?.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, sensorChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isStepSensorAvailable" -> {
                        result.success(stepCounterSensor != null || stepDetectorSensor != null)
                    }
                    "sensorType" -> {
                        val t = when {
                            stepCounterSensor != null -> "counter"
                            stepDetectorSensor != null -> "detector"
                            else -> "none"
                        }
                        result.success(t)
                    }
                    "hasActivityPermission" -> {
                        result.success(hasActivityRecognitionPermission())
                    }
                    "requestActivityPermission" -> {
                        if (hasActivityRecognitionPermission()) {
                            if (dbHelper.isBackgroundTrackingEnabled() && hasStepSensor()) {
                                StepTrackingService.start(this)
                            }
                            result.success(true)
                        } else {
                            pendingPermissionResult = result
                            val perms = mutableListOf<String>()
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                                perms.add(Manifest.permission.ACTIVITY_RECOGNITION)
                            }
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                                ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS)
                                != PackageManager.PERMISSION_GRANTED
                            ) {
                                perms.add(Manifest.permission.POST_NOTIFICATIONS)
                            }
                            if (perms.isEmpty()) {
                                pendingPermissionResult = null
                                result.success(true)
                            } else {
                                ActivityCompat.requestPermissions(this, perms.toTypedArray(), reqActivityPerm)
                            }
                        }
                    }
                    "startBackgroundTracking" -> {
                        dbHelper.setBackgroundTrackingEnabled(true)
                        if (hasStepSensor() && hasActivityRecognitionPermission()) {
                            StepTrackingService.start(this)
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    }
                    "stopBackgroundTracking" -> {
                        dbHelper.setBackgroundTrackingEnabled(false)
                        StepTrackingService.stop(this)
                        result.success(true)
                    }
                    "isBackgroundTrackingRunning" -> {
                        result.success(StepTrackingService.isRunning)
                    }
                    "isBatteryOptimizationIgnored" -> {
                        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager
                        val ignored = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            pm?.isIgnoringBatteryOptimizations(packageName) ?: true
                        } else {
                            true
                        }
                        result.success(ignored)
                    }
                    "openBatteryOptimizationSettings" -> {
                        try {
                            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                            } else {
                                Intent(Settings.ACTION_SETTINGS)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    "isOnline" -> {
                        result.success(checkNetworkAvailable())
                    }
                    "setActiveUserId" -> {
                        val uid = call.argument<String>("userId") ?: "guest"
                        dbHelper.setActiveUserId(uid)
                        result.success(true)
                    }
                    "getTodaySteps" -> {
                        val uid = call.argument<String>("userId") ?: dbHelper.getActiveUserId()
                        val rec = dbHelper.getTodayRecord(uid)
                        result.success(
                            mapOf(
                                "dateKey" to rec.dateKey,
                                "steps" to rec.steps,
                                "activeSeconds" to rec.activeSeconds,
                                "syncStatus" to rec.syncStatus
                            )
                        )
                    }
                    "getStepHistory" -> {
                        val uid = call.argument<String>("userId") ?: dbHelper.getActiveUserId()
                        val days = call.argument<Int>("days") ?: 30
                        val rows = dbHelper.getHistory(uid, days).map { rec ->
                            mapOf(
                                "dateKey" to rec.dateKey,
                                "steps" to rec.steps,
                                "activeSeconds" to rec.activeSeconds,
                                "syncStatus" to rec.syncStatus,
                                "updatedAt" to rec.updatedAt
                            )
                        }
                        result.success(rows)
                    }
                    "getUnsyncedSteps" -> {
                        val uid = call.argument<String>("userId") ?: dbHelper.getActiveUserId()
                        val rows = dbHelper.getUnsyncedRecords(uid).map { rec ->
                            mapOf(
                                "dateKey" to rec.dateKey,
                                "steps" to rec.steps,
                                "activeSeconds" to rec.activeSeconds,
                                "updatedAt" to rec.updatedAt
                            )
                        }
                        result.success(rows)
                    }
                    "markStepsSynced" -> {
                        val uid = call.argument<String>("userId") ?: dbHelper.getActiveUserId()
                        val keys = call.argument<List<String>>("dateKeys") ?: emptyList()
                        dbHelper.markSynced(uid, keys)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, stepStreamName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    stepEventSink = events
                    registerStepBroadcastReceiver()
                    if (dbHelper.isBackgroundTrackingEnabled() &&
                        hasStepSensor() &&
                        hasActivityRecognitionPermission()
                    ) {
                        StepTrackingService.start(this@MainActivity)
                    }
                }

                override fun onCancel(arguments: Any?) {
                    stepEventSink = null
                    unregisterStepBroadcastReceiver()
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, mediaChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickImage" -> {
                        if (pendingMediaResult != null) {
                            result.error("BUSY", "Another image picker operation is active", null)
                            return@setMethodCallHandler
                        }
                        val source = call.argument<String>("source") ?: "gallery"
                        pendingMediaResult = result
                        if (source == "camera") {
                            startCameraFlow()
                        } else {
                            startGalleryFlow()
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasStepSensor(): Boolean =
        stepCounterSensor != null || stepDetectorSensor != null

    private fun hasActivityRecognitionPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ContextCompat.checkSelfPermission(this, Manifest.permission.ACTIVITY_RECOGNITION) ==
                PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    private fun checkNetworkAvailable(): Boolean {
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val net = cm.activeNetwork ?: return false
            val caps = cm.getNetworkCapabilities(net) ?: return false
            return caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
        }
        @Suppress("DEPRECATION")
        return cm.activeNetworkInfo?.isConnected == true
    }

    private fun registerStepBroadcastReceiver() {
        if (stepBroadcastReceiver != null) return
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                if (intent?.action != StepTrackingService.ACTION_STEP_UPDATE) return
                val steps = intent.getIntExtra(StepTrackingService.EXTRA_STEPS, 0)
                val sec = intent.getIntExtra(StepTrackingService.EXTRA_ACTIVE_SECONDS, 0)
                val dk = intent.getStringExtra(StepTrackingService.EXTRA_DATE_KEY)
                    ?: StepDatabaseHelper.todayDateKey()
                stepEventSink?.success(
                    mapOf(
                        "type" to "sqlite_sync",
                        "dateKey" to dk,
                        "steps" to steps,
                        "activeSeconds" to sec
                    )
                )
            }
        }
        stepBroadcastReceiver = receiver
        val filter = IntentFilter(StepTrackingService.ACTION_STEP_UPDATE)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(receiver, filter)
        }
    }

    private fun unregisterStepBroadcastReceiver() {
        val r = stepBroadcastReceiver ?: return
        stepBroadcastReceiver = null
        try {
            unregisterReceiver(r)
        } catch (_: Exception) {}
    }

    private fun startGalleryFlow() {
        try {
            val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
                type = "image/*"
                addCategory(Intent.CATEGORY_OPENABLE)
            }
            startActivityForResult(Intent.createChooser(intent, "Select Food Photo"), reqPickGallery)
        } catch (e: Exception) {
            pendingMediaResult?.error("GALLERY_ERR", e.message, null)
            pendingMediaResult = null
        }
    }

    private fun startCameraFlow() {
        val hasCam = ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) ==
            PackageManager.PERMISSION_GRANTED
        if (!hasCam) {
            ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.CAMERA), reqCameraPerm)
            return
        }
        launchCameraIntent()
    }

    private fun launchCameraIntent() {
        try {
            val file = File(cacheDir, "food_cam_${System.currentTimeMillis()}.jpg")
            pendingCameraFile = file
            val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
            val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
                putExtra(MediaStore.EXTRA_OUTPUT, uri)
                addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivityForResult(intent, reqCaptureCamera)
        } catch (e: Exception) {
            pendingMediaResult?.error("CAMERA_ERR", e.message, null)
            pendingMediaResult = null
            pendingCameraFile = null
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == reqActivityPerm) {
            val granted = hasActivityRecognitionPermission()
            if (granted && hasStepSensor() && StepDatabaseHelper.getInstance(this).isBackgroundTrackingEnabled()) {
                StepTrackingService.start(this)
            }
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        } else if (requestCode == reqCameraPerm) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            if (granted) {
                launchCameraIntent()
            } else {
                pendingMediaResult?.error("PERMISSION_DENIED", "Camera permission denied", null)
                pendingMediaResult = null
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == reqPickGallery) {
            val res = pendingMediaResult
            pendingMediaResult = null
            if (res == null) return
            if (resultCode != Activity.RESULT_OK || data?.data == null) {
                res.success(null)
                return
            }
            res.success(copyAndCompressUri(data.data!!))
        } else if (requestCode == reqCaptureCamera) {
            val res = pendingMediaResult
            val camFile = pendingCameraFile
            pendingMediaResult = null
            pendingCameraFile = null
            if (res == null) return
            if (resultCode != Activity.RESULT_OK || camFile == null || !camFile.exists()) {
                res.success(null)
                return
            }
            res.success(compressFile(camFile))
        }
    }

    private fun copyAndCompressUri(uri: Uri): String? {
        return try {
            val input = contentResolver.openInputStream(uri) ?: return null
            val rawBytes = input.use { it.readBytes() }
            decodeResizeAndSave(rawBytes)
        } catch (e: Exception) {
            null
        }
    }

    private fun compressFile(file: File): String? {
        return try {
            val rawBytes = file.readBytes()
            val out = decodeResizeAndSave(rawBytes)
            file.delete()
            out
        } catch (e: Exception) {
            file.absolutePath
        }
    }

    private fun decodeResizeAndSave(bytes: ByteArray): String? {
        val opts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, opts)
        val maxDim = max(opts.outWidth, opts.outHeight)
        var sample = 1
        while (maxDim / sample > 1024) {
            sample *= 2
        }
        val decodeOpts = BitmapFactory.Options().apply { inSampleSize = sample }
        val bmp = BitmapFactory.decodeByteArray(bytes, 0, bytes.size, decodeOpts) ?: return null
        val outFile = File(cacheDir, "food_scan_${System.currentTimeMillis()}.jpg")
        FileOutputStream(outFile).use { fos ->
            bmp.compress(Bitmap.CompressFormat.JPEG, 85, fos)
        }
        bmp.recycle()
        return outFile.absolutePath
    }

    override fun onDestroy() {
        unregisterStepBroadcastReceiver()
        super.onDestroy()
    }
}
