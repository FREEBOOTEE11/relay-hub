import 'package:material_ui/material_ui.dart';
import '../models/project_model.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/project_editor_sheet.dart';
import 'project_detail_screen.dart';

class ProjectsScreen extends StatelessWidget {
  final AppController controller;
  final VoidCallback onGoToHandoff;

  const ProjectsScreen({
    super.key,
    required this.controller,
    required this.onGoToHandoff,
  });

  @override
  Widget build(BuildContext context) {
    final ar = controller.isArabic;
    final cs = Theme.of(context).colorScheme;
    final active = controller.selectedProject;
    final nextAgent = controller.recommendedNextCompanion;

    final availableCompanions = controller.companionAgents
        .where((a) => a.isEnabled && a.effectiveQuotaStatus().name == 'available')
        .length;
    final readyApis = controller.readyApiAgents.length;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primaryIndigo, AppTheme.accentTeal],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.swap_horiz_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Text('Relay Hub'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: ar ? 'مشروع جديد' : 'New project',
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: () => _createProject(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
        children: [
          // Hero status card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primaryIndigo.withValues(alpha: 0.92),
                  const Color(0xFF0F766E),
                ],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryIndigo.withValues(alpha: 0.28),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        ar ? 'مجاني وقانوني 100%' : '100% Free & Legal',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.hub_rounded,
                      color: Colors.white70,
                      size: 20,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  ar
                      ? 'بدّل بين الـ Agents بدون ما مشروعك يقف'
                      : 'Switch AI agents without losing context',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  ar
                      ? 'ذاكرة المشروع محفوظة هنا محلياً. لما رصيد وكيل يخلص، سلّم المهمة للوكيل الجاهز بضغطة زر.'
                      : 'Project memory stays local. Hand off smoothly to the next available agent whenever quota runs out.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _HeroStat(
                      label: ar
                          ? '$availableCompanions وكيل متاح'
                          : '$availableCompanions Agents Ready',
                    ),
                    _HeroStat(
                      label: ar
                          ? '$readyApis API تلقائي جاهز'
                          : '$readyApis Auto APIs',
                    ),
                    if (nextAgent != null)
                      _HeroStat(
                        label: ar
                            ? 'المقترح: ${nextAgent.name}'
                            : 'Next: ${nextAgent.name}',
                      ),
                  ],
                ),
                if (active != null) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF1E1B4B),
                      ),
                      icon: const Icon(Icons.bolt_rounded),
                      label: Text(
                        ar
                            ? 'متابعة «${active.name}» بالتسليم السريع'
                            : 'Continue "${active.name}"',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onPressed: onGoToHandoff,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionHeader(
            title: ar ? 'مشاريعك' : 'Your Projects',
            icon: Icons.folder_copy_rounded,
            trailing: Text(
              '${controller.projects.length}',
              style: TextStyle(
                color: cs.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 6),
          if (controller.projects.isEmpty)
            EmptyStateCard(
              icon: Icons.rocket_launch_rounded,
              title: ar ? 'ابدأ أول مشروع الآن' : 'Start your first project',
              subtitle: ar
                  ? 'أضف هدف المشروع وقواعده، وسيجهز لك التطبيق حزمة تسليم مضغوطة لأي Agent.'
                  : 'Create a project with shared memory and switch between agents effortlessly.',
              action: FilledButton.icon(
                icon: const Icon(Icons.add_rounded),
                label: Text(ar ? 'إنشاء مشروع' : 'Create Project'),
                onPressed: () => _createProject(context),
              ),
            )
          else
            ...controller.projects.map(
              (project) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ProjectCard(
                  project: project,
                  isSelected: active?.id == project.id,
                  isArabic: ar,
                  onTap: () async {
                    await controller.selectProject(project.id);
                    if (!context.mounted) return;
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProjectDetailScreen(
                          controller: controller,
                          projectId: project.id,
                          onStartHandoff: () {
                            Navigator.pop(context);
                            onGoToHandoff();
                          },
                        ),
                      ),
                    );
                  },
                  onContinue: () async {
                    await controller.selectProject(project.id);
                    onGoToHandoff();
                  },
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createProject(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(ar ? 'مشروع جديد' : 'New Project'),
      ),
    );
  }

  Future<void> _createProject(BuildContext context) async {
    final res = await ProjectEditorSheet.show(
      context,
      isArabic: controller.isArabic,
    );
    if (res == null) return;
    await controller.createProject(
      name: res['name'] as String,
      goal: res['goal'] as String,
      techStack: res['techStack'] as List<String>,
      rules: res['rules'] as String,
    );
    if (context.mounted) {
      showAppToast(
        context,
        controller.isArabic ? 'تم إنشاء المشروع' : 'Project created',
      );
    }
  }
}

class _HeroStat extends StatelessWidget {
  final String label;

  const _HeroStat({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  final ProjectItem project;
  final bool isSelected;
  final bool isArabic;
  final VoidCallback onTap;
  final VoidCallback onContinue;

  const _ProjectCard({
    required this.project,
    required this.isSelected,
    required this.isArabic,
    required this.onTap,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final activeTask = project.activeTask;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: isSelected ? cs.primary : cs.outline,
          width: isSelected ? 1.6 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      project.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  if (isSelected)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: cs.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isArabic ? 'نشط' : 'Active',
                        style: TextStyle(
                          color: cs.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              if (project.goal.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  project.goal,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.onSurface.withValues(alpha: 0.72),
                        height: 1.4,
                      ),
                ),
              ],
              if (project.techStack.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: project.techStack
                      .take(4)
                      .map(
                        (tech) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: cs.surface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: cs.outline),
                          ),
                          child: Text(
                            tech,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
              if (activeTask != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: cs.outline),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.play_arrow_rounded,
                        size: 18,
                        color: AppTheme.accentTeal,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          activeTask.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: project.progress,
                  minHeight: 6,
                  backgroundColor: cs.outline.withValues(alpha: 0.45),
                  valueColor: const AlwaysStoppedAnimation(AppTheme.accentTeal),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    isArabic
                        ? '${project.completedTaskCount}/${project.tasks.length} مهام'
                        : '${project.completedTaskCount}/${project.tasks.length} tasks',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: cs.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                  if (project.lastAgentName != null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isArabic
                            ? 'آخر وكيل: ${project.lastAgentName}'
                            : 'Last: ${project.lastAgentName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: cs.onSurface.withValues(alpha: 0.65),
                        ),
                      ),
                    ),
                  ] else
                    const Spacer(),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.swap_horiz_rounded, size: 17),
                    label: Text(isArabic ? 'تسليم' : 'Handoff'),
                    onPressed: onContinue,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
