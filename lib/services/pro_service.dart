import 'package:shared_preferences/shared_preferences.dart';

/// Simple local freemium gate.
/// In production, replace _checkReceipt() with a real payment SDK
/// (e.g. in_app_purchase package + Google Play Billing).
class ProService {
  static const _proKey = 'is_pro_user';
  static const int freeRuleLimit = 3;

  // ── State ────────────────────────────────────────────────────

  Future<bool> isPro() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_proKey) ?? false;
  }

  /// Call this after a successful purchase flow
  Future<void> unlockPro() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_proKey, true);
  }

  /// For dev/testing: revoke pro
  Future<void> revokePro() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_proKey, false);
  }

  // ── Gate checks ──────────────────────────────────────────────

  Future<bool> canAddRule(int currentCount) async {
    if (await isPro()) return true;
    return currentCount < freeRuleLimit;
  }

  Future<bool> canUseBusinessHours() => isPro();
  Future<bool> canUseMultipleReplies() => isPro();
  Future<bool> canUseDelay() => isPro();
  Future<bool> canViewLogs() => isPro();

  // ── UI helpers ───────────────────────────────────────────────

  static const String proPrice = 'Rs. 999';
  static const String proLabel = 'BizReply Pro';

  static const List<String> proFeatures = [
    'Unlimited rules (free: 3)',
    'Multiple replies per keyword',
    'Business hours filter',
    'Reply delay (natural feel)',
    'Activity logs',
    'Priority support',
  ];
}
