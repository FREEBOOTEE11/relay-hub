import 'package:material_ui/material_ui.dart';
import '../models/agent_model.dart';
import '../services/launcher_service.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/agent_editor_sheet.dart';
import '../widgets/common_widgets.dart';

class AgentsSettingsScreen extends StatefulWidget {
  final AppController controller;
  final int initialSegment;

  const AgentsSettingsScreen({
    super.key,
    required this.controller,
    this.initialSegment = 0,
  });

  @override
  State<AgentsSettingsScreen> createState() => _AgentsSettingsScreenState();
}

class _AgentsSettingsScreenState extends State<AgentsSettingsScreen> {
  late int _segment;

  @override
  void initState() {
    super.initState();
    _segment = widget.initialSegment;
  }

  @override
  void didUpdateWidget(covariant AgentsSettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSegment != widget.initialSegment) {
      _segment = widget.initialSegment;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final ar = c.isArabic;

    return Scaffold(
      appBar: AppBar(
        title: Text(ar ? 'الوكلاء والإعدادات' : 'Agents & Settings'),
        actions: [
          if (_segment != 2)
            IconButton(
              tooltip: ar ? 'إضافة وكيل مخصص' : 'Add custom agent',
              icon: const Icon(Icons.add_circle_outline_rounded),
              onPressed: () => _openAddAgent(context),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SegmentedButton<int>(
              segments: [
                ButtonSegment(
                  value: 0,
                  label: Text(ar ? 'الوكلاء' : 'Agents'),
                ),
                ButtonSegment(
                  value: 1,
                  label: Text(ar ? 'مفاتيح API' : 'Auto API'),
                ),
                ButtonSegment(
                  value: 2,
                  label: Text(ar ? 'الإعدادات' : 'Settings'),
                ),
              ],
              selected: {_segment},
              onSelectionChanged: (s) => setState(() => _segment = s.first),
            ),
          ),
          Expanded(
            child: switch (_segment) {
              0 => _buildAgentsList(context, c.companionAgents, isApi: false),
              1 => _buildAgentsList(context, c.apiAgents, isApi: true),
              _ => _buildPreferences(context),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAgentsList(
    BuildContext context,
    List<AgentProfile> list, {
    required bool isApi,
  }) {
    final c = widget.controller;
    final ar = c.isArabic;
    final cs = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: (isApi ? AppTheme.primaryIndigo : AppTheme.accentTeal)
                .withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: (isApi ? AppTheme.primaryIndigo : AppTheme.accentTeal)
                  .withValues(alpha: 0.3),
            ),
          ),
          child: Text(
            isApi
                ? (ar
                    ? 'هنا تُرتب مزوّدي الـ API الرسميين (BYOK) للتبديل التلقائي عند خطأ 429. المفاتيح تُحفظ على جهازك فقط.'
                    : 'Configure official free-tier/BYOK APIs for automatic failover on 429. Keys stay on your device only.')
                : (ar
                    ? 'كل الوكلاء المشهورة جاهزة بوضع التسليم الرسمي المجاني والقانوني (Copy + Open Official App/Site).'
                    : 'All famous agents are preconfigured in legal, free Handoff Mode.'),
            style: const TextStyle(fontSize: 12.2, height: 1.4),
          ),
        ),
        ...List.generate(list.length, (i) {
          final agent = list[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        AgentAvatarBadge(agent: agent, size: 42),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      agent.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  QuotaPill(agent: agent, isArabic: ar),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                ar ? agent.taglineAr : agent.taglineEn,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: cs.onSurface.withValues(alpha: 0.72),
                                ),
                              ),
                              if (isApi && agent.apiModel != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    '${agent.apiModel} • ${agent.hasApiKey || agent.isLocalEndpoint ? (ar ? "مُعدّ ✓" : "Configured ✓") : (ar ? "بدون مفتاح" : "No key")}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: agent.canCallApi
                                          ? AppTheme.successEmerald
                                          : AppTheme.warnAmber,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        IconButton(
                          tooltip: ar ? 'أولوية أعلى' : 'Move up',
                          icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                          onPressed: i == 0
                              ? null
                              : () => c.moveAgentPriority(agent.id, -1),
                        ),
                        IconButton(
                          tooltip: ar ? 'أولوية أقل' : 'Move down',
                          icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                          onPressed: i == list.length - 1
                              ? null
                              : () => c.moveAgentPriority(agent.id, 1),
                        ),
                        if (agent.effectiveQuotaStatus() == QuotaStatus.exhausted)
                          TextButton.icon(
                            icon: const Icon(Icons.restore_rounded, size: 16),
                            label: Text(ar ? 'إعادة تفعيل' : 'Reset'),
                            onPressed: () => c.setAgentQuotaStatus(
                              agent.id,
                              QuotaStatus.available,
                            ),
                          ),
                        const Spacer(),
                        if (!isApi)
                          TextButton(
                            onPressed: () =>
                                LauncherService.openExternalUrl(agent.webUrl),
                            child: Text(ar ? 'فتح' : 'Open'),
                          ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.settings_rounded, size: 15),
                          label: Text(ar ? 'إعداد' : 'Config'),
                          onPressed: () => _openEditAgent(context, agent),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          icon: const Icon(Icons.add_rounded),
          label: Text(
            isApi
                ? (ar ? 'إضافة مزوّد API مخصص' : 'Add Custom API')
                : (ar ? 'إضافة وكيل / موقع جديد' : 'Add Custom Agent'),
          ),
          onPressed: () => _openAddAgent(context),
        ),
      ],
    );
  }

  Widget _buildPreferences(BuildContext context) {
    final c = widget.controller;
    final s = c.settings;
    final ar = c.isArabic;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
      children: [
        Card(
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_rounded),
                title: Text(ar ? 'الوضع الداكن' : 'Dark mode'),
                value: s.isDarkMode,
                onChanged: (v) => c.updateSettings(s.copyWith(isDarkMode: v)),
              ),
              const Divider(),
              SwitchListTile(
                secondary: const Icon(Icons.translate_rounded),
                title: Text(ar ? 'واجهة عربية (RTL)' : 'Arabic RTL Interface'),
                value: s.isArabic,
                onChanged: (v) => c.updateSettings(s.copyWith(isArabic: v)),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.timer_rounded),
                title: Text(ar ? 'مدة الانتظار بعد نفاد الرصيد' : 'Quota cooldown'),
                subtitle: Text(
                  ar
                      ? '${s.defaultCooldownMinutes} دقيقة'
                      : '${s.defaultCooldownMinutes} minutes',
                ),
                trailing: DropdownButton<int>(
                  value: s.defaultCooldownMinutes,
                  underline: const SizedBox.shrink(),
                  items: const [15, 30, 60, 180, 360]
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text(m >= 60 ? '${m ~/ 60}h' : '${m}m'),
                        ),
                      )
                      .toList(),
                  onChanged: (m) {
                    if (m != null) {
                      c.updateSettings(s.copyWith(defaultCooldownMinutes: m));
                    }
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.download_rounded),
                title: Text(
                  ar
                      ? 'تصدير نسخة احتياطية (بدون مفاتيح API)'
                      : 'Export backup JSON (keys excluded)',
                ),
                onTap: () {
                  final json = c.exportBackup(includeApiKeys: false);
                  LauncherService.shareText(
                    json,
                    subject: 'Relay Hub Backup',
                  );
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.refresh_rounded),
                title: Text(
                  ar
                      ? 'إعادة تصفير حالة الرصيد لكل الوكلاء'
                      : 'Reset all agent cooldowns',
                ),
                onTap: () async {
                  for (final a in c.agents) {
                    if (a.effectiveQuotaStatus() != QuotaStatus.available) {
                      await c.setAgentQuotaStatus(a.id, QuotaStatus.available);
                    }
                  }
                  if (context.mounted) {
                    showAppToast(
                      context,
                      ar ? 'كل الوكلاء متاحون الآن' : 'All agents reset',
                    );
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ar ? 'عن Relay Hub (قانوني ومجاني)' : 'About Relay Hub',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  ar
                      ? 'Relay Hub لا يسحب بيانات أو يتجاوز حدود أي منصة. يستخدم روابط التطبيقات والمواقع الرسمية للتسليم السريع، والـ APIs الرسمية بمفاتيح المستخدم (BYOK) للتبديل التلقائي. كل مشاريعك ومفاتيحك محفوظة محلياً على جهازك فقط.'
                      : 'Relay Hub never scrapes or bypasses any service limits. It uses official sites/apps for Handoff Mode and official user-provided BYOK APIs for Auto Failover. All data stays locally on your device.',
                  style: const TextStyle(fontSize: 12.5, height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openEditAgent(BuildContext context, AgentProfile agent) {
    return AgentEditorSheet.show(
      context,
      existing: agent,
      defaultMode: agent.mode,
      isArabic: widget.controller.isArabic,
      onSave: widget.controller.saveAgent,
      onTest: agent.mode == AgentMode.api
          ? (draft) async {
              final res = await widget.controller.testApiAgent(draft);
              return res.reason;
            }
          : null,
      onDelete: agent.isCustom
          ? () => widget.controller.deleteCustomAgent(agent.id)
          : null,
    );
  }

  Future<void> _openAddAgent(BuildContext context) {
    return AgentEditorSheet.show(
      context,
      defaultMode: _segment == 1 ? AgentMode.api : AgentMode.companion,
      isArabic: widget.controller.isArabic,
      onSave: widget.controller.saveAgent,
      onTest: (draft) async {
        final res = await widget.controller.testApiAgent(draft);
        return res.reason;
      },
    );
  }
}
