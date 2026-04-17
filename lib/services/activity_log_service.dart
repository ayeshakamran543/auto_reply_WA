import 'package:auto_reply_wa/models/activity_log.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ActivityLogService {
  static const _key = 'activity_logs';
  static const int _maxLogs = 200; // Keep last 200 entries

  Future<List<ActivityLog>> getLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_key) ?? [];
    final logs = rawList.map((s) => ActivityLog.fromJson(s)).toList();
    // Newest first
    logs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return logs;
  }

  Future<void> addLog(ActivityLog log) async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_key) ?? [];
    rawList.add(log.toJson());
    // Trim to max
    final trimmed = rawList.length > _maxLogs
        ? rawList.sublist(rawList.length - _maxLogs)
        : rawList;
    await prefs.setStringList(_key, trimmed);
  }

  Future<void> clearLogs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  /// Convenience: record a trigger event
  Future<void> record({
    required String keyword,
    required String replyUsed,
    required String sender,
    bool wasDelayed = false,
  }) async {
    await addLog(
      ActivityLog(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        keyword: keyword,
        replyUsed: replyUsed,
        sender: ActivityLog.anonymise(sender),
        timestamp: DateTime.now(),
        wasDelayed: wasDelayed,
      ),
    );
  }
}
