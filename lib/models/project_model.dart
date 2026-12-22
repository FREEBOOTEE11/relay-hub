import 'dart:convert';

enum TaskStatus { todo, inProgress, done }

enum HandoffDensity { ultraCompact, balanced, full }

class ProjectTask {
  final String id;
  final String title;
  final String details;
  final TaskStatus status;
  final String? lastAgentName;
  final DateTime createdAt;

  const ProjectTask({
    required this.id,
    required this.title,
    this.details = '',
    this.status = TaskStatus.todo,
    this.lastAgentName,
    required this.createdAt,
  });

  ProjectTask copyWith({
    String? title,
    String? details,
    TaskStatus? status,
    String? lastAgentName,
  }) {
    return ProjectTask(
      id: id,
      title: title ?? this.title,
      details: details ?? this.details,
      status: status ?? this.status,
      lastAgentName: lastAgentName ?? this.lastAgentName,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'details': details,
        'status': status.name,
        'lastAgentName': lastAgentName,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ProjectTask.fromJson(Map<String, dynamic> json) {
    final statusStr = json['status'] as String? ?? 'todo';
    return ProjectTask(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      details: json['details'] as String? ?? '',
      status: TaskStatus.values.firstWhere(
        (e) => e.name == statusStr,
        orElse: () => TaskStatus.todo,
      ),
      lastAgentName: json['lastAgentName'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class ProjectSnippet {
  final String id;
  final String pathOrLabel;
  final String content;
  final bool includeInHandoff;
  final DateTime updatedAt;

  const ProjectSnippet({
    required this.id,
    required this.pathOrLabel,
    required this.content,
    this.includeInHandoff = true,
    required this.updatedAt,
  });

  ProjectSnippet copyWith({
    String? pathOrLabel,
    String? content,
    bool? includeInHandoff,
    DateTime? updatedAt,
  }) {
    return ProjectSnippet(
      id: id,
      pathOrLabel: pathOrLabel ?? this.pathOrLabel,
      content: content ?? this.content,
      includeInHandoff: includeInHandoff ?? this.includeInHandoff,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'pathOrLabel': pathOrLabel,
        'content': content,
        'includeInHandoff': includeInHandoff,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory ProjectSnippet.fromJson(Map<String, dynamic> json) => ProjectSnippet(
        id: json['id'] as String? ?? '',
        pathOrLabel: json['pathOrLabel'] as String? ?? 'snippet',
        content: json['content'] as String? ?? '',
        includeInHandoff: json['includeInHandoff'] as bool? ?? true,
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class HandoffEntry {
  final String id;
  final String agentId;
  final String agentName;
  final String direction; // 'sent' | 'received' | 'failover'
  final String summary;
  final int estimatedTokens;
  final String? taskTitle;
  final DateTime timestamp;

  const HandoffEntry({
    required this.id,
    required this.agentId,
    required this.agentName,
    required this.direction,
    required this.summary,
    required this.estimatedTokens,
    this.taskTitle,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'agentId': agentId,
        'agentName': agentName,
        'direction': direction,
        'summary': summary,
        'estimatedTokens': estimatedTokens,
        'taskTitle': taskTitle,
        'timestamp': timestamp.toIso8601String(),
      };

  factory HandoffEntry.fromJson(Map<String, dynamic> json) => HandoffEntry(
        id: json['id'] as String? ?? '',
        agentId: json['agentId'] as String? ?? '',
        agentName: json['agentName'] as String? ?? 'Agent',
        direction: json['direction'] as String? ?? 'sent',
        summary: json['summary'] as String? ?? '',
        estimatedTokens: json['estimatedTokens'] as int? ?? 0,
        taskTitle: json['taskTitle'] as String?,
        timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
            DateTime.now(),
      );
}

class ProjectItem {
  final String id;
  final String name;
  final String goal;
  final List<String> techStack;
  final String rules; // Shared AGENTS.md constitution sent to every agent
  final String currentSummary; // Compact rolling memory of current state
  final List<String> decisions;
  final String? lastAgentName;
  final String? activeTaskId;
  final List<ProjectTask> tasks;
  final List<ProjectSnippet> snippets;
  final List<HandoffEntry> history;
  final DateTime updatedAt;
  final DateTime createdAt;

  const ProjectItem({
    required this.id,
    required this.name,
    required this.goal,
    this.techStack = const [],
    this.rules = '',
    this.currentSummary = '',
    this.decisions = const [],
    this.lastAgentName,
    this.activeTaskId,
    this.tasks = const [],
    this.snippets = const [],
    this.history = const [],
    required this.updatedAt,
    required this.createdAt,
  });

  ProjectTask? get activeTask {
    if (activeTaskId != null) {
      for (final task in tasks) {
        if (task.id == activeTaskId) return task;
      }
    }
    for (final task in tasks) {
      if (task.status == TaskStatus.inProgress) return task;
    }
    for (final task in tasks) {
      if (task.status == TaskStatus.todo) return task;
    }
    return null;
  }

  int get completedTaskCount =>
      tasks.where((t) => t.status == TaskStatus.done).length;

  double get progress =>
      tasks.isEmpty ? 0 : completedTaskCount / tasks.length;

  ProjectItem copyWith({
    String? name,
    String? goal,
    List<String>? techStack,
    String? rules,
    String? currentSummary,
    List<String>? decisions,
    String? lastAgentName,
    String? activeTaskId,
    bool clearActiveTask = false,
    List<ProjectTask>? tasks,
    List<ProjectSnippet>? snippets,
    List<HandoffEntry>? history,
    DateTime? updatedAt,
  }) {
    return ProjectItem(
      id: id,
      name: name ?? this.name,
      goal: goal ?? this.goal,
      techStack: techStack ?? this.techStack,
      rules: rules ?? this.rules,
      currentSummary: currentSummary ?? this.currentSummary,
      decisions: decisions ?? this.decisions,
      lastAgentName: lastAgentName ?? this.lastAgentName,
      activeTaskId: clearActiveTask ? null : (activeTaskId ?? this.activeTaskId),
      tasks: tasks ?? this.tasks,
      snippets: snippets ?? this.snippets,
      history: history ?? this.history,
      updatedAt: updatedAt ?? this.updatedAt,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'goal': goal,
        'techStack': techStack,
        'rules': rules,
        'currentSummary': currentSummary,
        'decisions': decisions,
        'lastAgentName': lastAgentName,
        'activeTaskId': activeTaskId,
        'tasks': tasks.map((e) => e.toJson()).toList(),
        'snippets': snippets.map((e) => e.toJson()).toList(),
        'history': history.map((e) => e.toJson()).toList(),
        'updatedAt': updatedAt.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory ProjectItem.fromJson(Map<String, dynamic> json) => ProjectItem(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? 'مشروع بدون اسم',
        goal: json['goal'] as String? ?? '',
        techStack: (json['techStack'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
        rules: json['rules'] as String? ?? '',
        currentSummary: json['currentSummary'] as String? ?? '',
        decisions: (json['decisions'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
        lastAgentName: json['lastAgentName'] as String?,
        activeTaskId: json['activeTaskId'] as String?,
        tasks: (json['tasks'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(ProjectTask.fromJson)
            .toList(),
        snippets: (json['snippets'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(ProjectSnippet.fromJson)
            .toList(),
        history: (json['history'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(HandoffEntry.fromJson)
            .toList(),
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
            DateTime.now(),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );

  static String encodeList(List<ProjectItem> items) =>
      jsonEncode(items.map((e) => e.toJson()).toList());

  static List<ProjectItem> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(ProjectItem.fromJson)
        .toList();
  }
}
