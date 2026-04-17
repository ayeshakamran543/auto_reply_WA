import 'package:auto_reply_wa/rules/auto_reply_rule.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RulesService {
  static const String _rulesKey = 'auto_reply_rules';
  static const String _serviceEnabledKey = 'service_enabled';
  static const String _totalTriggersKey = 'total_triggers';

  // ── Rules CRUD ──────────────────────────────────────────────

  Future<List<AutoReplyRule>> getRules() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_rulesKey) ?? [];
    return rawList.map((s) => AutoReplyRule.fromJson(s)).toList();
  }

  Future<void> saveRule(AutoReplyRule rule) async {
    final rules = await getRules();
    final idx = rules.indexWhere((r) => r.id == rule.id);
    if (idx >= 0) {
      rules[idx] = rule;
    } else {
      rules.add(rule);
    }
    await _persist(rules);
  }

  Future<void> deleteRule(String id) async {
    final rules = await getRules();
    rules.removeWhere((r) => r.id == id);
    await _persist(rules);
  }

  Future<void> toggleRule(String id, bool value) async {
    final rules = await getRules();
    final idx = rules.indexWhere((r) => r.id == id);
    if (idx >= 0) {
      rules[idx] = rules[idx].copyWith(isActive: value);
      await _persist(rules);
    }
  }

  Future<void> incrementTrigger(String id) async {
    final rules = await getRules();
    final idx = rules.indexWhere((r) => r.id == id);
    if (idx >= 0) {
      rules[idx] = rules[idx].copyWith(
        triggerCount: rules[idx].triggerCount + 1,
      );
      await _persist(rules);
    }
    final prefs = await SharedPreferences.getInstance();
    final total = prefs.getInt(_totalTriggersKey) ?? 0;
    await prefs.setInt(_totalTriggersKey, total + 1);
  }

  // ── Service toggle ───────────────────────────────────────────

  Future<bool> isServiceEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_serviceEnabledKey) ?? false;
  }

  Future<void> setServiceEnabled(bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_serviceEnabledKey, val);
  }

  Future<int> getTotalTriggers() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_totalTriggersKey) ?? 0;
  }

  // ── Helpers ──────────────────────────────────────────────────

  Future<void> _persist(List<AutoReplyRule> rules) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_rulesKey, rules.map((r) => r.toJson()).toList());
  }

  String generateId() =>
      DateTime.now().millisecondsSinceEpoch.toString() +
      (rules_counter++).toString();

  // ignore: non_constant_identifier_names
  int rules_counter = 0;
}
