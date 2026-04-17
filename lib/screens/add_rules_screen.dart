import 'package:auto_reply_wa/app_theme/app_theme.dart';
import 'package:auto_reply_wa/rules/auto_reply_rule.dart';
import 'package:auto_reply_wa/screens/upgrade_screen.dart';
import 'package:auto_reply_wa/services/pro_service.dart';
import 'package:auto_reply_wa/services/rules_services.dart';
import 'package:flutter/material.dart';

class AddRuleScreen extends StatefulWidget {
  final AutoReplyRule? existingRule;
  const AddRuleScreen({super.key, this.existingRule});

  @override
  State<AddRuleScreen> createState() => _AddRuleScreenState();
}

class _AddRuleScreenState extends State<AddRuleScreen> {
  final _keywordCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final RulesService _svc = RulesService();
  final ProService _pro = ProService();

  // Multiple replies
  List<TextEditingController> _replyCtrlList = [];

  bool _caseSensitive = false;
  bool _businessHoursOnly = false;
  int _delaySeconds = 0;
  int _cooldownMinutes = 5;
  bool _saving = false;
  bool _isPro = false;

  bool get _isEdit => widget.existingRule != null;

  static const _templates = [
    {
      'label': 'Price Inquiry',
      'keyword': 'price',
      'reply':
          'Hi! Thank you for your interest 😊\nPlease DM us for the complete price list. We have great deals!',
    },
    {
      'label': 'Location',
      'keyword': 'location',
      'reply':
          'We are located in DHA Phase 6, Lahore 📍\nGoogle Maps: [paste your link here]',
    },
    {
      'label': 'Timing',
      'keyword': 'timing',
      'reply': 'Our hours are:\n🕙 10:00 AM – 10:00 PM\n📅 Monday – Saturday',
    },
    {
      'label': 'Available',
      'keyword': 'available',
      'reply':
          'Yes, it is available! ✅\nPlease confirm quickly — stock is limited.',
    },
    {
      'label': 'Delivery',
      'keyword': 'delivery',
      'reply':
          '🚚 We deliver all over Pakistan!\nDelivery time: 2-4 working days\nCharges: Rs.200 flat',
    },
    {
      'label': 'COD',
      'keyword': 'cod',
      'reply':
          'Yes, Cash on Delivery is available 💸\nSimply order and pay when it arrives!',
    },
  ];

  @override
  void initState() {
    super.initState();
    _checkPro();
    if (_isEdit) {
      _keywordCtrl.text = widget.existingRule!.keyword;
      _caseSensitive = widget.existingRule!.caseSensitive;
      _businessHoursOnly = widget.existingRule!.useBusinessHoursOnly;
      _delaySeconds = widget.existingRule!.replyDelaySeconds;
      _cooldownMinutes = widget.existingRule!.cooldownMinutes;
      _replyCtrlList = widget.existingRule!.replies
          .map((r) => TextEditingController(text: r))
          .toList();
    }
    if (_replyCtrlList.isEmpty) {
      _replyCtrlList = [TextEditingController()];
    }
  }

  Future<void> _checkPro() async {
    final isPro = await _pro.isPro();
    setState(() => _isPro = isPro);
  }

  @override
  void dispose() {
    _keywordCtrl.dispose();
    for (final c in _replyCtrlList) {
      c.dispose();
    }
    super.dispose();
  }

  void _addReplyField() {
    if (!_isPro) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const UpgradeScreen()),
      ).then((_) => _checkPro());
      return;
    }
    setState(() => _replyCtrlList.add(TextEditingController()));
  }

  void _removeReplyField(int i) {
    if (_replyCtrlList.length <= 1) return;
    _replyCtrlList[i].dispose();
    setState(() => _replyCtrlList.removeAt(i));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final replies = _replyCtrlList
        .map((c) => c.text.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    if (replies.isEmpty) return;
    setState(() => _saving = true);
    try {
      final rule = AutoReplyRule(
        id: _isEdit ? widget.existingRule!.id : _svc.generateId(),
        keyword: _keywordCtrl.text.trim(),
        replies: replies,
        caseSensitive: _caseSensitive,
        useBusinessHoursOnly: _businessHoursOnly,
        replyDelaySeconds: _delaySeconds,
        cooldownMinutes: _cooldownMinutes,
        triggerCount: _isEdit ? widget.existingRule!.triggerCount : 0,
        createdAt: _isEdit ? widget.existingRule!.createdAt : DateTime.now(),
      );
      await _svc.saveRule(rule);
      if (mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _applyTemplate(Map<String, String> t) {
    _keywordCtrl.text = t['keyword']!;
    _replyCtrlList.first.text = t['reply']!;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Rule' : 'New Rule'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Templates ─────────────────────────────────
            if (!_isEdit) ...[
              _SectionLabel('QUICK TEMPLATES'),
              const SizedBox(height: 10),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _templates.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () =>
                        _applyTemplate(_templates[i].cast<String, String>()),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceVariant,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Text(
                        _templates[i]['label']!,
                        style: const TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 13,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],

            // ── Keyword ────────────────────────────────────
            _SectionLabel('TRIGGER KEYWORD'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _keywordCtrl,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontFamily: 'Sora',
              ),
              decoration: const InputDecoration(
                labelText: 'Keyword',
                hintText: 'e.g. price, location, delivery',
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: AppTheme.textSecondary,
                ),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Keyword is required';
                if (v.trim().length < 2) return 'At least 2 characters';
                return null;
              },
            ),
            const SizedBox(height: 20),

            // ── Replies ────────────────────────────────────
            Row(
              children: [
                const _SectionLabel('AUTO REPLY MESSAGES'),
                const Spacer(),
                if (_isPro)
                  GestureDetector(
                    onTap: _addReplyField,
                    child: const Row(
                      children: [
                        Icon(
                          Icons.add_circle_outline_rounded,
                          size: 14,
                          color: AppTheme.primary,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Add variant',
                          style: TextStyle(
                            fontFamily: 'Sora',
                            fontSize: 12,
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  GestureDetector(
                    onTap: _addReplyField,
                    child: const Row(
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 12,
                          color: AppTheme.warning,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Multi-reply (Pro)',
                          style: TextStyle(
                            fontFamily: 'Sora',
                            fontSize: 11,
                            color: AppTheme.warning,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            ...List.generate(
              _replyCtrlList.length,
              (i) => _ReplyField(
                controller: _replyCtrlList[i],
                index: i,
                total: _replyCtrlList.length,
                onRemove: () => _removeReplyField(i),
              ),
            ),
            const SizedBox(height: 20),

            // ── Options ────────────────────────────────────
            _SectionLabel('OPTIONS'),
            const SizedBox(height: 8),
            _OptionTile(
              icon: Icons.text_fields_rounded,
              title: 'Case sensitive',
              subtitle: 'Match exact casing',
              value: _caseSensitive,
              onChanged: (v) => setState(() => _caseSensitive = v),
            ),
            const SizedBox(height: 8),
            _OptionTile(
              icon: Icons.schedule_rounded,
              title: 'Business hours only',
              subtitle: 'Skip replies outside your set hours',
              value: _businessHoursOnly,
              isPro: !_isPro,
              onChanged: _isPro
                  ? (v) => setState(() => _businessHoursOnly = v)
                  : (_) => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const UpgradeScreen()),
                    ).then((_) => _checkPro()),
            ),

            const SizedBox(height: 20),

            // ── Delay ──────────────────────────────────────
            Row(
              children: [
                const _SectionLabel('REPLY DELAY'),
                if (!_isPro) ...[const SizedBox(width: 8), const _ProBadge()],
              ],
            ),
            const SizedBox(height: 10),
            AbsorbPointer(
              absorbing: !_isPro,
              child: Opacity(
                opacity: _isPro ? 1.0 : 0.4,
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Slider(
                            value: _delaySeconds.toDouble(),
                            min: 0,
                            max: 30,
                            divisions: 6,
                            activeColor: AppTheme.primary,
                            inactiveColor: AppTheme.border,
                            onChanged: (v) =>
                                setState(() => _delaySeconds = v.round()),
                          ),
                        ),
                        Container(
                          width: 56,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceVariant,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _delaySeconds == 0
                                ? 'Instant'
                                : '${_delaySeconds}s',
                            style: const TextStyle(
                              fontFamily: 'Sora',
                              fontSize: 11,
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                    const _HintText(
                      'A small delay makes replies feel more natural',
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // ── Cooldown ───────────────────────────────────
            _SectionLabel('SENDER COOLDOWN'),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Slider(
                    value: _cooldownMinutes.toDouble(),
                    min: 1,
                    max: 60,
                    divisions: 11,
                    activeColor: AppTheme.primary,
                    inactiveColor: AppTheme.border,
                    onChanged: (v) =>
                        setState(() => _cooldownMinutes = v.round()),
                  ),
                ),
                Container(
                  width: 56,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceVariant,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${_cooldownMinutes}m',
                    style: const TextStyle(
                      fontFamily: 'Sora',
                      fontSize: 11,
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
            const _HintText("Don't reply to same sender within this window"),

            const SizedBox(height: 32),

            // ── Save ───────────────────────────────────────
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.black,
                        ),
                      )
                    : Text(
                        _isEdit ? 'Save Changes' : 'Create Rule',
                        style: const TextStyle(
                          fontFamily: 'Sora',
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _ReplyField extends StatelessWidget {
  final TextEditingController controller;
  final int index;
  final int total;
  final VoidCallback onRemove;
  const _ReplyField({
    required this.controller,
    required this.index,
    required this.total,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (total > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Text(
                    'Variant ${index + 1}',
                    style: const TextStyle(
                      fontFamily: 'Sora',
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: onRemove,
                    child: const Text(
                      'Remove',
                      style: TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 11,
                        color: AppTheme.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          TextFormField(
            controller: controller,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontFamily: 'Sora',
              fontSize: 14,
            ),
            maxLines: 4,
            decoration: InputDecoration(
              hintText: index == 0
                  ? 'Type your auto-reply here...'
                  : 'Alternative reply (random pick)...',
              prefixIcon: Padding(
                padding: const EdgeInsets.only(bottom: 48),
                child: Icon(
                  index == 0
                      ? Icons.chat_bubble_outline_rounded
                      : Icons.shuffle_rounded,
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
            validator: index == 0
                ? (v) {
                    if (v == null || v.trim().isEmpty)
                      return 'Reply is required';
                    return null;
                  }
                : null,
          ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final bool isPro;
  final ValueChanged<bool> onChanged;
  const _OptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.isPro = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        title: Row(
          children: [
            Text(
              title,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontFamily: 'Sora',
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (isPro) ...[const SizedBox(width: 6), const _ProBadge()],
          ],
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontFamily: 'Sora',
            fontSize: 12,
          ),
        ),
        secondary: Icon(icon, color: AppTheme.textSecondary, size: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

class _ProBadge extends StatelessWidget {
  const _ProBadge();
  @override
  Widget build(BuildContext context) {
    return Container(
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
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: 'Sora',
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.5,
        color: AppTheme.textSecondary,
      ),
    );
  }
}

class _HintText extends StatelessWidget {
  final String text;
  const _HintText(this.text);
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.info_outline_rounded,
          size: 12,
          color: AppTheme.textSecondary,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: 'Sora',
              fontSize: 11,
              color: AppTheme.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
