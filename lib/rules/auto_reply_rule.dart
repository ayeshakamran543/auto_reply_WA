import 'dart:convert';
import 'dart:math';

class AutoReplyRule {
  final String id;
  String keyword;
  List<String> replies;
  bool isActive;
  bool caseSensitive;
  int triggerCount;
  DateTime createdAt;

  // Day 2 fields
  bool useBusinessHoursOnly;
  int replyDelaySeconds;
  int cooldownMinutes;

  AutoReplyRule({
    required this.id,
    required this.keyword,
    required this.replies,
    this.isActive = true,
    this.caseSensitive = false,
    this.triggerCount = 0,
    DateTime? createdAt,
    this.useBusinessHoursOnly = false,
    this.replyDelaySeconds = 0,
    this.cooldownMinutes = 5,
  }) : createdAt = createdAt ?? DateTime.now();

  String get reply => replies.isNotEmpty ? replies.first : '';

  String get randomReply {
    if (replies.isEmpty) return '';
    if (replies.length == 1) return replies.first;
    return replies[Random().nextInt(replies.length)];
  }

  AutoReplyRule copyWith({
    String? keyword,
    List<String>? replies,
    bool? isActive,
    bool? caseSensitive,
    int? triggerCount,
    bool? useBusinessHoursOnly,
    int? replyDelaySeconds,
    int? cooldownMinutes,
  }) {
    return AutoReplyRule(
      id: id,
      keyword: keyword ?? this.keyword,
      replies: replies ?? List.from(this.replies),
      isActive: isActive ?? this.isActive,
      caseSensitive: caseSensitive ?? this.caseSensitive,
      triggerCount: triggerCount ?? this.triggerCount,
      createdAt: createdAt,
      useBusinessHoursOnly: useBusinessHoursOnly ?? this.useBusinessHoursOnly,
      replyDelaySeconds: replyDelaySeconds ?? this.replyDelaySeconds,
      cooldownMinutes: cooldownMinutes ?? this.cooldownMinutes,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'keyword': keyword,
    'replies': replies,
    'isActive': isActive,
    'caseSensitive': caseSensitive,
    'triggerCount': triggerCount,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'useBusinessHoursOnly': useBusinessHoursOnly,
    'replyDelaySeconds': replyDelaySeconds,
    'cooldownMinutes': cooldownMinutes,
  };

  factory AutoReplyRule.fromMap(Map<String, dynamic> map) {
    List<String> replies;
    if (map['replies'] != null) {
      replies = List<String>.from(map['replies']);
    } else if (map['reply'] != null) {
      replies = [map['reply'] as String];
    } else {
      replies = [];
    }
    return AutoReplyRule(
      id: map['id'],
      keyword: map['keyword'],
      replies: replies,
      isActive: map['isActive'] ?? true,
      caseSensitive: map['caseSensitive'] ?? false,
      triggerCount: map['triggerCount'] ?? 0,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt']),
      useBusinessHoursOnly: map['useBusinessHoursOnly'] ?? false,
      replyDelaySeconds: map['replyDelaySeconds'] ?? 0,
      cooldownMinutes: map['cooldownMinutes'] ?? 5,
    );
  }

  String toJson() => json.encode(toMap());
  factory AutoReplyRule.fromJson(String source) =>
      AutoReplyRule.fromMap(json.decode(source));
}
