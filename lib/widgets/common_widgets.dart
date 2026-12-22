import 'package:material_ui/material_ui.dart';
import '../models/agent_model.dart';
import '../theme/app_theme.dart';

class AgentAvatarBadge extends StatelessWidget {
  final AgentProfile agent;
  final double size;

  const AgentAvatarBadge({
    super.key,
    required this.agent,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    final bg = Color(agent.colorValue);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            bg,
            bg.withValues(alpha: 0.72),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.30),
        boxShadow: [
          BoxShadow(
            color: bg.withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        agent.shortCode,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.36,
          letterSpacing: -0.3,
        ),
      ),
    );
  }
}

class QuotaPill extends StatelessWidget {
  final AgentProfile agent;
  final bool isArabic;

  const QuotaPill({
    super.key,
    required this.agent,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final status = agent.effectiveQuotaStatus();
    final rem = agent.remainingCooldown();

    late final Color color;
    late final String label;
    late final IconData icon;

    switch (status) {
      case QuotaStatus.available:
        color = AppTheme.successEmerald;
        label = isArabic ? 'متاح' : 'Ready';
        icon = Icons.check_circle_rounded;
        break;
      case QuotaStatus.low:
        color = AppTheme.warnAmber;
        label = isArabic ? 'منخفض' : 'Low';
        icon = Icons.timelapse_rounded;
        break;
      case QuotaStatus.exhausted:
        color = AppTheme.dangerRose;
        if (rem != null) {
          final mins = rem.inMinutes + (rem.inSeconds % 60 > 0 ? 1 : 0);
          final timeStr = mins >= 60
              ? '${(mins / 60).floor()}h ${mins % 60}m'
              : '${mins}m';
          label = isArabic ? 'خلص ($timeStr)' : 'Out ($timeStr)';
        } else {
          label = isArabic ? 'انتهى' : 'Exhausted';
        }
        icon = Icons.block_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.38)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class MetricBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  const MetricBadge({
    super.key,
    required this.icon,
    required this.label,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: c),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: c,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final IconData? icon;

  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: cs.primary),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 30, color: cs.primary),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: cs.onSurface.withValues(alpha: 0.72),
                  ),
            ),
            if (action != null) ...[
              const SizedBox(height: 16),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

void showAppToast(BuildContext context, String message, {bool isError = false}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.dangerRose : null,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
}

String formatRelativeTime(DateTime time, bool isArabic) {
  final diff = DateTime.now().difference(time);
  if (diff.inSeconds < 60) {
    return isArabic ? 'الآن' : 'Just now';
  }
  if (diff.inMinutes < 60) {
    return isArabic ? 'منذ ${diff.inMinutes} د' : '${diff.inMinutes}m ago';
  }
  if (diff.inHours < 24) {
    return isArabic ? 'منذ ${diff.inHours} س' : '${diff.inHours}h ago';
  }
  return isArabic ? 'منذ ${diff.inDays} ي' : '${diff.inDays}d ago';
}
