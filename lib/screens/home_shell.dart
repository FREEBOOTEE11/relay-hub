import 'package:material_ui/material_ui.dart';
import '../services/launcher_service.dart';
import '../state/app_controller.dart';
import '../widgets/common_widgets.dart';
import '../widgets/paste_reply_sheet.dart';
import '../widgets/project_editor_sheet.dart';
import 'agents_settings_screen.dart';
import 'auto_ai_screen.dart';
import 'handoff_screen.dart';
import 'projects_screen.dart';

class HomeShell extends StatefulWidget {
  final AppController controller;

  const HomeShell({super.key, required this.controller});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  int _settingsSegment = 0;

  @override
  void initState() {
    super.initState();
    _initIncomingShare();
  }

  Future<void> _initIncomingShare() async {
    final initial = await LauncherService.getInitialSharedText();
    if (initial != null && initial.trim().isNotEmpty && mounted) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _handleIncomingSharedText(initial),
      );
    }
    LauncherService.listenForSharedText((text) {
      if (mounted) _handleIncomingSharedText(text);
    });
  }

  Future<void> _handleIncomingSharedText(String sharedText) async {
    final c = widget.controller;
    final project = c.selectedProject;
    if (project == null) {
      showAppToast(
        context,
        c.isArabic
            ? 'أنشئ مشروعاً أولاً ثم استورد الرد'
            : 'Create a project first to import shared text',
      );
      return;
    }

    setState(() => _tab = 1);
    final res = await PasteReplySheet.show(
      context,
      project: project,
      agents: c.companionAgents,
      initialText: sharedText,
      isArabic: c.isArabic,
    );
    if (res == null) return;
    await c.importParsedReply(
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
    if (mounted) {
      showAppToast(
        context,
        c.isArabic
            ? 'تم استيراد النص المشارك وتحديث المشروع!'
            : 'Shared reply imported into project memory!',
      );
    }
  }

  Future<void> _createProject() async {
    final c = widget.controller;
    final res = await ProjectEditorSheet.show(context, isArabic: c.isArabic);
    if (res == null) return;
    await c.createProject(
      name: res['name'] as String,
      goal: res['goal'] as String,
      techStack: res['techStack'] as List<String>,
      rules: res['rules'] as String,
    );
    if (mounted) {
      showAppToast(
        context,
        c.isArabic ? 'تم إنشاء المشروع' : 'Project created',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final ar = c.isArabic;

    final screens = [
      ProjectsScreen(
        controller: c,
        onGoToHandoff: () => setState(() => _tab = 1),
      ),
      HandoffScreen(
        controller: c,
        onCreateProject: _createProject,
      ),
      AutoAiScreen(
        controller: c,
        onOpenApiSettings: () => setState(() {
          _settingsSegment = 1;
          _tab = 3;
        }),
      ),
      AgentsSettingsScreen(
        controller: c,
        initialSegment: _settingsSegment,
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.folder_outlined),
            selectedIcon: const Icon(Icons.folder_rounded),
            label: ar ? 'المشاريع' : 'Projects',
          ),
          NavigationDestination(
            icon: const Icon(Icons.swap_horiz_rounded),
            selectedIcon: const Icon(Icons.swap_horizontal_circle_rounded),
            label: ar ? 'التسليم' : 'Handoff',
          ),
          NavigationDestination(
            icon: const Icon(Icons.bolt_outlined),
            selectedIcon: const Icon(Icons.bolt_rounded),
            label: ar ? 'تلقائي' : 'Auto AI',
          ),
          NavigationDestination(
            icon: const Icon(Icons.smart_toy_outlined),
            selectedIcon: const Icon(Icons.smart_toy_rounded),
            label: ar ? 'الوكلاء' : 'Agents',
          ),
        ],
      ),
    );
  }
}
