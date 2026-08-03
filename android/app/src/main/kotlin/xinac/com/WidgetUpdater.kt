package xinac.com

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews

/** Builds the widget RemoteViews from cached state and pushes updates to every placed instance. */
object WidgetUpdater {
    private const val PREFS_NAME = "battery_widget_prefs"
    private const val KEY_PERCENT = "percent"
    private const val KEY_CHARGING = "charging"
    private const val KEY_ESTIMATE = "estimate"
    private const val KEY_MESSAGE = "message"

    fun saveState(
        context: Context,
        percent: Int? = null,
        charging: Boolean? = null,
        estimate: String? = null,
        message: String? = null
    ) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().apply {
            percent?.let { putInt(KEY_PERCENT, it) }
            charging?.let { putBoolean(KEY_CHARGING, it) }
            estimate?.let { putString(KEY_ESTIMATE, it) }
            message?.let { putString(KEY_MESSAGE, it) }
            apply()
        }
    }

    fun updateAllWidgets(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        val component = ComponentName(context, BatteryWidgetProvider::class.java)
        val ids = manager.getAppWidgetIds(component)
        if (ids.isEmpty()) return
        manager.updateAppWidget(component, buildRemoteViews(context))
    }

    private fun buildRemoteViews(context: Context): RemoteViews {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val percent = prefs.getInt(KEY_PERCENT, -1)
        val charging = prefs.getBoolean(KEY_CHARGING, false)
        val estimate = prefs.getString(KEY_ESTIMATE, "-") ?: "-"
        val message = prefs.getString(KEY_MESSAGE, "") ?: ""

        val views = RemoteViews(context.packageName, R.layout.battery_widget)
        val clampedPercent = percent.coerceIn(0, 100)
        views.setTextViewText(R.id.battery_percent, if (percent >= 0) "$clampedPercent%" else "--%")
        views.setViewVisibility(R.id.charging_icon, if (charging) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.battery_estimate, estimate)
        views.setTextViewText(R.id.widget_message, message)

        val color = batteryColor(clampedPercent, charging)
        views.setInt(R.id.status_bar, "setColorFilter", color)
        return views
    }

    private fun batteryColor(percent: Int, charging: Boolean): Int = when {
        charging -> Color.parseColor("#2196F3")
        percent < 20 -> Color.parseColor("#F44336")
        percent < 60 -> Color.parseColor("#FFC107")
        else -> Color.parseColor("#4CAF50")
    }
}
