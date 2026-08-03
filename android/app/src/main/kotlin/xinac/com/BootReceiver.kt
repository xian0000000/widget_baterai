package xinac.com

import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent

/** Restarts the monitoring service after a reboot, if the widget is still placed on a home screen. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED) return
        val manager = AppWidgetManager.getInstance(context)
        val ids = manager.getAppWidgetIds(ComponentName(context, BatteryWidgetProvider::class.java))
        if (ids.isNotEmpty()) {
            BatteryWidgetProvider.ensureServiceRunning(context)
        }
    }
}
