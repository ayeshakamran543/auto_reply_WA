package com.example.auto_reply_wa

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray

class MainActivity : FlutterActivity() {

    companion object {
        private const val METHOD_CHANNEL = "com.example.auto_reply_wa/notification"
        private const val EVENT_CHANNEL = "com.example.auto_reply_wa/notification_events"
    }

    private var eventSink: EventChannel.EventSink? = null

    private val triggerReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action != "com.example.auto_reply_wa.RULE_TRIGGERED") return
            val data = mapOf(
                "keyword" to (intent.getStringExtra("keyword") ?: ""),
                "sender" to (intent.getStringExtra("sender") ?: ""),
                "timestamp" to intent.getLongExtra("timestamp", 0L)
            )
            eventSink?.success(data)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // ── Method Channel ─────────────────────────────────────────────────
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            METHOD_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {

                "hasNotificationPermission" -> {
                    result.success(isNotificationServiceEnabled())
                }

                "openNotificationSettings" -> {
                    startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                    result.success(null)
                }

                "updateRules" -> {
                    @Suppress("UNCHECKED_CAST")
                    val rules = call.argument<List<Map<String, Any>>>("rules") ?: emptyList()
                    val jsonArray = JSONArray()
                    rules.forEach { r ->
                        val obj = org.json.JSONObject()
                        obj.put("keyword", r["keyword"] ?: "")
                        obj.put("replies", r["replies"] ?: listOf(r["reply"] ?: ""))
                        obj.put("isActive", r["isActive"] ?: true)
                        obj.put("caseSensitive", r["caseSensitive"] ?: false)
                        obj.put("cooldownMinutes", r["cooldownMinutes"] ?: 5)
                        obj.put("useBusinessHoursOnly", r["useBusinessHoursOnly"] ?: false)
                        obj.put("replyDelaySeconds", r["replyDelaySeconds"] ?: 0)
                        obj.put("id", r["id"] ?: "")
                        jsonArray.put(obj)
                    }
                    getSharedPreferences(WANotificationService.PREFS_NAME, Context.MODE_PRIVATE)
                        .edit()
                        .putString(WANotificationService.PREFS_RULES_KEY, jsonArray.toString())
                        .apply()
                    result.success(null)
                }

                "setServiceActive" -> {
                    val active = call.argument<Boolean>("active") ?: false
                    getSharedPreferences(WANotificationService.PREFS_NAME, Context.MODE_PRIVATE)
                        .edit()
                        .putBoolean(WANotificationService.PREFS_ACTIVE_KEY, active)
                        .apply()
                    result.success(null)
                }

                "updateBusinessHours" -> {
                    val json = call.argument<String>("json") ?: "{}"
                    getSharedPreferences(WANotificationService.PREFS_NAME, Context.MODE_PRIVATE)
                        .edit()
                        .putString(WANotificationService.PREFS_BIZ_HOURS_KEY, json)
                        .apply()
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }

        // ── Event Channel ──────────────────────────────────────────────────
        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            EVENT_CHANNEL
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(args: Any?, sink: EventChannel.EventSink?) {
                eventSink = sink
                val filter = IntentFilter("com.example.auto_reply_wa.RULE_TRIGGERED")
                // Android 13+ requires RECEIVER_NOT_EXPORTED for non-system broadcasts
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    registerReceiver(triggerReceiver, filter, RECEIVER_NOT_EXPORTED)
                } else {
                    registerReceiver(triggerReceiver, filter)
                }
            }

            override fun onCancel(args: Any?) {
                eventSink = null
                try { unregisterReceiver(triggerReceiver) } catch (_: Exception) {}
            }
        })
    }

    private fun isNotificationServiceEnabled(): Boolean {
        val flat = Settings.Secure.getString(
            contentResolver,
            "enabled_notification_listeners"
        ) ?: return false
        return flat.split(":").any { it.contains(packageName) }
    }
}