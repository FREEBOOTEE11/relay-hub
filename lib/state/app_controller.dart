import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/agent_model.dart';
import '../models/app_settings.dart';
import '../models/chat_model.dart';
import '../models/project_model.dart';
import '../services/ai_router_service.dart';
import '../services/handoff_service.dart';
import '../services/storage_service.dart';

class AppController extends ChangeNotifier {
  final StorageService _storage;
  final AiRouterService _router;
  final _uuid = const Uuid();

  bool isLoading = true;
  bool isSendingAutoChat = false;

  List<AgentProfile> agents = [];
  List<ProjectItem> projects = [];
  List<AutoChatMessage> chatMessages = [];
  AppSettings settings = const AppSettings();

  AppController({
    StorageService? storage,
    AiRouterService? router,
  })  : _storage = storage ?? StorageService(),
        _router = router ?? AiRouterService();

  bool get isArabic => settings.isArabic;

  List<AgentProfile> get companionAgents =>
      agents.where((a) => a.mode == AgentMode.companion).toList()
        ..sort((a, b) => a.priority.compareTo(b.priority));

  List<AgentProfile> get apiAgents =>
      agents.where((a) => a.mode == AgentMode.api).toList()
        ..sort((a, b) => a.priority.compareTo(b.priority));

  List<AgentProfile> get readyApiAgents =>
      apiAgents.where((a) => a.canCallApi).toList();

  ProjectItem? get selectedProject {
    if (projects.isEmpty) return null;
    if (settings.selectedProjectId != null) {
      for (final p in projects) {
        if (p.id == settings.selectedProjectId) return p;
      }
    }
    return projects.first;
  }

  AgentProfile? get recommendedNextCompanion {
    final list = companionAgents.where((a) => a.isEnabled).toList();
    if (list.isEmpty) return null;
    final available = list
        .where((a) => a.effectiveQuotaStatus() == QuotaStatus.available)
        .toList();
    if (available.isNotEmpty) return available.first;
    final low = list
        .where((a) => a.effectiveQuotaStatus() == QuotaStatus.low)
        .toList();
    if (low.isNotEmpty) return low.first;
    return list.first;
  }

  Future<void> init() async {
    isLoading = true;
    notifyListeners();

    agents = await _storage.loadAgents();
    projects = await _storage.loadProjects();
    settings = await _storage.loadSettings();
    chatMessages = await _storage.loadChatMessages();

    if (settings.selectedProjectId == null && projects.isNotEmpty) {
      settings = settings.copyWith(selectedProjectId: projects.first.id);
      await _storage.saveSettings(settings);
    }

    isLoading = false;
    notifyListeners();
  }

  // === Settings ===
  Future<void> updateSettings(AppSettings updated) async {
    settings = updated;
    notifyListeners();
    await _storage.saveSettings(settings);
  }

  Future<void> selectProject(String projectId) async {
    await updateSettings(settings.copyWith(selectedProjectId: projectId));
  }

  // === Projects ===
  Future<ProjectItem> createProject({
    required String name,
    required String goal,
    List<String> techStack = const [],
    String rules = '',
  }) async {
    final now = DateTime.now();
    final project = ProjectItem(
      id: _uuid.v4(),
      name: name.trim(),
      goal: goal.trim(),
      techStack: techStack.where((e) => e.trim().isNotEmpty).toList(),
      rules: rules.trim().isNotEmpty
          ? rules.trim()
          : '- التزم بالكود النظيف وتجنب إعادة كتابة الملفات كاملة.\n- اختم الرد بملخص HANDOFF SUMMARY مختصر.',
      currentSummary: 'مشروع جديد جاهز للتخطيط والتنفيذ.',
      createdAt: now,
      updatedAt: now,
    );
    projects = [project, ...projects];
    settings = settings.copyWith(selectedProjectId: project.id);
    notifyListeners();
    await _storage.saveProjects(projects);
    await _storage.saveSettings(settings);
    return project;
  }

  Future<void> updateProject(ProjectItem updated) async {
    final idx = projects.indexWhere((p) => p.id == updated.id);
    if (idx == -1) return;
    projects = [...projects]
      ..[idx] = updated.copyWith(updatedAt: DateTime.now());
    notifyListeners();
    await _storage.saveProjects(projects);
  }

  Future<void> deleteProject(String projectId) async {
    projects = projects.where((p) => p.id != projectId).toList();
    if (settings.selectedProjectId == projectId) {
      settings = AppSettings(
        isDarkMode: settings.isDarkMode,
        isArabic: settings.isArabic,
        defaultDensity: settings.defaultDensity,
        includeReplyTemplate: settings.includeReplyTemplate,
        attachProjectMemoryInAutoChat: settings.attachProjectMemoryInAutoChat,
        defaultCooldownMinutes: settings.defaultCooldownMinutes,
        selectedProjectId: projects.isNotEmpty ? projects.first.id : null,
      );
      await _storage.saveSettings(settings);
    }
    notifyListeners();
    await _storage.saveProjects(projects);
  }

  Future<void> addTask(String projectId, String title, {String details = ''}) async {
    final project = _findProject(projectId);
    if (project == null) return;
    final task = ProjectTask(
      id: _uuid.v4(),
      title: title.trim(),
      details: details.trim(),
      status: TaskStatus.todo,
      createdAt: DateTime.now(),
    );
    await updateProject(
      project.copyWith(
        tasks: [...project.tasks, task],
        activeTaskId: project.activeTaskId ?? task.id,
      ),
    );
  }

  Future<void> setTaskStatus(
      String projectId, String taskId, TaskStatus status) async {
    final project = _findProject(projectId);
    if (project == null) return;
    final updatedTasks = project.tasks
        .map((t) => t.id == taskId ? t.copyWith(status: status) : t)
        .toList();
    await updateProject(project.copyWith(tasks: updatedTasks));
  }

  Future<void> setActiveTask(String projectId, String taskId) async {
    final project = _findProject(projectId);
    if (project == null) return;
    final updatedTasks = project.tasks
        .map((t) => t.id == taskId && t.status == TaskStatus.todo
            ? t.copyWith(status: TaskStatus.inProgress)
            : t)
        .toList();
    await updateProject(
      project.copyWith(
        activeTaskId: taskId,
        tasks: updatedTasks,
      ),
    );
  }

  Future<void> deleteTask(String projectId, String taskId) async {
    final project = _findProject(projectId);
    if (project == null) return;
    final remaining = project.tasks.where((t) => t.id != taskId).toList();
    await updateProject(
      project.copyWith(
        tasks: remaining,
        clearActiveTask: project.activeTaskId == taskId,
      ),
    );
  }

  Future<void> addDecision(String projectId, String decision) async {
    final project = _findProject(projectId);
    if (project == null || decision.trim().isEmpty) return;
    await updateProject(
      project.copyWith(decisions: [decision.trim(), ...project.decisions]),
    );
  }

  Future<void> removeDecision(String projectId, int index) async {
    final project = _findProject(projectId);
    if (project == null || index < 0 || index >= project.decisions.length) return;
    final updated = [...project.decisions]..removeAt(index);
    await updateProject(project.copyWith(decisions: updated));
  }

  Future<void> addSnippet(
      String projectId, String pathOrLabel, String content) async {
    final project = _findProject(projectId);
    if (project == null || content.trim().isEmpty) return;
    final snip = ProjectSnippet(
      id: _uuid.v4(),
      pathOrLabel: pathOrLabel.trim().isEmpty ? 'snippet.txt' : pathOrLabel.trim(),
      content: content,
      includeInHandoff: true,
      updatedAt: DateTime.now(),
    );
    await updateProject(project.copyWith(snippets: [snip, ...project.snippets]));
  }

  Future<void> toggleSnippetIncluded(String projectId, String snippetId) async {
    final project = _findProject(projectId);
    if (project == null) return;
    final updated = project.snippets
        .map((s) => s.id == snippetId
            ? s.copyWith(includeInHandoff: !s.includeInHandoff)
            : s)
        .toList();
    await updateProject(project.copyWith(snippets: updated));
  }

  Future<void> deleteSnippet(String projectId, String snippetId) async {
    final project = _findProject(projectId);
    if (project == null) return;
    await updateProject(
      project.copyWith(
        snippets: project.snippets.where((s) => s.id != snippetId).toList(),
      ),
    );
  }

  // === Handoff Recording & Smart Import ===
  Future<void> recordHandoffSent({
    required ProjectItem project,
    required AgentProfile agent,
    required String prompt,
    ProjectTask? task,
  }) async {
    final tokens = HandoffService.estimateTokens(prompt);
    final entry = HandoffEntry(
      id: _uuid.v4(),
      agentId: agent.id,
      agentName: agent.name,
      direction: 'sent',
      summary: task != null
          ? 'تم تسليم المهمة: ${task.title}'
          : 'تم إرسال حزمة تسليم للمشروع',
      estimatedTokens: tokens,
      taskTitle: task?.title,
      timestamp: DateTime.now(),
    );

    await updateProject(
      project.copyWith(
        lastAgentName: agent.name,
        history: [entry, ...project.history].take(40).toList(),
      ),
    );

    await _updateAgent(
      agent.copyWith(totalHandoffs: agent.totalHandoffs + 1),
    );
  }

  Future<void> importParsedReply({
    required ProjectItem project,
    required AgentProfile? agent,
    required String rawReply,
    required String editedSummary,
    required List<String> doneTasksToAdd,
    required List<String> nextTasksToAdd,
    required List<String> decisionsToAdd,
    bool markActiveTaskDone = false,
    bool saveSnippet = false,
    bool markAgentExhausted = false,
    String? extractedSnippet,
  }) async {
    var tasks = [...project.tasks];

    if (markActiveTaskDone && project.activeTask != null) {
      final activeId = project.activeTask!.id;
      tasks = tasks
          .map((t) => t.id == activeId
              ? t.copyWith(
                  status: TaskStatus.done,
                  lastAgentName: agent?.name ?? t.lastAgentName,
                )
              : t)
          .toList();
    }

    final existingTitles = tasks.map((t) => t.title.toLowerCase()).toSet();

    for (final title in doneTasksToAdd) {
      final clean = title.trim();
      if (clean.isEmpty) continue;
      final matchIdx = tasks.indexWhere(
        (t) => t.title.toLowerCase().contains(clean.toLowerCase()),
      );
      if (matchIdx != -1) {
        tasks[matchIdx] = tasks[matchIdx].copyWith(
          status: TaskStatus.done,
          lastAgentName: agent?.name,
        );
      } else if (!existingTitles.contains(clean.toLowerCase())) {
        tasks.add(ProjectTask(
          id: _uuid.v4(),
          title: clean,
          status: TaskStatus.done,
          lastAgentName: agent?.name,
          createdAt: DateTime.now(),
        ));
        existingTitles.add(clean.toLowerCase());
      }
    }

    for (final title in nextTasksToAdd) {
      final clean = title.trim();
      if (clean.isEmpty || existingTitles.contains(clean.toLowerCase())) continue;
      tasks.add(ProjectTask(
        id: _uuid.v4(),
        title: clean,
        status: TaskStatus.todo,
        createdAt: DateTime.now(),
      ));
      existingTitles.add(clean.toLowerCase());
    }

    final mergedDecisions = [...project.decisions];
    for (final d in decisionsToAdd) {
      final clean = d.trim();
      if (clean.isNotEmpty && !mergedDecisions.contains(clean)) {
        mergedDecisions.insert(0, clean);
      }
    }

    final updatedSnippets = [...project.snippets];
    if (saveSnippet && extractedSnippet != null && extractedSnippet.trim().isNotEmpty) {
      updatedSnippets.insert(
        0,
        ProjectSnippet(
          id: _uuid.v4(),
          pathOrLabel: '${agent?.name ?? "agent"}_snippet.txt',
          content: extractedSnippet.trim(),
          includeInHandoff: true,
          updatedAt: DateTime.now(),
        ),
      );
    }

    final summaryText = editedSummary.trim().isNotEmpty
        ? editedSummary.trim()
        : project.currentSummary;

    final entry = HandoffEntry(
      id: _uuid.v4(),
      agentId: agent?.id ?? 'external',
      agentName: agent?.name ?? 'External AI',
      direction: 'received',
      summary: summaryText,
      estimatedTokens: HandoffService.estimateTokens(rawReply),
      taskTitle: project.activeTask?.title,
      timestamp: DateTime.now(),
    );

    final nextActive = tasks.firstWhere(
      (t) => t.status == TaskStatus.inProgress,
      orElse: () => tasks.firstWhere(
        (t) => t.status == TaskStatus.todo,
        orElse: () => ProjectTask(id: '', title: '', createdAt: DateTime.now()),
      ),
    );

    await updateProject(
      project.copyWith(
        currentSummary: summaryText,
        lastAgentName: agent?.name ?? project.lastAgentName,
        tasks: tasks,
        activeTaskId: nextActive.id.isNotEmpty ? nextActive.id : null,
        clearActiveTask: nextActive.id.isEmpty,
        decisions: mergedDecisions,
        snippets: updatedSnippets,
        history: [entry, ...project.history].take(40).toList(),
      ),
    );

    if (markAgentExhausted && agent != null) {
      await setAgentQuotaStatus(agent.id, QuotaStatus.exhausted);
    }
  }

  // === Agents & Quota Cooldowns ===
  Future<void> setAgentQuotaStatus(
    String agentId,
    QuotaStatus status, {
    int? cooldownMinutes,
  }) async {
    final idx = agents.indexWhere((a) => a.id == agentId);
    if (idx == -1) return;
    final mins = cooldownMinutes ?? settings.defaultCooldownMinutes;
    final current = agents[idx];
    final updated = status == QuotaStatus.exhausted
        ? current.copyWith(
            quotaStatus: QuotaStatus.exhausted,
            cooldownUntil: DateTime.now().add(Duration(minutes: mins)),
          )
        : current.copyWith(
            quotaStatus: status,
            clearCooldown: true,
          );
    await _updateAgent(updated);
  }

  Future<void> saveAgent(AgentProfile agent) async {
    final idx = agents.indexWhere((a) => a.id == agent.id);
    if (idx == -1) {
      agents = [...agents, agent];
    } else {
      agents = [...agents]..[idx] = agent;
    }
    notifyListeners();
    await _storage.saveAgents(agents);
  }

  Future<void> deleteCustomAgent(String agentId) async {
    agents = agents.where((a) => a.id != agentId || !a.isCustom).toList();
    notifyListeners();
    await _storage.saveAgents(agents);
  }

  Future<void> moveAgentPriority(String agentId, int delta) async {
    final idx = agents.indexWhere((a) => a.id == agentId);
    if (idx == -1) return;
    final target = agents[idx];
    final group = agents
        .where((a) => a.mode == target.mode)
        .toList()
      ..sort((a, b) => a.priority.compareTo(b.priority));
    final gIdx = group.indexWhere((a) => a.id == agentId);
    final newIdx = (gIdx + delta).clamp(0, group.length - 1);
    if (newIdx == gIdx) return;

    final item = group.removeAt(gIdx);
    group.insert(newIdx, item);

    final updatedMap = <String, int>{};
    for (var i = 0; i < group.length; i++) {
      updatedMap[group[i].id] = i + 1;
    }

    agents = agents
        .map((a) => updatedMap.containsKey(a.id)
            ? a.copyWith(priority: updatedMap[a.id])
            : a)
        .toList();
    notifyListeners();
    await _storage.saveAgents(agents);
  }

  Future<FailoverAttempt> testApiAgent(AgentProfile agent) =>
      _router.testConnection(agent);

  // === Auto-Switch API Chat ===
  Future<AutoChatResult> sendAutoMessage(String userPrompt) async {
    final cleanPrompt = userPrompt.trim();
    if (cleanPrompt.isEmpty) {
      return const AutoChatResult(succeeded: false, errorMessage: 'الرسالة فارغة');
    }

    final userMsg = AutoChatMessage(
      id: _uuid.v4(),
      isUser: true,
      text: cleanPrompt,
      estimatedTokens: HandoffService.estimateTokens(cleanPrompt),
      timestamp: DateTime.now(),
    );
    chatMessages = [...chatMessages, userMsg];
    isSendingAutoChat = true;
    notifyListeners();
    await _storage.saveChatMessages(chatMessages);

    String? systemContext;
    final project = selectedProject;
    if (settings.attachProjectMemoryInAutoChat && project != null) {
      systemContext = HandoffService.buildHandoffPacket(
        project: project,
        density: HandoffDensity.balanced,
        includeReplyTemplate: false,
        isArabic: settings.isArabic,
      );
    }

    final result = await _router.sendWithFailover(
      providers: apiAgents,
      prompt: cleanPrompt,
      systemContext: systemContext,
      recentHistory: chatMessages.take(chatMessages.length - 1).toList(),
    );

    // Put any quota-exhausted agents on cooldown automatically.
    for (final exhaustedId in result.exhaustedAgentIds) {
      final idx = agents.indexWhere((a) => a.id == exhaustedId);
      if (idx != -1) {
        final a = agents[idx];
        agents[idx] = a.copyWith(
          quotaStatus: QuotaStatus.exhausted,
          cooldownUntil: DateTime.now().add(
            Duration(minutes: settings.defaultCooldownMinutes),
          ),
          totalFailovers: a.totalFailovers + 1,
        );
      }
    }
    if (result.exhaustedAgentIds.isNotEmpty) {
      await _storage.saveAgents(agents);
    }

    if (result.succeeded) {
      chatMessages = [
        ...chatMessages,
        AutoChatMessage(
          id: _uuid.v4(),
          isUser: false,
          text: result.text,
          agentId: result.usedAgentId,
          agentName: result.usedAgentName,
          agentColorValue: result.usedAgentColorValue,
          failovers: result.attempts,
          estimatedTokens: HandoffService.estimateTokens(result.text),
          timestamp: DateTime.now(),
        ),
      ];

      if (project != null && result.usedAgentId != null) {
        final entry = HandoffEntry(
          id: _uuid.v4(),
          agentId: result.usedAgentId!,
          agentName: result.usedAgentName ?? 'Auto API',
          direction: result.attempts.length > 1 ? 'failover' : 'received',
          summary: HandoffService.parseReply(result.text).summary,
          estimatedTokens: HandoffService.estimateTokens(result.text),
          taskTitle: project.activeTask?.title,
          timestamp: DateTime.now(),
        );
        await updateProject(
          project.copyWith(
            lastAgentName: result.usedAgentName,
            history: [entry, ...project.history].take(40).toList(),
          ),
        );
      }
    } else {
      chatMessages = [
        ...chatMessages,
        AutoChatMessage(
          id: _uuid.v4(),
          isUser: false,
          text: result.errorMessage ?? 'تعذر الحصول على رد.',
          failovers: result.attempts,
          timestamp: DateTime.now(),
          isError: true,
        ),
      ];
    }

    isSendingAutoChat = false;
    notifyListeners();
    await _storage.saveChatMessages(chatMessages);
    return result;
  }

  Future<void> clearAutoChat() async {
    chatMessages = [];
    notifyListeners();
    await _storage.saveChatMessages(chatMessages);
  }

  String exportBackup({bool includeApiKeys = false}) =>
      _storage.exportBackupJson(
        projects: projects,
        agents: agents,
        settings: settings,
        includeApiKeys: includeApiKeys,
      );

  ProjectItem? _findProject(String id) {
    for (final p in projects) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<void> _updateAgent(AgentProfile updated) async {
    final idx = agents.indexWhere((a) => a.id == updated.id);
    if (idx == -1) return;
    agents = [...agents]..[idx] = updated;
    notifyListeners();
    await _storage.saveAgents(agents);
  }
}
