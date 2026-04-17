import 'package:auto_reply_wa/app_theme/app_theme.dart';
import 'package:auto_reply_wa/rules/auto_reply_rule.dart';
import 'package:auto_reply_wa/screens/add_rules_screen.dart';
import 'package:auto_reply_wa/screens/business_hours_screen.dart';
import 'package:auto_reply_wa/screens/logs_screen.dart';
import 'package:auto_reply_wa/screens/upgrade_screen.dart';
import 'package:auto_reply_wa/services/notification_bridge_services.dart';
import 'package:auto_reply_wa/services/pro_service.dart';
import 'package:auto_reply_wa/services/rules_services.dart';
import 'package:auto_reply_wa/widgets/rules_card.dart';
import 'package:auto_reply_wa/widgets/stats_badge.dart';
import 'package:flutter/material.dart';

import '../widgets/permission_banner.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final RulesService _svc = RulesService();
  final ProService _pro = ProService();
  List<AutoReplyRule> _rules = [];
  bool _serviceEnabled = false;
  bool _hasPermission = false;
  bool _isPro = false;
  int _totalTriggers = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _listenTriggers();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _listenTriggers() {
    NotificationBridgeService.triggerEvents.listen((event) {
      final keyword = event['keyword'] as String? ?? '';
      final ruleId = _rules
          .firstWhere(
            (r) => r.keyword.toLowerCase() == keyword.toLowerCase(),
            orElse: () => _rules.first,
          )
          .id;
      _svc.incrementTrigger(ruleId);
      setState(() => _totalTriggers++);
    });
  }

  Future<void> _load() async {
    final rules = await _svc.getRules();
    final enabled = await _svc.isServiceEnabled();
    final triggers = await _svc.getTotalTriggers();
    final isPro = await _pro.isPro();
    await _checkPermission();
    setState(() {
      _rules = rules;
      _serviceEnabled = enabled;
      _totalTriggers = triggers;
      _isPro = isPro;
      _loading = false;
    });
  }

  Future<void> _checkPermission() async {
    final has = await NotificationBridgeService.hasNotificationPermission();
    setState(() => _hasPermission = has);
  }

  Future<void> _toggleService(bool val) async {
    if (val && !_hasPermission) {
      await NotificationBridgeService.openNotificationSettings();
      return;
    }
    await _svc.setServiceEnabled(val);
    await NotificationBridgeService.setServiceActive(val);
    final activeRules = _rules
        .where((r) => r.isActive)
        .map((r) => r.toMap())
        .toList();
    await NotificationBridgeService.updateRules(activeRules);
    setState(() => _serviceEnabled = val);
  }

  Future<void> _toggleRule(AutoReplyRule rule, bool val) async {
    await _svc.toggleRule(rule.id, val);
    await _load();
  }

  Future<void> _deleteRule(AutoReplyRule rule) async {
    await _svc.deleteRule(rule.id);
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.surfaceVariant,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          content: const Text(
            'Rule deleted',
            style: TextStyle(color: AppTheme.textPrimary, fontFamily: 'Sora'),
          ),
        ),
      );
    }
  }

  Future<void> _openAddRule({AutoReplyRule? editRule}) async {
    // Freemium gate: can't add more than 3 without Pro
    if (editRule == null) {
      final canAdd = await _pro.canAddRule(_rules.length);
      if (!canAdd) {
        _showUpgradePrompt();
        return;
      }
    }
    final result = await Navigator.push<bool>(
      context,
      PageRouteBuilder(
        pageBuilder: (_, a, b) => AddRuleScreen(existingRule: editRule),
        transitionsBuilder: (_, a, b, child) => SlideTransition(
          position: Tween(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
          child: child,
        ),
      ),
    );
    if (result == true) await _load();
  }

  void _showUpgradePrompt() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Icon(
              Icons.lock_outline_rounded,
              color: AppTheme.warning,
              size: 36,
            ),
            const SizedBox(height: 12),
            const Text(
              'Rule Limit Reached',
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Free plan allows ${ProService.freeRuleLimit} rules. Upgrade to Pro for unlimited rules.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Sora',
                fontSize: 13,
                color: AppTheme.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.warning,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const UpgradeScreen()),
                  ).then((_) => _load());
                },
                child: const Text(
                  'Upgrade to Pro — ${ProService.proPrice}',
                  style: TextStyle(
                    fontFamily: 'Sora',
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _rules.where((r) => r.isActive).length;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppTheme.primary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.reply_all_rounded,
                color: AppTheme.primary,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Text('BizReply'),
            if (_isPro) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.warning.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'PRO',
                  style: TextStyle(
                    fontFamily: 'Sora',
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.warning,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(
              Icons.more_vert_rounded,
              color: AppTheme.textSecondary,
            ),
            color: AppTheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (val) {
              if (val == 'logs') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LogsScreen()),
                );
              } else if (val == 'hours') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const BusinessHoursScreen(),
                  ),
                );
              } else if (val == 'upgrade') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const UpgradeScreen()),
                ).then((_) => _load());
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'logs',
                child: _MenuItem(Icons.history_rounded, 'Activity Logs'),
              ),
              const PopupMenuItem(
                value: 'hours',
                child: _MenuItem(Icons.schedule_rounded, 'Business Hours'),
              ),
              if (!_isPro)
                const PopupMenuItem(
                  value: 'upgrade',
                  child: _MenuItem(
                    Icons.workspace_premium_rounded,
                    'Upgrade to Pro',
                    color: AppTheme.warning,
                  ),
                ),
            ],
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary),
            )
          : RefreshIndicator(
              color: AppTheme.primary,
              backgroundColor: AppTheme.surface,
              onRefresh: _load,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(child: _buildHeader(activeCount)),
                  if (!_hasPermission)
                    SliverToBoxAdapter(
                      child: PermissionBanner(
                        onTap: () =>
                            NotificationBridgeService.openNotificationSettings(),
                      ),
                    ),
                  if (!_isPro && _rules.length >= ProService.freeRuleLimit)
                    SliverToBoxAdapter(child: _buildFreeLimit()),
                  SliverToBoxAdapter(child: _buildStats()),
                  SliverToBoxAdapter(child: _buildSectionTitle()),
                  if (_rules.isEmpty)
                    SliverToBoxAdapter(child: _buildEmptyState())
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (ctx, i) => RuleCard(
                          rule: _rules[i],
                          onToggle: (val) => _toggleRule(_rules[i], val),
                          onEdit: () => _openAddRule(editRule: _rules[i]),
                          onDelete: () => _deleteRule(_rules[i]),
                        ),
                        childCount: _rules.length,
                      ),
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: 100)),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddRule(),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.black,
        elevation: 0,
        icon: const Icon(Icons.add_rounded, size: 22),
        label: const Text(
          'Add Rule',
          style: TextStyle(
            fontFamily: 'Sora',
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(int activeCount) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _serviceEnabled
              ? [
                  AppTheme.primary.withOpacity(0.15),
                  AppTheme.primaryDark.withOpacity(0.05),
                ]
              : [AppTheme.surface, AppTheme.surfaceVariant],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _serviceEnabled
              ? AppTheme.primary.withOpacity(0.3)
              : AppTheme.border,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _serviceEnabled ? 'Auto-Reply Active' : 'Auto-Reply Paused',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: _serviceEnabled
                        ? AppTheme.primary
                        : AppTheme.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _serviceEnabled
                      ? '$activeCount rule${activeCount != 1 ? 's' : ''} watching for messages'
                      : 'Enable to start auto-replying',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          Switch(value: _serviceEnabled, onChanged: _toggleService),
        ],
      ),
    );
  }

  Widget _buildFreeLimit() {
    return GestureDetector(
      onTap: _showUpgradePrompt,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.warning.withOpacity(0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.warning.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.workspace_premium_rounded,
              color: AppTheme.warning,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Free limit reached (${ProService.freeRuleLimit} rules). Tap to unlock unlimited.',
                style: const TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 12,
                  color: AppTheme.warning,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 12,
              color: AppTheme.warning,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStats() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          StatBadge(
            icon: Icons.bolt_rounded,
            label: 'Total Fired',
            value: '$_totalTriggers',
            color: AppTheme.warning,
          ),
          const SizedBox(width: 10),
          StatBadge(
            icon: Icons.list_alt_rounded,
            label: 'Rules',
            value: '${_rules.length}',
            color: AppTheme.primary,
          ),
          const SizedBox(width: 10),
          StatBadge(
            icon: Icons.toggle_on_rounded,
            label: 'Active',
            value: '${_rules.where((r) => r.isActive).length}',
            color: const Color(0xFF4FC3F7),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
      child: Row(
        children: [
          Text(
            'YOUR RULES',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
              fontSize: 11,
            ),
          ),
          const Spacer(),
          if (_rules.isNotEmpty)
            Text(
              '${_rules.length} total',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.add_comment_rounded,
              color: AppTheme.primary,
              size: 36,
            ),
          ),
          const SizedBox(height: 16),
          Text('No rules yet', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            'Add your first keyword → reply rule\nand let the app handle it automatically',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _MenuItem(this.icon, this.label, {this.color = AppTheme.textPrimary});
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(fontFamily: 'Sora', fontSize: 14, color: color),
        ),
      ],
    );
  }
}
