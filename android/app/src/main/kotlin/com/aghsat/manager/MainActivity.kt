package com.aghsat.manager

import android.content.Context
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * FlutterFragmentActivity (instead of FlutterActivity) — required by the
 * `local_auth` plugin so the Android BiometricPrompt (fingerprint / face)
 * can be shown for the app security lock.
 *
 * Also hosts the home-screen widget MethodChannel:
 * Dart computes the «next due installment» snapshot and hands it over;
 * we persist the payload in default SharedPreferences (so freshly added
 * widgets and device reboots render the same data without the app running)
 * and refresh every widget instance via [AghsatWidgetProvider].
 */
class MainActivity : FlutterFragmentActivity() {
    private val channelName = "com.aghsat.manager/widget"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "update" -> {
                        try {
                            val payload = call.arguments as? Map<*, *>
                            if (payload == null) {
                                result.error("bad_args", "payload map missing", null)
                                return@setMethodCallHandler
                            }
                            savePayload(this, payload)
                            AghsatWidgetProvider.refreshAll(this)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("update_failed", e.message, null)
                        }
                    }
                    "setDark" -> {
                        // Widget theme follows the in-app dark / light theme
                        // switch (v1.7.0). Persisted so reboots keep the look.
                        try {
                            val args = call.arguments as? Map<*, *>
                            val dark = args?.get("dark") as? Boolean ?: true
                            val prefs = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                            prefs.edit().putBoolean(KEY_DARK, dark).apply()
                            AghsatWidgetProvider.refreshAll(this)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("set_dark_failed", e.message, null)
                        }
                    }
                    "clear" -> {
                        savePayload(this, emptyMap<String, Any?>())
                        AghsatWidgetProvider.refreshAll(this)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    companion object {
        const val PREFS = "aghsat_widget"
        const val KEY_PAYLOAD = "payload"
        const val KEY_DARK = "dark"

        /** Persists the widget snapshot as a flat JSON string. */
        fun savePayload(context: Context, payload: Map<*, *>) {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val json = org.json.JSONObject()
            for ((k, v) in payload) {
                when (v) {
                    null -> json.put(k.toString(), org.json.JSONObject.NULL)
                    is Boolean -> json.put(k.toString(), v)
                    is Int -> json.put(k.toString(), v)
                    is Long -> json.put(k.toString(), v)
                    is Double -> json.put(k.toString(), v)
                    else -> json.put(k.toString(), v.toString())
                }
            }
            prefs.edit().putString(KEY_PAYLOAD, json.toString()).apply()
        }

        fun readPayload(context: Context): org.json.JSONObject? {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_PAYLOAD, null) ?: return null
            return try {
                org.json.JSONObject(raw)
            } catch (e: Exception) {
                null
            }
        }
    }
}
