package com.example.offbeat_music.widgets

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.widget.RemoteViews

/**
 * The home-screen widgets (WI-050, S-71): small in both modes, wide and
 * large in Studio. The app redraws them through the home_widget package
 * (an update broadcast to each provider, lib/features/widgets/); the
 * launcher asks too (added, resized, after a restart).
 */
abstract class OffbeatWidgetProvider : AppWidgetProvider() {
    internal abstract fun views(context: Context, state: WidgetState): RemoteViews

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val state = WidgetState.read(context)
        for (id in ids) manager.updateAppWidget(id, views(context, state))
    }
}

/** Small (A-S71 / B-S71 "Small"): both modes; always on. */
class SmallWidgetProvider : OffbeatWidgetProvider() {
    override fun views(context: Context, state: WidgetState) = OffbeatWidgetViews.small(context, state)

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        // The app's update broadcasts come here first (and also when no
        // small widget is placed): Studio's widgets follow the mode.
        if (intent.action == AppWidgetManager.ACTION_APPWIDGET_UPDATE) {
            OffbeatWidgets.offerStudioWidgets(context, WidgetState.read(context).studio)
        }
    }
}

/** Wide (B-S71 "Wide"): Studio only (off in the manifest until Studio turns it on). */
class WideWidgetProvider : OffbeatWidgetProvider() {
    override fun views(context: Context, state: WidgetState) = OffbeatWidgetViews.wide(context, state)
}

/** Large, with the queue (B-S71): Studio only, as [WideWidgetProvider]. */
class LargeWidgetProvider : OffbeatWidgetProvider() {
    override fun views(context: Context, state: WidgetState) = OffbeatWidgetViews.large(context, state)
}

internal object OffbeatWidgets {
    private val providers = listOf(
        SmallWidgetProvider::class.java,
        WideWidgetProvider::class.java,
        LargeWidgetProvider::class.java,
    )

    /**
     * Offers the wide and large widgets only in Studio (Simple has the
     * small one, ADR-003 / S-71): their providers are turned on or off. Off
     * also removes placed ones from the home screen. Changes nothing when
     * they already match.
     */
    fun offerStudioWidgets(context: Context, studio: Boolean) {
        val packages = context.packageManager
        val wanted = if (studio) {
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED
        } else {
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED
        }
        for (provider in listOf(WideWidgetProvider::class.java, LargeWidgetProvider::class.java)) {
            val component = ComponentName(context, provider)
            if (packages.getComponentEnabledSetting(component) != wanted) {
                packages.setComponentEnabledSetting(component, wanted, PackageManager.DONT_KILL_APP)
            }
        }
    }

    /** Redraws every placed widget from what the app last wrote. */
    fun redrawAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        val state = WidgetState.read(context)
        for (provider in providers) {
            val ids = manager.getAppWidgetIds(ComponentName(context, provider))
            if (ids.isEmpty()) continue
            val instance = provider.getDeclaredConstructor().newInstance()
            for (id in ids) manager.updateAppWidget(id, instance.views(context, state))
        }
    }
}
