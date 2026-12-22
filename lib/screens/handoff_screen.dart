import 'package:material_ui/material_ui.dart';
import '../models/agent_model.dart';
import '../models/project_model.dart';
import '../services/handoff_service.dart';
import '../services/launcher_service.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/paste_reply_sheet.dart';

class HandoffScreen extends StatefulWidget {
  final AppController controller;
  final VoidCallback onCreateProject;

  const HandoffScreen({
    super.key,
    required this.controller,
    required this.onCreateProject,
  });

  @override
  State<HandoffScreen> createState() => _HandoffScreenState();
}

class _HandoffScreenState extends State<HandoffScreen> {
  final _noteCtrl = TextEditingController();
  late HandoffDensity _density;
  late bool _includeTemplate;
  String? _selectedAgentId;
  bool _showPromptPreview = false;

  @override
  void initState() {
    super.initState();
    _density = widget.controller.settings.defaultDensity;
    _includeTemplate = widget.controller.settings.includeReplyTemplate;
    _selectedAgentId = widget.controller.recommendedNextCompanion?.id;
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  AgentProfile? _resolvedAgent(List<AgentProfile> list) {
    if (list.isEmpty) return null;
    if (_selectedAgentId != null) {
      for (final a in list) {
        if (a.id == _selectedAgentId) return a;
      }
    }
    return widget.controller.recommendedNextCompanion ?? list.first;
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final ar = c.isArabic;
    final cs = Theme.of(context).colorScheme;
    final project = c.selectedProject;
    final companions = c.companionAgents.where((a) => a.isEnabled).toList();
    final targetAgent = _resolvedAgent(companions);

    if (project == null) {
      return Scaffold(
        appBar: AppBar(title: Text(ar ? 'التسليم الذكي' : 'Smart Handoff')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: EmptyStateCard(
              icon: Icons.swap_horiz_rounded,
              title: ar ? 'اختر أو أنشئ مشروعاً' : 'Create a project first',
              subtitle: ar
                  ? 'أنشئ مشروعك ليقوم Relay Hub بتجهيز حزم تسليم مضغوطة بين جميع الوكلاء.'
                  : 'Create a project to build compact handoff packets for any agent.',
              action: FilledButton.icon(
                icon: const Icon(Icons.add_rounded),
                label: Text(ar ? 'مشروع جديد' : 'New Project'),
                onPressed: widget.onCreateProject,
              ),
            ),
          ),
        ),
      );
    }

    final packet = HandoffService.buildHandoffPacket(
      project: project,
      density: _density,
      userNote: _noteCtrl.text,
      targetAgentName: targetAgent?.name,
      includeReplyTemplate: _includeTemplate,
      isArabic: ar,
    );
    final tokens = HandoffService.estimateTokens(packet);
    final activeTask = project.activeTask;

    return Scaffold(
      appBar: AppBar(
        title: Text(ar ? 'التسليم الذكي (Handoff)' : 'Smart Handoff'),
        actions: [
          IconButton(
            tooltip: ar ? 'استيراد رد وكيل' : 'Import reply',
            icon: const Icon(Icons.content_paste_go_rounded),
            onPressed: () => _openPasteSheet(context, project, targetAgent),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 30),
        children: [
          // Project & active task selector
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: project.id,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: ar ? 'المشروع النشط' : 'Active project',
                      prefixIcon: const Icon(Icons.folder_rounded),
                    ),
                    items: c.projects
                        .map(
                          (p) => DropdownMenuItem(
                            value: p.id,
                            child: Text(
                              p.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (id) {
                      if (id != null) c.selectProject(id);
                    },
                  ),
                  if (project.tasks.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: activeTask?.id,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: ar ? 'المهمة الحالية' : 'Active task',
                        prefixIcon: const Icon(Icons.flag_rounded),
                      ),
                      items: project.tasks
                          .map(
                            (t) => DropdownMenuItem(
                              value: t.id,
                              child: Text(
                                '${t.status == TaskStatus.done ? "✅ " : ""}${t.title}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (taskId) {
                        if (taskId != null) {
                          c.setActiveTask(project.id, taskId);
                        }
                      },
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: _noteCtrl,
                    maxLines: 2,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: ar
                          ? 'طلب إضافي للوكيل (اختياري)'
                          : 'Extra instruction (optional)',
                      hintText: ar
                          ? 'مثال: ركّز على معالجة الأخطاء وقلّل الشرح'
                          : 'e.g. Focus on error handling only',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Token density controls
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          ar ? 'حجم السياق (لتوفير التوكن)' : 'Context density',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      MetricBadge(
                        icon: Icons.token_rounded,
                        color: tokens < 450
                            ? AppTheme.successEmerald
                            : (tokens < 1000
                                ? AppTheme.primaryIndigo
                                : AppTheme.warnAmber),
                        label: '~$tokens tok',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<HandoffDensity>(
                    segments: [
                      ButtonSegment(
                        value: HandoffDensity.ultraCompact,
                        label: Text(ar ? 'مختصر' : 'Compact'),
                      ),
                      ButtonSegment(
                        value: HandoffDensity.balanced,
                        label: Text(ar ? 'متوازن' : 'Balanced'),
                      ),
                      ButtonSegment(
                        value: HandoffDensity.full,
                        label: Text(ar ? 'شامل' : 'Full'),
                      ),
                    ],
                    selected: {_density},
                    onSelectionChanged: (s) {
                      setState(() => _density = s.first);
                    },
                  ),
                  const SizedBox(height: 4),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: _includeTemplate,
                    title: Text(
                      ar
                          ? 'إرفاق قالب ملخص التسليم في النهاية'
                          : 'Append structured reply template',
                      style: const TextStyle(fontSize: 13),
                    ),
                    onChanged: (v) => setState(() => _includeTemplate = v),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () =>
                        setState(() => _showPromptPreview = !_showPromptPreview),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            _showPromptPreview
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            size: 20,
                            color: cs.primary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _showPromptPreview
                                  ? (ar ? 'إخفاء معاينة الرسالة' : 'Hide preview')
                                  : (ar
                                      ? 'معاينة حزمة التسليم قبل النسخ'
                                      : 'Preview handoff packet'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: cs.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_showPromptPreview) ...[
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(maxHeight: 220),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cs.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: cs.outline),
                      ),
                      child: SingleChildScrollView(
                        child: SelectableText(
                          packet,
                          style: const TextStyle(fontSize: 12, height: 1.45),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Agent grid
          SectionHeader(
            title: ar
                ? 'اختر الـ Agent الذي سيكمل العمل'
                : 'Choose agent to continue',
            icon: Icons.smart_toy_rounded,
            trailing: Text(
              ar ? '${companions.length} وكيل' : '${companions.length}',
              style: TextStyle(
                color: cs.onSurface.withValues(alpha: 0.65),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.86,
            ),
            itemCount: companions.length,
            itemBuilder: (context, index) {
              final agent = companions[index];
              final isSelected = targetAgent?.id == agent.id;
              final exhausted =
                  agent.effectiveQuotaStatus() == QuotaStatus.exhausted;

              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => setState(() => _selectedAgentId = agent.id),
                onLongPress: () => _cycleQuotaStatus(context, agent),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected
                          ? Color(agent.colorValue)
                          : (exhausted
                              ? AppTheme.dangerRose.withValues(alpha: 0.45)
                              : cs.outline),
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Opacity(
                    opacity: exhausted ? 0.65 : 1,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AgentAvatarBadge(agent: agent, size: 38),
                        const SizedBox(height: 7),
                        Text(
                          agent.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: QuotaPill(agent: agent, isArabic: ar),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          Text(
            ar
                ? 'اضغط مطوّلاً على أي وكيل لتغيير حالته سريعاً (متاح / منخفض / خلص رصيده).'
                : 'Long-press any agent to cycle quota status.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              color: cs.onSurface.withValues(alpha: 0.58),
            ),
          ),
          const SizedBox(height: 16),

          // Primary CTA
          if (targetAgent != null) ...[
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Color(targetAgent.colorValue),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              icon: const Icon(Icons.open_in_new_rounded),
              label: Text(
                ar
                    ? 'نسخ حزمة التسليم وفتح ${targetAgent.name}'
                    : 'Copy Handoff & Open ${targetAgent.name}',
              ),
              onPressed: () async {
                await LauncherService.copyText(packet);
                await c.recordHandoffSent(
                  project: project,
                  agent: targetAgent,
                  prompt: packet,
                  task: activeTask,
                );
                final opened =
                    await LauncherService.openExternalUrl(targetAgent.webUrl);
                if (!context.mounted) return;
                showAppToast(
                  context,
                  opened
                      ? (ar
                          ? 'تم النسخ! الصق الرسالة داخل ${targetAgent.name} وكمّل شغلك.'
                          : 'Copied! Paste inside ${targetAgent.name}.')
                      : (ar
                          ? 'تم نسخ حزمة التسليم إلى الحافظة.'
                          : 'Copied handoff packet to clipboard.'),
                );
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: Text(ar ? 'نسخ فقط' : 'Copy only'),
                    onPressed: () async {
                      await LauncherService.copyText(packet);
                      if (context.mounted) {
                        showAppToast(
                          context,
                          ar ? 'تم النسخ (~$tokens tok)' : 'Copied (~$tokens tok)',
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.ios_share_rounded, size: 18),
                    label: Text(ar ? 'مشاركة' : 'Share'),
                    onPressed: () => LauncherService.shareText(
                      packet,
                      subject: 'Relay Hub - ${project.name}',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.content_paste_go_rounded, size: 19),
              label: Text(
                ar
                    ? 'رجّع الرد هنا لتحديث الذاكرة قبل التبديل التالي'
                    : 'Paste reply to update memory',
              ),
              onPressed: () => _openPasteSheet(context, project, targetAgent),
            ),
            const SizedBox(height: 6),
            TextButton.icon(
              icon: const Icon(
                Icons.block_rounded,
                size: 16,
                color: AppTheme.warnAmber,
              ),
              label: Text(
                ar
                    ? 'رصيد ${targetAgent.name} خلص؟ حدّده كمنتهي وانتقل للتالي'
                    : '${targetAgent.name} out of quota? Mark & switch',
                style: const TextStyle(color: AppTheme.warnAmber, fontSize: 12.5),
              ),
              onPressed: () async {
                await c.setAgentQuotaStatus(
                  targetAgent.id,
                  QuotaStatus.exhausted,
                );
                final next = c.recommendedNextCompanion;
                setState(() => _selectedAgentId = next?.id);
                if (context.mounted && next != null) {
                  showAppToast(
                    context,
                    ar
                        ? 'تم التحويل إلى ${next.name} تلقائياً'
                        : 'Switched to ${next.name}',
                  );
                }
              },
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _cycleQuotaStatus(
      BuildContext context, AgentProfile agent) async {
    final current = agent.effectiveQuotaStatus();
    final next = switch (current) {
      QuotaStatus.available => QuotaStatus.low,
      QuotaStatus.low => QuotaStatus.exhausted,
      QuotaStatus.exhausted => QuotaStatus.available,
    };
    await widget.controller.setAgentQuotaStatus(agent.id, next);
    if (context.mounted) {
      final ar = widget.controller.isArabic;
      final label = switch (next) {
        QuotaStatus.available => ar ? 'متاح' : 'Available',
        QuotaStatus.low => ar ? 'منخفض' : 'Low',
        QuotaStatus.exhausted => ar ? 'منتهي الرصيد' : 'Exhausted',
      };
      showAppToast(context, '${agent.name}: $label');
    }
  }

  Future<void> _openPasteSheet(
    BuildContext context,
    ProjectItem project,
    AgentProfile? initialAgent,
  ) async {
    final res = await PasteReplySheet.show(
      context,
      project: project,
      agents: widget.controller.companionAgents,
      initialAgent: initialAgent,
      isArabic: widget.controller.isArabic,
    );
    if (res == null) return;
    await widget.controller.importParsedReply(
      project: project,
      agent: res.agent,
      rawReply: res.rawReply,
      editedSummary: res.summary,
      doneTasksToAdd: res.doneTasks,
      nextTasksToAdd: res.nextTasks,
      decisionsToAdd: res.decisions,
      markActiveTaskDone: res.markActiveTaskDone,
      saveSnippet: res.saveSnippet,
      markAgentExhausted: res.markAgentExhausted,
      extractedSnippet: res.extractedSnippet,
    );
    if (res.markAgentExhausted) {
      setState(
        () => _selectedAgentId =
            widget.controller.recommendedNextCompanion?.id,
      );
    }
    if (context.mounted) {
      showAppToast(
        context,
        widget.controller.isArabic
            ? 'تم تحديث ذاكرة المشروع وجاهز للوكيل التالي!'
            : 'Project memory updated!',
      );
    }
  }
}
