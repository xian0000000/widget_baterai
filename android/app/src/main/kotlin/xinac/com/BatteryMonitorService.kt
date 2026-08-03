package xinac.com

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import com.google.firebase.database.DataSnapshot
import com.google.firebase.database.DatabaseError
import com.google.firebase.database.DatabaseReference
import com.google.firebase.database.FirebaseDatabase
import com.google.firebase.database.ValueEventListener

/**
 * Foreground service that keeps the home screen widget live even while the Flutter UI
 * is not running: listens to battery broadcasts and to the Firebase RTDB message node.
 */
class BatteryMonitorService : Service() {

    companion object {
        private const val CHANNEL_ID = "battery_widget_channel"
        private const val NOTIFICATION_ID = 42
        private const val FIREBASE_DB_URL = "https://widget-hp-default-rtdb.asia-southeast1.firebasedatabase.app"
    }

    private var batteryReceiver: BroadcastReceiver? = null
    private var messageListener: ValueEventListener? = null
    private var messageRef: DatabaseReference? = null

    override fun onCreate() {
        super.onCreate()
        startForeground(NOTIFICATION_ID, buildNotification())
        registerBatteryReceiver()
        attachFirebaseListener()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int = START_STICKY

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        super.onDestroy()
        batteryReceiver?.let { runCatching { unregisterReceiver(it) } }
        messageListener?.let { listener -> messageRef?.removeEventListener(listener) }
    }

    private fun registerBatteryReceiver() {
        batteryReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) = handleBatteryIntent(intent)
        }
        registerReceiver(batteryReceiver, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
    }

    private fun handleBatteryIntent(intent: Intent) {
        val level = intent.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
        val scale = intent.getIntExtra(BatteryManager.EXTRA_SCALE, -1)
        val status = intent.getIntExtra(BatteryManager.EXTRA_STATUS, -1)
        val charging = status == BatteryManager.BATTERY_STATUS_CHARGING || status == BatteryManager.BATTERY_STATUS_FULL

        val percent = if (level >= 0 && scale > 0) level * 100 / scale else -1

        WidgetUpdater.saveState(
            this,
            percent = percent,
            charging = charging,
            estimate = estimateTimeText(charging)
        )
        WidgetUpdater.updateAllWidgets(this)
    }

    /**
     * Rough estimate from BatteryManager's charge counter / average current.
     * Not all devices expose reliable current values, so this can legitimately be unavailable.
     */
    private fun estimateTimeText(charging: Boolean): String = try {
        val bm = getSystemService(Context.BATTERY_SERVICE) as BatteryManager
        val chargeCounter = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CHARGE_COUNTER)
        val currentAvg = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_AVERAGE)
        if (chargeCounter <= 0 || currentAvg == Int.MIN_VALUE || currentAvg == 0) {
            "-"
        } else {
            val hours = chargeCounter.toDouble() / kotlin.math.abs(currentAvg).toDouble()
            if (hours.isNaN() || hours.isInfinite() || hours > 48) {
                "-"
            } else {
                val totalMinutes = (hours * 60).toInt()
                val h = totalMinutes / 60
                val m = totalMinutes % 60
                val timeStr = if (h > 0) "${h}j ${m}m" else "${m}m"
                if (charging) "Perkiraan penuh ~$timeStr lagi" else "Perkiraan habis ~$timeStr lagi"
            }
        }
    } catch (e: Exception) {
        "-"
    }

    private fun attachFirebaseListener() {
        try {
            messageRef = FirebaseDatabase.getInstance(FIREBASE_DB_URL).getReference("message")
            val listener = object : ValueEventListener {
                override fun onDataChange(snapshot: DataSnapshot) {
                    val message = snapshot.getValue(String::class.java) ?: ""
                    WidgetUpdater.saveState(this@BatteryMonitorService, message = message)
                    WidgetUpdater.updateAllWidgets(this@BatteryMonitorService)
                }
                override fun onCancelled(error: DatabaseError) {
                    // Likely denied by RTDB rules; leave last known message on the widget.
                }
            }
            messageListener = listener
            messageRef?.addValueEventListener(listener)
        } catch (e: Exception) {
            // Firebase not configured yet (e.g. google-services.json missing) - widget still shows battery info.
        }
    }

    private fun buildNotification(): Notification {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Battery Widget Monitor",
                NotificationManager.IMPORTANCE_MIN
            )
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.createNotificationChannel(channel)
        }
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Widget Baterai aktif")
            .setContentText("Memantau status baterai secara realtime")
            .setSmallIcon(android.R.drawable.ic_lock_idle_charging)
            .setPriority(NotificationCompat.PRIORITY_MIN)
            .setOngoing(true)
            .build()
    }
}
