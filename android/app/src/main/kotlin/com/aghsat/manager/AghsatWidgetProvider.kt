package com.aghsat.manager

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.widget.RemoteViews

/**
 * Native 4x2 / resizable home-screen widget (ویجت صفحه اصلی اندروید) in
 * Persian RTL with a dark translucent frosted-card look:
 *   • next due installment title + amount (Toman)
 *   • Jalali due date
 *   • «۳ روز مانده» / «سررسید امروز» / «۲ روز معوق» badge
 *   • remaining-debt / count line
 *
 * The data snapshot is pushed from Dart through MainActivity's MethodChannel
 * (`com.aghsat.manager/widget`) and persisted in SharedPreferences, so both
 * freshly added widgets and reboots render the latest state without the
 * Flutter engine running. Tapping the widget opens the app.
 */
class AghsatWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(
                id,
                buildViews(context, appWidgetManager.getAppWidgetOptions(id)),
            )
        }
    }

    /** Re-render when the user resizes the widget (4x1 ↔ 4x2 …). */
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        appWidgetManager.updateAppWidget(
            appWidgetId,
            buildViews(context, newOptions),
        )
    }

    companion object {
        /** Refreshes every widget instance of this provider. */
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, AghsatWidgetProvider::class.java)
            )
            for (id in ids) {
                manager.updateAppWidget(
                    id,
                    buildViews(context, manager.getAppWidgetOptions(id)),
                )
            }
        }

        private fun openAppIntent(context: Context): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            var flags = PendingIntent.FLAG_UPDATE_CURRENT
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                flags = flags or PendingIntent.FLAG_IMMUTABLE
            }
            return PendingIntent.getActivity(context, 0, intent, flags)
        }

        private fun stringOr(json: org.json.JSONObject?, key: String, fallback: String): String {
            if (json == null) return fallback
            if (!json.has(key) || json.isNull(key)) return fallback
            return try {
                json.getString(key)
            } catch (e: Exception) {
                fallback
            }
        }

        private fun boolOr(json: org.json.JSONObject?, key: String, fallback: Boolean): Boolean {
            if (json == null) return fallback
            if (!json.has(key) || json.isNull(key)) return fallback
            return try {
                json.getBoolean(key)
            } catch (e: Exception) {
                fallback
            }
        }

        /**
         * Builds RemoteViews from the persisted payload.
         * Narrow cells (min width < 250dp ≈ 4x1) get the compact layout.
         */
        fun buildViews(context: Context, options: Bundle?): RemoteViews {
            val json = MainActivity.readPayload(context)
            val empty = boolOr(json, "empty", true)
            val overdue = boolOr(json, "overdue", false)
            val today = boolOr(json, "today", false)
            val urgent = boolOr(json, "urgent", false)

            val minWidth = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 250) ?: 250
            val layout = if (minWidth in 1..249) R.layout.widget_4x1 else R.layout.widget_4x2
            val views = RemoteViews(context.packageName, layout)

            // Widget follows the in-app dark (default) / light theme switch
            // (v1.7.0). Flag is persisted by MainActivity's «setDark» channel
            // call; missing value → dark (the app default).
            val dark = context
                .getSharedPreferences(MainActivity.PREFS, Context.MODE_PRIVATE)
                .getBoolean(MainActivity.KEY_DARK, true)
            if (!dark) {
                views.setInt(R.id.widget_root, "setBackgroundResource", R.drawable.widget_bg_light)
                // Light «Zarrin» palette: charcoal ink, orange amount, warm grays.
                views.setTextColor(R.id.widget_title, 0xFF292524.toInt())
                views.setTextColor(R.id.widget_amount, 0xFFEA580C.toInt())
                views.setTextColor(R.id.widget_date, 0xFF78716C.toInt())
                views.setTextColor(R.id.widget_remaining, 0xFFA8A29E.toInt())
                views.setTextColor(R.id.widget_app_name, 0xFF78716C.toInt())
            }

            // Badge: red = overdue, orange = today/very soon, cyan = normal.
            val badgeRes = when {
                overdue -> R.drawable.widget_badge_red
                today || urgent -> R.drawable.widget_badge_copper
                else -> R.drawable.widget_badge_gold
            }
            val badgeText = stringOr(json, "badge", "مدیریت اقساط")

            views.setTextViewText(R.id.widget_badge, badgeText)
            views.setInt(R.id.widget_badge, "setBackgroundResource", badgeRes)

            if (empty) {
                val label = stringOr(json, "countLabel", "وامی ثبت نشده")
                views.setTextViewText(R.id.widget_title, label)
                views.setTextViewText(R.id.widget_amount, "مدیریت اقساط")
                views.setTextViewText(R.id.widget_date, "۱۰۰٪ آفلاین و شمسی")
                views.setTextViewText(R.id.widget_remaining, "")
            } else {
                views.setTextViewText(R.id.widget_title, stringOr(json, "title", "قسط"))
                views.setTextViewText(
                    R.id.widget_amount,
                    stringOr(json, "amountText", "") + " تومان",
                )
                views.setTextViewText(R.id.widget_date, stringOr(json, "date", ""))
                views.setTextViewText(R.id.widget_remaining, stringOr(json, "countLabel", ""))
            }

            views.setOnClickPendingIntent(R.id.widget_root, openAppIntent(context))
            return views
        }
    }
}
