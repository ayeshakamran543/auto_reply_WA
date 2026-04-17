import 'package:auto_reply_wa/app_theme/app_theme.dart';
import 'package:auto_reply_wa/services/business_hours_service.dart';
import 'package:flutter/material.dart';

import '../services/pro_service.dart';
import 'upgrade_screen.dart';

class BusinessHoursScreen extends StatefulWidget {
  const BusinessHoursScreen({super.key});
  @override
  State<BusinessHoursScreen> createState() => _BusinessHoursScreenState();
}

class _BusinessHoursScreenState extends State<BusinessHoursScreen> {
  final _svc = BusinessHoursService();
  final _pro = ProService();
  BusinessHours _hours = const BusinessHours();
  bool _loading = true;
  bool _isPro = false;
  bool _saving = false;

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final isPro = await _pro.isPro();
    final hours = await _svc.get();
    setState(() {
      _isPro = isPro;
      _hours = hours;
      _loading = false;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await _svc.save(_hours);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          content: const Text(
            'Business hours saved',
            style: TextStyle(
              color: Colors.black,
              fontFamily: 'Sora',
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }
    setState(() => _saving = false);
  }

  Future<void> _pickTime({required bool isStart}) async {
    final init = TimeOfDay(
      hour: isStart ? _hours.startHour : _hours.endHour,
      minute: isStart ? _hours.startMinute : _hours.endMinute,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: init,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppTheme.primary,
            surface: AppTheme.surface,
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _hours = _hours.copyWith(
          startHour: picked.hour,
          startMinute: picked.minute,
        );
      } else {
        _hours = _hours.copyWith(
          endHour: picked.hour,
          endMinute: picked.minute,
        );
      }
    });
  }

  void _toggleDay(int day) {
    final days = List<int>.from(_hours.activeDays);
    if (days.contains(day)) {
      if (days.length == 1) return; // must have at least one
      days.remove(day);
    } else {
      days.add(day);
      days.sort();
    }
    setState(() => _hours = _hours.copyWith(activeDays: days));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Business Hours'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary),
            )
          : !_isPro
          ? _ProGate()
          : _buildContent(),
    );
  }

  Widget _buildContent() {
    final isOpen = _hours.isOpen();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Status badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isOpen
                ? AppTheme.primary.withOpacity(0.1)
                : AppTheme.danger.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isOpen
                  ? AppTheme.primary.withOpacity(0.3)
                  : AppTheme.danger.withOpacity(0.3),
            ),
          ),
          child: Row(
            children: [
              Icon(
                isOpen
                    ? Icons.store_rounded
                    : Icons.store_mall_directory_outlined,
                size: 18,
                color: isOpen ? AppTheme.primary : AppTheme.danger,
              ),
              const SizedBox(width: 10),
              Text(
                isOpen
                    ? 'Currently within business hours'
                    : 'Currently outside business hours',
                style: TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isOpen ? AppTheme.primary : AppTheme.danger,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Time pickers
        _SectionLabel('OPENING HOURS'),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _TimeTile(
                label: 'Opens at',
                time: _hours.startLabel,
                onTap: () => _pickTime(isStart: true),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _TimeTile(
                label: 'Closes at',
                time: _hours.endLabel,
                onTap: () => _pickTime(isStart: false),
              ),
            ),
          ],
        ),

        const SizedBox(height: 24),

        // Day selector
        _SectionLabel('ACTIVE DAYS'),
        const SizedBox(height: 10),
        Row(
          children: List.generate(7, (i) {
            final day = i + 1;
            final active = _hours.activeDays.contains(day);
            return Expanded(
              child: GestureDetector(
                onTap: () => _toggleDay(day),
                child: Container(
                  margin: EdgeInsets.only(right: i < 6 ? 4 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: active
                        ? AppTheme.primary.withOpacity(0.15)
                        : AppTheme.surfaceVariant,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: active
                          ? AppTheme.primary.withOpacity(0.4)
                          : AppTheme.border,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _days[i],
                        style: TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: active
                              ? AppTheme.primary
                              : AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),

        const SizedBox(height: 24),

        _HintBox(
          icon: Icons.info_outline_rounded,
          text:
              'Rules marked "Business Hours Only" will not auto-reply outside these times.',
        ),

        const SizedBox(height: 32),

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
                : const Text(
                    'Save Hours',
                    style: TextStyle(
                      fontFamily: 'Sora',
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _TimeTile extends StatelessWidget {
  final String label;
  final String time;
  final VoidCallback onTap;
  const _TimeTile({
    required this.label,
    required this.time,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Sora',
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              time,
              style: const TextStyle(
                fontFamily: 'Sora',
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppTheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(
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

class _HintBox extends StatelessWidget {
  final IconData icon;
  final String text;
  const _HintBox({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppTheme.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontFamily: 'Sora',
                fontSize: 12,
                color: AppTheme.textSecondary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProGate extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.warning.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                color: AppTheme.warning,
                size: 36,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Pro Feature',
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Business hours filter is a Pro feature. Upgrade to control exactly when your auto-replies fire.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 13,
                color: AppTheme.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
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
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const UpgradeScreen()),
                ),
                child: const Text(
                  'Upgrade to Pro',
                  style: TextStyle(
                    fontFamily: 'Sora',
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
