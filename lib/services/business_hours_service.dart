import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class BusinessHours {
  final int startHour; // 0-23
  final int startMinute;
  final int endHour;
  final int endMinute;
  final List<int> activeDays; // 1=Mon … 7=Sun (DateTime.weekday)

  const BusinessHours({
    this.startHour = 9,
    this.startMinute = 0,
    this.endHour = 22,
    this.endMinute = 0,
    this.activeDays = const [1, 2, 3, 4, 5, 6, 7],
  });

  bool isOpen() {
    final now = DateTime.now();
    if (!activeDays.contains(now.weekday)) return false;
    final start = startHour * 60 + startMinute;
    final end = endHour * 60 + endMinute;
    final cur = now.hour * 60 + now.minute;
    return cur >= start && cur < end;
  }

  String get startLabel =>
      '${startHour.toString().padLeft(2, '0')}:${startMinute.toString().padLeft(2, '0')}';
  String get endLabel =>
      '${endHour.toString().padLeft(2, '0')}:${endMinute.toString().padLeft(2, '0')}';

  Map<String, dynamic> toMap() => {
    'startHour': startHour,
    'startMinute': startMinute,
    'endHour': endHour,
    'endMinute': endMinute,
    'activeDays': activeDays,
  };

  factory BusinessHours.fromMap(Map<String, dynamic> m) => BusinessHours(
    startHour: m['startHour'] ?? 9,
    startMinute: m['startMinute'] ?? 0,
    endHour: m['endHour'] ?? 22,
    endMinute: m['endMinute'] ?? 0,
    activeDays: List<int>.from(m['activeDays'] ?? [1, 2, 3, 4, 5, 6, 7]),
  );

  BusinessHours copyWith({
    int? startHour,
    int? startMinute,
    int? endHour,
    int? endMinute,
    List<int>? activeDays,
  }) => BusinessHours(
    startHour: startHour ?? this.startHour,
    startMinute: startMinute ?? this.startMinute,
    endHour: endHour ?? this.endHour,
    endMinute: endMinute ?? this.endMinute,
    activeDays: activeDays ?? List.from(this.activeDays),
  );
}

class BusinessHoursService {
  static const _key = 'business_hours';

  Future<BusinessHours> get() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return const BusinessHours();
    return BusinessHours.fromMap(json.decode(raw));
  }

  Future<void> save(BusinessHours bh) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, json.encode(bh.toMap()));
  }
}
