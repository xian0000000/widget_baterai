package xinac.com

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import androidx.core.content.ContextCompat

/** Home screen widget lifecycle: starts the monitoring service while at least one instance is placed. */
class BatteryWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        WidgetUpdater.updateAllWidgets(context)
        ensureServiceRunning(context)
    }

    override fun onEnabled(context: Context) {
        ensureServiceRunning(context)
    }

    override fun onDisabled(context: Context) {
        context.stopService(Intent(context, BatteryMonitorService::class.java))
    }

    companion object {
        fun ensureServiceRunning(context: Context) {
            ContextCompat.startForegroundService(context, Intent(context, BatteryMonitorService::class.java))
        }
    }
}
