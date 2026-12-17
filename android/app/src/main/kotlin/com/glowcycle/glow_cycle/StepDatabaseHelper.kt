package com.glowcycle.glow_cycle

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

data class DailyStepRecord(
    val userId: String,
    val dateKey: String,
    val steps: Int,
    val activeSeconds: Int,
    val syncStatus: Int,
    val updatedAt: Long
)

/**
 * Native SQLite database for 24/7 offline step tracking.
 * Persists daily step counts, active walking duration, hardware baseline state,
 * and cloud sync flags even when Flutter/Dart is not running.
 */
class StepDatabaseHelper private constructor(context: Context) :
    SQLiteOpenHelper(context.applicationContext, DATABASE_NAME, null, DATABASE_VERSION) {

    companion object {
        private const val DATABASE_NAME = "glow_cycle_steps.db"
        private const val DATABASE_VERSION = 1

        private const val TABLE_DAILY = "daily_steps"
        private const val TABLE_STATE = "sensor_state"

        @Volatile
        private var instance: StepDatabaseHelper? = null

        fun getInstance(context: Context): StepDatabaseHelper {
            return instance ?: synchronized(this) {
                instance ?: StepDatabaseHelper(context).also { instance = it }
            }
        }

        fun todayDateKey(): String {
            return SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        }
    }

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS $TABLE_DAILY (
                user_id TEXT NOT NULL,
                date_key TEXT NOT NULL,
                steps INTEGER NOT NULL DEFAULT 0,
                active_seconds INTEGER NOT NULL DEFAULT 0,
                sync_status INTEGER NOT NULL DEFAULT 0,
                updated_at INTEGER NOT NULL,
                PRIMARY KEY (user_id, date_key)
            )
            """.trimIndent()
        )
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS $TABLE_STATE (
                state_key TEXT PRIMARY KEY,
                state_value TEXT NOT NULL
            )
            """.trimIndent()
        )
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {}

    @Synchronized
    private fun getState(key: String): String? {
        val db = readableDatabase
        db.rawQuery(
            "SELECT state_value FROM $TABLE_STATE WHERE state_key = ?",
            arrayOf(key)
        ).use { c ->
            if (c.moveToFirst()) return c.getString(0)
        }
        return null
    }

    @Synchronized
    private fun setState(key: String, value: String) {
        val db = writableDatabase
        val cv = ContentValues().apply {
            put("state_key", key)
            put("state_value", value)
        }
        db.insertWithOnConflict(TABLE_STATE, null, cv, SQLiteDatabase.CONFLICT_REPLACE)
    }

    @Synchronized
    private fun removeState(key: String) {
        writableDatabase.delete(TABLE_STATE, "state_key = ?", arrayOf(key))
    }

    @Synchronized
    fun getActiveUserId(): String = getState("active_user_id") ?: "guest"

    @Synchronized
    fun setActiveUserId(uid: String) {
        setState("active_user_id", uid)
    }

    @Synchronized
    fun isBackgroundTrackingEnabled(): Boolean =
        getState("bg_tracking_enabled") != "false"

    @Synchronized
    fun setBackgroundTrackingEnabled(enabled: Boolean) {
        setState("bg_tracking_enabled", if (enabled) "true" else "false")
    }

    @Synchronized
    fun clearCounterBaselineOnBoot() {
        removeState("last_raw_counter")
    }

    /**
     * Records a hardware TYPE_STEP_COUNTER reading into SQLite.
     * Prevents double-counting, handles midnight rollover cleanly,
     * and recovers cleanly across device restarts.
     */
    @Synchronized
    fun recordHardwareCounterReading(rawTotal: Int): DailyStepRecord {
        val uid = getActiveUserId()
        val today = todayDateKey()
        val lastDate = getState("last_counter_date")
        val lastRaw = getState("last_raw_counter")?.toIntOrNull()

        var delta = 0
        if (lastDate != null && lastDate != today) {
            // Midnight rollover: keep yesterday's historical row untouched, start today's baseline
            if (lastRaw != null && rawTotal >= lastRaw) {
                delta = rawTotal - lastRaw
            } else if (lastRaw == null) {
                delta = 0
            } else {
                delta = rawTotal
            }
        } else if (lastRaw == null) {
            // First baseline in this boot/install session
            delta = 0
        } else if (rawTotal >= lastRaw) {
            delta = rawTotal - lastRaw
        } else {
            // Device rebooted: hardware cumulative sensor reset to 0
            delta = rawTotal
        }

        setState("last_counter_date", today)
        setState("last_raw_counter", rawTotal.toString())

        return applyStepDelta(uid, today, delta.coerceAtLeast(0))
    }

    /**
     * Records discrete step detections (TYPE_STEP_DETECTOR fallback).
     */
    @Synchronized
    fun recordDetectorSteps(delta: Int): DailyStepRecord {
        val uid = getActiveUserId()
        val today = todayDateKey()
        setState("last_counter_date", today)
        return applyStepDelta(uid, today, delta.coerceAtLeast(0))
    }

    @Synchronized
    private fun applyStepDelta(uid: String, dateKey: String, delta: Int): DailyStepRecord {
        val current = getDailyRecord(uid, dateKey)
        val nowMs = System.currentTimeMillis()
        if (delta <= 0) {
            return current ?: DailyStepRecord(uid, dateKey, 0, 0, 0, nowMs)
        }

        val prevSteps = current?.steps ?: 0
        val prevSec = current?.activeSeconds ?: 0

        val lastStepTs = getState("last_step_ts")?.toLongOrNull()
        val addSec = if (lastStepTs != null) {
            val gapSec = ((nowMs - lastStepTs) / 1000L).toInt()
            if (gapSec in 1..90) gapSec else ((delta * 0.6).toInt().coerceAtLeast(1))
        } else {
            (delta * 0.6).toInt().coerceAtLeast(1)
        }
        setState("last_step_ts", nowMs.toString())

        val newSteps = prevSteps + delta
        val newSec = prevSec + addSec

        val cv = ContentValues().apply {
            put("user_id", uid)
            put("date_key", dateKey)
            put("steps", newSteps)
            put("active_seconds", newSec)
            put("sync_status", 0)
            put("updated_at", nowMs)
        }
        writableDatabase.insertWithOnConflict(
            TABLE_DAILY,
            null,
            cv,
            SQLiteDatabase.CONFLICT_REPLACE
        )
        return DailyStepRecord(uid, dateKey, newSteps, newSec, 0, nowMs)
    }

    @Synchronized
    fun getDailyRecord(uid: String, dateKey: String): DailyStepRecord? {
        readableDatabase.rawQuery(
            "SELECT steps, active_seconds, sync_status, updated_at FROM $TABLE_DAILY WHERE user_id = ? AND date_key = ?",
            arrayOf(uid, dateKey)
        ).use { c ->
            if (c.moveToFirst()) {
                return DailyStepRecord(
                    userId = uid,
                    dateKey = dateKey,
                    steps = c.getInt(0),
                    activeSeconds = c.getInt(1),
                    syncStatus = c.getInt(2),
                    updatedAt = c.getLong(3)
                )
            }
        }
        return null
    }

    @Synchronized
    fun getTodayRecord(uid: String = getActiveUserId()): DailyStepRecord {
        val today = todayDateKey()
        return getDailyRecord(uid, today)
            ?: DailyStepRecord(uid, today, 0, 0, 1, System.currentTimeMillis())
    }

    @Synchronized
    fun getHistory(uid: String, days: Int): List<DailyStepRecord> {
        val fmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        val cal = Calendar.getInstance()
        cal.add(Calendar.DAY_OF_YEAR, -(days - 1))
        val minDate = fmt.format(cal.time)

        val list = mutableListOf<DailyStepRecord>()
        readableDatabase.rawQuery(
            "SELECT date_key, steps, active_seconds, sync_status, updated_at FROM $TABLE_DAILY WHERE user_id = ? AND date_key >= ? ORDER BY date_key ASC",
            arrayOf(uid, minDate)
        ).use { c ->
            while (c.moveToNext()) {
                list.add(
                    DailyStepRecord(
                        userId = uid,
                        dateKey = c.getString(0),
                        steps = c.getInt(1),
                        activeSeconds = c.getInt(2),
                        syncStatus = c.getInt(3),
                        updatedAt = c.getLong(4)
                    )
                )
            }
        }
        return list
    }

    @Synchronized
    fun getUnsyncedRecords(uid: String): List<DailyStepRecord> {
        val list = mutableListOf<DailyStepRecord>()
        readableDatabase.rawQuery(
            "SELECT date_key, steps, active_seconds, sync_status, updated_at FROM $TABLE_DAILY WHERE user_id = ? AND sync_status = 0 ORDER BY date_key ASC",
            arrayOf(uid)
        ).use { c ->
            while (c.moveToNext()) {
                list.add(
                    DailyStepRecord(
                        userId = uid,
                        dateKey = c.getString(0),
                        steps = c.getInt(1),
                        activeSeconds = c.getInt(2),
                        syncStatus = c.getInt(3),
                        updatedAt = c.getLong(4)
                    )
                )
            }
        }
        return list
    }

    @Synchronized
    fun markSynced(uid: String, dateKeys: List<String>) {
        if (dateKeys.isEmpty()) return
        val db = writableDatabase
        db.beginTransaction()
        try {
            val cv = ContentValues().apply { put("sync_status", 1) }
            for (dk in dateKeys) {
                db.update(
                    TABLE_DAILY,
                    cv,
                    "user_id = ? AND date_key = ?",
                    arrayOf(uid, dk)
                )
            }
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
    }
}
