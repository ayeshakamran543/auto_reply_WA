package com.example.auto_reply_wa

import android.app.Notification
import android.content.Intent
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

class WANotificationService : NotificationListenerService() {

    companion object {
        const val WHATSAPP_PACKAGE = "com.whatsapp"
        const val WHATSAPP_BUSINESS_PACKAGE = "com.whatsapp.w4b"
        const val PREFS_NAME = "autoreply_prefs"
        const val PREFS_RULES_KEY = "rules_json"
        const val PREFS_ACTIVE_KEY = "service_active"
        const val PREFS_BIZ_HOURS_KEY = "business_hours"

        private val cooldownMap = mutableMapOf<String, MutableMap<String, Long>>()
    }

    private val handler = Handler(Looper.getMainLooper())

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val pkg = sbn.packageName
        if (pkg != WHATSAPP_PACKAGE && pkg != WHATSAPP_BUSINESS_PACKAGE) return

        val prefs = getSharedPreferences(PREFS_NAME, MODE_PRIVATE)
        if (!prefs.getBoolean(PREFS_ACTIVE_KEY, false)) return

        val extras: Bundle = sbn.notification.extras ?: return
        val message = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: return
        val sender = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: return

        // Skip group chat notifications
        val subText = extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString()
        if (subText != null && subText.contains("message")) return

        val rulesJson = prefs.getString(PREFS_RULES_KEY, "[]") ?: "[]"
        val bizHoursJson = prefs.getString(PREFS_BIZ_HOURS_KEY, null)
        val bizHours = bizHoursJson?.let { parseBusinessHours(it) }

        val rules = parseRules(rulesJson)
        val now = System.currentTimeMillis()

        for (rule in rules) {
            if (!rule.isActive) continue

            // Business hours check
            if (rule.useBusinessHoursOnly && bizHours != null) {
                if (!isWithinBusinessHours(bizHours)) continue
            }

            // Cooldown check (per sender + per rule)
            val senderCooldowns = cooldownMap.getOrPut(sender) { mutableMapOf() }
            val lastTime = senderCooldowns[rule.id] ?: 0L
            val cooldownMs = rule.cooldownMinutes * 60 * 1000L
            if (now - lastTime < cooldownMs) continue

            // Keyword match
            val matched = if (rule.caseSensitive)
                message.contains(rule.keyword)
            else
                message.lowercase().contains(rule.keyword.lowercase())

            if (!matched) continue

            // Pick random reply
            val reply = rule.replies.randomOrNull() ?: continue

            // Record cooldown immediately
            senderCooldowns[rule.id] = now

            // Schedule reply with optional delay
            if (rule.delaySeconds > 0) {
                handler.postDelayed({
                    fireReply(pkg, reply, rule.keyword, sender, now, delayed = true)
                }, rule.delaySeconds * 1000L)
            } else {
                fireReply(pkg, reply, rule.keyword, sender, now, delayed = false)
            }

            break // First match wins
        }
    }

    private fun fireReply(
        whatsappPkg: String,
        replyText: String,
        keyword: String,
        sender: String,
        timestamp: Long,
        delayed: Boolean
    ) {
        sendReply(whatsappPkg, replyText)

        val broadcast = Intent("com.example.auto_reply_wa.RULE_TRIGGERED").apply {
            putExtra("keyword", keyword)
            putExtra("sender", sender)
            putExtra("reply", replyText)
            putExtra("timestamp", timestamp)
            putExtra("delayed", delayed)
        }
        sendBroadcast(broadcast)
    }

    private fun sendReply(whatsappPkg: String, replyText: String) {
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_TEXT, replyText)
            setPackage(whatsappPkg)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        try {
            startActivity(intent)
        } catch (e: Exception) {
            // Silently ignore background activity start rejection
        }
    }

    // ── Business hours ────────────────────────────────────────────────────────

    private fun isWithinBusinessHours(bh: BusinessHoursConfig): Boolean {
        val cal = Calendar.getInstance()
        val dayOfWeek = cal.get(Calendar.DAY_OF_WEEK)
        val flutterDay = if (dayOfWeek == 1) 7 else dayOfWeek - 1
        if (!bh.activeDays.contains(flutterDay)) return false

        val curMinutes = cal.get(Calendar.HOUR_OF_DAY) * 60 + cal.get(Calendar.MINUTE)
        val startMinutes = bh.startHour * 60 + bh.startMinute
        val endMinutes = bh.endHour * 60 + bh.endMinute
        return curMinutes >= startMinutes && curMinutes < endMinutes
    }

    // ── Data classes ──────────────────────────────────────────────────────────

    data class Rule(
        val id: String,
        val keyword: String,
        val replies: List<String>,
        val isActive: Boolean,
        val caseSensitive: Boolean,
        val cooldownMinutes: Int,
        val useBusinessHoursOnly: Boolean,
        val delaySeconds: Int
    )

    data class BusinessHoursConfig(
        val startHour: Int,
        val startMinute: Int,
        val endHour: Int,
        val endMinute: Int,
        val activeDays: List<Int>
    )

    // ── JSON parsers ──────────────────────────────────────────────────────────

    private fun parseRules(json: String): List<Rule> = try {
        val arr = JSONArray(json)
        (0 until arr.length()).mapNotNull { i ->
            val obj = arr.getJSONObject(i)
            val repliesArr = obj.optJSONArray("replies")
            val replies: List<String> = if (repliesArr != null) {
                (0 until repliesArr.length()).map { repliesArr.getString(it) }
            } else {
                listOfNotNull(obj.optString("reply").takeIf { it.isNotBlank() })
            }
            Rule(
                id = obj.optString("id", ""),
                keyword = obj.optString("keyword", ""),
                replies = replies,
                isActive = obj.optBoolean("isActive", true),
                caseSensitive = obj.optBoolean("caseSensitive", false),
                cooldownMinutes = obj.optInt("cooldownMinutes", 5),
                useBusinessHoursOnly = obj.optBoolean("useBusinessHoursOnly", false),
                delaySeconds = obj.optInt("replyDelaySeconds", 0)
            ).takeIf { it.keyword.isNotBlank() && it.replies.isNotEmpty() }
        }
    } catch (e: Exception) { emptyList() }

    private fun parseBusinessHours(json: String): BusinessHoursConfig? = try {
        val obj = JSONObject(json)
        val days = obj.optJSONArray("activeDays")
        val activeDays = if (days != null)
            (0 until days.length()).map { days.getInt(it) }
        else (1..7).toList()
        BusinessHoursConfig(
            startHour = obj.optInt("startHour", 9),
            startMinute = obj.optInt("startMinute", 0),
            endHour = obj.optInt("endHour", 22),
            endMinute = obj.optInt("endMinute", 0),
            activeDays = activeDays
        )
    } catch (e: Exception) { null }
}