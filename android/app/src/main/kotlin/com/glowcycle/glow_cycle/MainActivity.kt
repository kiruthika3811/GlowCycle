package com.glowcycle.glow_cycle

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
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
import kotlin.math.roundToInt

class MainActivity : FlutterActivity(), SensorEventListener {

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

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingMediaResult: MethodChannel.Result? = null
    private var pendingCameraFile: File? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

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
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, stepStreamName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    stepEventSink = events
                    registerStepListener()
                }

                override fun onCancel(arguments: Any?) {
                    stepEventSink = null
                    sensorManager?.unregisterListener(this@MainActivity)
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

    private fun hasActivityRecognitionPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ContextCompat.checkSelfPermission(this, Manifest.permission.ACTIVITY_RECOGNITION) ==
                PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    private fun registerStepListener() {
        val sm = sensorManager ?: return
        if (!hasActivityRecognitionPermission()) return
        val sensor = stepCounterSensor ?: stepDetectorSensor ?: return
        sm.unregisterListener(this)
        sm.registerListener(this, sensor, SensorManager.SENSOR_DELAY_NORMAL)
    }

    override fun onSensorChanged(event: SensorEvent?) {
        val e = event ?: return
        val sink = stepEventSink ?: return
        if (e.sensor.type == Sensor.TYPE_STEP_COUNTER && e.values.isNotEmpty()) {
            sink.success(mapOf("type" to "counter", "total" to e.values[0].roundToInt()))
        } else if (e.sensor.type == Sensor.TYPE_STEP_DETECTOR && e.values.isNotEmpty()) {
            sink.success(mapOf("type" to "detector", "delta" to e.values[0].roundToInt()))
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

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
            if (granted) registerStepListener()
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
            val compressed = copyAndCompressUri(data.data!!)
            res.success(compressed)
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
            val compressed = compressFile(camFile)
            res.success(compressed)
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
        sensorManager?.unregisterListener(this)
        super.onDestroy()
    }
}
