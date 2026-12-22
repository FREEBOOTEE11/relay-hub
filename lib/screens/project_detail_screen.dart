import 'package:material_ui/material_ui.dart';
import '../models/project_model.dart';
import '../services/handoff_service.dart';
import '../services/launcher_service.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/project_editor_sheet.dart';

class ProjectDetailScreen extends StatelessWidget {
  final AppController controller;
  final String projectId;
  final VoidCallback onStartHandoff;

  const ProjectDetailScreen({
    super.key,
    required this.controller,
    required this.projectId,
    required this.onStartHandoff,
  });

  ProjectItem? _project() {
    for (final p in controller.projects) {
      if (p.id == projectId) return p;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final project = _project();
        final ar = controller.isArabic;

        if (project == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(
              child: Text(ar ? 'تم حذف المشروع' : 'Project deleted'),
            ),
          );
        }

        return DefaultTabController(
          length: 4,
          child: Scaffold(
            appBar: AppBar(
              title: Text(
                project.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              actions: [
                IconButton(
                  tooltip: ar ? 'مشاركة AGENTS.md' : 'Share AGENTS.md',
                  icon: const Icon(Icons.ios_share_rounded),
                  onPressed: () {
                    final md = HandoffService.buildAgentsMarkdown(project);
                    LauncherService.shareText(
                      md,
                      subject: '${project.name} - AGENTS.md',
                    );
                  },
                ),
                PopupMenuButton<String>(
                  onSelected: (value) async {
                    if (value == 'edit') {
                      final res = await ProjectEditorSheet.show(
                        context,
                        existing: project,
                        isArabic: ar,
                      );
                      if (res != null) {
                        await controller.updateProject(
                          project.copyWith(
                            name: res['name'] as String,
                            goal: res['goal'] as String,
                            techStack: res['techStack'] as List<String>,
                            rules: res['rules'] as String,
                          ),
                        );
                      }
                    } else if (value == 'delete') {
                      final ok = await _confirmDelete(context, ar);
                      if (ok == true) {
                        await controller.deleteProject(project.id);
                        if (context.mounted) Navigator.pop(context);
                      }
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          const Icon(Icons.edit_rounded, size: 18),
                          const SizedBox(width: 8),
                          Text(ar ? 'تعديل المشروع' : 'Edit project'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppTheme.dangerRose,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            ar ? 'حذف المشروع' : 'Delete project',
                            style: const TextStyle(color: AppTheme.dangerRose),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
              bottom: TabBar(
                isScrollable: false,
                tabs: [
                  Tab(text: ar ? 'الذاكرة' : 'Memory'),
                  Tab(text: ar ? 'المهام' : 'Tasks'),
                  Tab(text: ar ? 'مقتطفات' : 'Snippets'),
                  Tab(text: ar ? 'السجل' : 'History'),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _MemoryTab(controller: controller, project: project),
                _TasksTab(controller: controller, project: project),
                _SnippetsTab(controller: controller, project: project),
                _HistoryTab(controller: controller, project: project),
              ],
            ),
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  icon: const Icon(Icons.swap_horiz_rounded),
                  label: Text(
                    ar
                        ? 'تجهيز تسليم لوكيل آخر الآن'
                        : 'Prepare Handoff Packet',
                  ),
                  onPressed: onStartHandoff,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<bool?> _confirmDelete(BuildContext context, bool ar) {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(ar ? 'حذف المشروع؟' : 'Delete project?'),
        content: Text(
          ar
              ? 'سيتم حذف ذاكرة المشروع ومهامه وسجله من الجهاز.'
              : 'All memory, tasks, and history will be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(ar ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.dangerRose),
            onPressed: () => Navigator.pop(context, true),
            child: Text(ar ? 'حذف' : 'Delete'),
          ),
        ],
      ),
    );
  }
}

class _MemoryTab extends StatelessWidget {
  final AppController controller;
  final ProjectItem project;

  const _MemoryTab({required this.controller, required this.project});

  @override
  Widget build(BuildContext context) {
    final ar = controller.isArabic;
    final cs = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  title: ar ? 'الملخص الحالي المضغوط' : 'Compact Current State',
                  icon: Icons.psychology_rounded,
                  trailing: IconButton(
                    icon: const Icon(Icons.edit_rounded, size: 18),
                    onPressed: () => _editSummary(context),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  project.currentSummary.isEmpty
                      ? (ar
                          ? 'لا يوجد ملخص بعد. أضف أين توقفت ليبدأ الوكيل التالي فوراً.'
                          : 'No summary yet.')
                      : project.currentSummary,
                  style: const TextStyle(height: 1.5, fontSize: 13.5),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    MetricBadge(
                      icon: Icons.token_rounded,
                      label:
                          '~${HandoffService.estimateTokens(project.currentSummary)} tok',
                    ),
                    if (project.lastAgentName != null)
                      MetricBadge(
                        icon: Icons.smart_toy_rounded,
                        color: AppTheme.accentTeal,
                        label: project.lastAgentName!,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  title: ar ? 'قرارات المشروع المعتمدة' : 'Key Decisions',
                  icon: Icons.push_pin_rounded,
                  trailing: IconButton(
                    icon: const Icon(Icons.add_circle_rounded, size: 22),
                    onPressed: () => _addDecision(context),
                  ),
                ),
                if (project.decisions.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      ar
                          ? 'أضف قراراتك (مثل: استخدام Riverpod) حتى لا يخالفها أي Agent جديد.'
                          : 'Add key architectural decisions.',
                      style: TextStyle(color: cs.onSurface.withValues(alpha: 0.65)),
                    ),
                  )
                else
                  ...List.generate(project.decisions.length, (i) {
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 18,
                        color: AppTheme.accentTeal,
                      ),
                      title: Text(project.decisions[i]),
                      trailing: IconButton(
                        icon: const Icon(Icons.close_rounded, size: 17),
                        onPressed: () => controller.removeDecision(project.id, i),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  title: ar ? 'قواعد موحدة (AGENTS.md)' : 'Shared Rules (AGENTS.md)',
                  icon: Icons.gavel_rounded,
                  trailing: IconButton(
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    onPressed: () async {
                      await LauncherService.copyText(
                        HandoffService.buildAgentsMarkdown(project),
                      );
                      if (context.mounted) {
                        showAppToast(
                          context,
                          ar ? 'تم نسخ ملف AGENTS.md' : 'Copied AGENTS.md',
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  project.rules.isEmpty ? '-' : project.rules,
                  style: TextStyle(
                    height: 1.5,
                    fontSize: 13,
                    color: cs.onSurface.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _editSummary(BuildContext context) async {
    final ar = controller.isArabic;
    final ctrl = TextEditingController(text: project.currentSummary);
    final res = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(ar ? 'تحديث الملخص الحالي' : 'Update summary'),
        content: TextField(
          controller: ctrl,
          maxLines: 5,
          decoration: InputDecoration(
            hintText: ar ? 'أين توقفت في المشروع؟' : 'Where did you stop?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(ar ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            child: Text(ar ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
    if (res != null) {
      await controller.updateProject(project.copyWith(currentSummary: res));
    }
  }

  Future<void> _addDecision(BuildContext context) async {
    final ar = controller.isArabic;
    final ctrl = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(ar ? 'قرار تقني جديد' : 'Add decision'),
        content: TextField(
          controller: ctrl,
          maxLines: 2,
          decoration: InputDecoration(
            hintText: ar
                ? 'مثال: استخدام PostgreSQL بدلاً من MongoDB'
                : 'e.g. Use PostgreSQL instead of MongoDB',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(ar ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            child: Text(ar ? 'إضافة' : 'Add'),
          ),
        ],
      ),
    );
    if (res != null && res.isNotEmpty) {
      await controller.addDecision(project.id, res);
    }
  }
}

class _TasksTab extends StatelessWidget {
  final AppController controller;
  final ProjectItem project;

  const _TasksTab({required this.controller, required this.project});

  @override
  Widget build(BuildContext context) {
    final ar = controller.isArabic;
    final activeId = project.activeTask?.id;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.add_task_rounded),
          label: Text(ar ? 'إضافة مهمة جديدة' : 'Add Task'),
          onPressed: () => _addTask(context),
        ),
        const SizedBox(height: 12),
        if (project.tasks.isEmpty)
          EmptyStateCard(
            icon: Icons.checklist_rounded,
            title: ar ? 'لا توجد مهام بعد' : 'No tasks yet',
            subtitle: ar
                ? 'قسّم مشروعك لمهام صغيرة لتقليل استهلاك التوكن في كل تسليم.'
                : 'Break your project into small tasks to save tokens.',
          )
        else
          ...project.tasks.map((task) {
            final isDone = task.status == TaskStatus.done;
            final isActive = task.id == activeId;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: isActive
                        ? AppTheme.accentTeal
                        : Theme.of(context).colorScheme.outline,
                    width: isActive ? 1.5 : 1,
                  ),
                ),
                child: ListTile(
                  leading: Checkbox(
                    value: isDone,
                    onChanged: (v) => controller.setTaskStatus(
                      project.id,
                      task.id,
                      v == true ? TaskStatus.done : TaskStatus.todo,
                    ),
                  ),
                  title: Text(
                    task.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      decoration: isDone ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (task.details.isNotEmpty) Text(task.details),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        children: [
                          if (isActive)
                            Text(
                              ar ? '• المهمة النشطة للتسليم' : '• Active for handoff',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.accentTeal,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          if (task.lastAgentName != null)
                            Text(
                              '• ${task.lastAgentName}',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                        ],
                      ),
                    ],
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'active') {
                        controller.setActiveTask(project.id, task.id);
                      } else if (v == 'delete') {
                        controller.deleteTask(project.id, task.id);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'active',
                        child: Text(ar ? 'تعيين كنشطة' : 'Set active'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          ar ? 'حذف' : 'Delete',
                          style: const TextStyle(color: AppTheme.dangerRose),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Future<void> _addTask(BuildContext context) async {
    final ar = controller.isArabic;
    final titleCtrl = TextEditingController();
    final detailsCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(ar ? 'مهمة جديدة' : 'New Task'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: InputDecoration(
                labelText: ar ? 'عنوان المهمة' : 'Task title',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: detailsCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: ar ? 'تفاصيل مختصرة (اختياري)' : 'Details',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(ar ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(ar ? 'إضافة' : 'Add'),
          ),
        ],
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      await controller.addTask(
        project.id,
        titleCtrl.text.trim(),
        details: detailsCtrl.text.trim(),
      );
    }
  }
}

class _SnippetsTab extends StatelessWidget {
  final AppController controller;
  final ProjectItem project;

  const _SnippetsTab({required this.controller, required this.project});

  @override
  Widget build(BuildContext context) {
    final ar = controller.isArabic;
    final cs = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.code_rounded),
          label: Text(ar ? 'إضافة مقتطف كود أو diff' : 'Add Code Snippet / Diff'),
          onPressed: () => _addSnippet(context),
        ),
        const SizedBox(height: 12),
        if (project.snippets.isEmpty)
          EmptyStateCard(
            icon: Icons.code_off_rounded,
            title: ar ? 'لا توجد مقتطفات' : 'No snippets yet',
            subtitle: ar
                ? 'ارفق الملفات المتأثرة فقط أو آخر git diff حتى لا ترسل المشروع كله وتضيع التوكن.'
                : 'Attach only changed files or git diff to keep token usage low.',
          )
        else
          ...project.snippets.map((snip) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.insert_drive_file_outlined, size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              snip.pathOrLabel,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Switch(
                            value: snip.includeInHandoff,
                            onChanged: (_) => controller.toggleSnippetIncluded(
                              project.id,
                              snip.id,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 18),
                            onPressed: () =>
                                controller.deleteSnippet(project.id, snip.id),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: cs.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: cs.outline),
                        ),
                        child: Text(
                          snip.content,
                          maxLines: 7,
                          overflow: TextOverflow.ellipsis,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      MetricBadge(
                        icon: Icons.token_rounded,
                        label: '~${HandoffService.estimateTokens(snip.content)} tok',
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Future<void> _addSnippet(BuildContext context) async {
    final ar = controller.isArabic;
    final pathCtrl = TextEditingController();
    final codeCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(ar ? 'مقتطف ملف / git diff' : 'Add snippet'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: pathCtrl,
                decoration: InputDecoration(
                  labelText: ar ? 'مسار الملف أو الاسم' : 'File path / label',
                  hintText: 'lib/cart.dart',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: codeCtrl,
                maxLines: 6,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: ar ? 'الكود أو diff' : 'Code or diff',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(ar ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(ar ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
    if (ok == true && codeCtrl.text.trim().isNotEmpty) {
      await controller.addSnippet(project.id, pathCtrl.text, codeCtrl.text);
    }
  }
}

class _HistoryTab extends StatelessWidget {
  final AppController controller;
  final ProjectItem project;

  const _HistoryTab({required this.controller, required this.project});

  @override
  Widget build(BuildContext context) {
    final ar = controller.isArabic;
    final cs = Theme.of(context).colorScheme;

    if (project.history.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: EmptyStateCard(
          icon: Icons.history_rounded,
          title: ar ? 'السجل فارغ حالياً' : 'No handoffs yet',
          subtitle: ar
              ? 'كل مرة تبدّل بين Agent والتاني سيُحفظ سجل التسليم هنا تلقائياً.'
              : 'Every handoff and reply import will appear here.',
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: project.history.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final h = project.history[i];
        final isFailover = h.direction == 'failover';
        final isSent = h.direction == 'sent';
        final color = isFailover
            ? AppTheme.warnAmber
            : (isSent ? AppTheme.primaryIndigo : AppTheme.accentTeal);
        final icon = isFailover
            ? Icons.autorenew_rounded
            : (isSent ? Icons.upload_rounded : Icons.download_rounded);

        return Card(
          child: ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            title: Row(
              children: [
                Text(
                  h.agentName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                Text(
                  formatRelativeTime(h.timestamp, ar),
                  style: TextStyle(
                    fontSize: 11,
                    color: cs.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  h.summary,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '~${h.estimatedTokens} tok',
                  style: TextStyle(
                    fontSize: 11,
                    color: cs.onSurface.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
