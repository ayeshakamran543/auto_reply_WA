import 'dart:convert';

class ActivityLog {
  final String id;
  final String keyword;
  final String replyUsed;
  final String sender; // anonymised: first 3 chars + ***
  final DateTime timestamp;
  final bool wasDelayed;

  ActivityLog({
    required this.id,
    required this.keyword,
    required this.replyUsed,
    required this.sender,
    required this.timestamp,
    this.wasDelayed = false,
  });

  static String anonymise(String sender) {
    if (sender.length <= 3) return '$sender***';
    return '${sender.substring(0, 3)}***';
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'keyword': keyword,
    'replyUsed': replyUsed,
    'sender': sender,
    'timestamp': timestamp.millisecondsSinceEpoch,
    'wasDelayed': wasDelayed,
  };

  factory ActivityLog.fromMap(Map<String, dynamic> map) => ActivityLog(
    id: map['id'],
    keyword: map['keyword'],
    replyUsed: map['replyUsed'] ?? '',
    sender: map['sender'] ?? '???',
    timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp']),
    wasDelayed: map['wasDelayed'] ?? false,
  );

  String toJson() => json.encode(toMap());
  factory ActivityLog.fromJson(String source) =>
      ActivityLog.fromMap(json.decode(source));
}
