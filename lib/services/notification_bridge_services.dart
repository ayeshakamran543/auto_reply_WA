import 'package:flutter/services.dart';

class NotificationBridgeService {
  // ⚠️ These must exactly match the constants in MainActivity.kt
  static const MethodChannel _channel = MethodChannel(
    'com.example.auto_reply_wa/notification',
  );
  static const EventChannel _eventChannel = EventChannel(
    'com.example.auto_reply_wa/notification_events',
  );

  /// Check if Notification Listener permission is granted
  static Future<bool> hasNotificationPermission() async {
    try {
      return await _channel.invokeMethod('hasNotificationPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Open system notification access settings
  static Future<void> openNotificationSettings() async {
    try {
      await _channel.invokeMethod('openNotificationSettings');
    } catch (_) {}
  }

  /// Push active rules JSON to the native service
  static Future<void> updateRules(List<Map<String, dynamic>> rules) async {
    try {
      await _channel.invokeMethod('updateRules', {'rules': rules});
    } catch (_) {}
  }

  /// Enable/disable the service on native side
  static Future<void> setServiceActive(bool active) async {
    try {
      await _channel.invokeMethod('setServiceActive', {'active': active});
    } catch (_) {}
  }

  /// Push business hours JSON to native
  static Future<void> updateBusinessHours(String json) async {
    try {
      await _channel.invokeMethod('updateBusinessHours', {'json': json});
    } catch (_) {}
  }

  /// Stream of trigger events: {keyword, sender, timestamp, reply, delayed}
  static Stream<Map<dynamic, dynamic>> get triggerEvents {
    return _eventChannel.receiveBroadcastStream().cast<Map<dynamic, dynamic>>();
  }
}
