import '../models/project_model.dart';

class ParsedReply {
  final String summary;
  final List<String> completedTasks;
  final List<String> nextTasks;
  final List<String> decisions;
  final String? extractedSnippet;

  const ParsedReply({
    required this.summary,
    this.completedTasks = const [],
    this.nextTasks = const [],
    this.decisions = const [],
    this.extractedSnippet,
  });

  bool get hasStructuredData =>
      completedTasks.isNotEmpty ||
      nextTasks.isNotEmpty ||
      decisions.isNotEmpty ||
      extractedSnippet != null;
}

class HandoffService {
  /// Rough, reliable token estimator for mixed Arabic + English + code.
  /// Arabic characters typically tokenize slightly heavier than ASCII (~2.5-3 chars/token).
  static int estimateTokens(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 0;

    int arabicChars = 0;
    int otherChars = 0;
    for (final rune in trimmed.runes) {
      if ((rune >= 0x0600 && rune <= 0x06FF) ||
          (rune >= 0x0750 && rune <= 0x077F) ||
          (rune >= 0x08A0 && rune <= 0x08FF)) {
        arabicChars++;
      } else {
        otherChars++;
      }
    }
    final estimate = (arabicChars / 2.6) + (otherChars / 4.0);
    return estimate.ceil();
  }

  /// Builds a compressed, ready-to-paste handoff packet for any AI agent.
  static String buildHandoffPacket({
    required ProjectItem project,
    required HandoffDensity density,
    ProjectTask? targetTask,
    String userNote = '',
    String? targetAgentName,
    String? previousAgentName,
    bool includeReplyTemplate = true,
    bool isArabic = true,
  }) {
    final buf = StringBuffer();
    final task = targetTask ?? project.activeTask;
    final fromAgent = previousAgentName ?? project.lastAgentName;

    if (isArabic) {
      buf.writeln('# تسليم مشروع — Relay Hub');
      buf.writeln(
        targetAgentName != null
            ? 'أنت الآن تستلم العمل مكان ${fromAgent ?? "الوكيل السابق"} لاستكمال المشروع مباشرة من نفس النقطة بدون إعادة شرح أو ضياع للسياق.'
            : 'استكمل هذا المشروع مباشرة من نفس النقطة بدون إعادة شرح أو ضياع للسياق.',
      );
      buf.writeln();
      buf.writeln('## المشروع: ${project.name}');
      if (project.goal.trim().isNotEmpty) {
        buf.writeln('**الهدف:** ${project.goal.trim()}');
      }
      if (project.techStack.isNotEmpty) {
        buf.writeln('**التقنيات:** ${project.techStack.join(', ')}');
      }
      if (project.currentSummary.trim().isNotEmpty) {
        buf.writeln();
        buf.writeln('## أين توقفنا (الملخص المضغوط)');
        buf.writeln(project.currentSummary.trim());
      }
      if (task != null) {
        buf.writeln();
        buf.writeln('## المهمة الحالية المطلوب تنفيذها الآن');
        buf.writeln('- **${task.title}**');
        if (task.details.trim().isNotEmpty) {
          buf.writeln('  التفاصيل: ${task.details.trim()}');
        }
      }
    } else {
      buf.writeln('# Project Handoff — Relay Hub');
      buf.writeln(
        targetAgentName != null
            ? 'You are taking over from ${fromAgent ?? "the previous agent"}. Continue directly from the current state without repeating completed work.'
            : 'Continue directly from the current state without repeating completed work.',
      );
      buf.writeln();
      buf.writeln('## Project: ${project.name}');
      if (project.goal.trim().isNotEmpty) {
        buf.writeln('**Goal:** ${project.goal.trim()}');
      }
      if (project.techStack.isNotEmpty) {
        buf.writeln('**Stack:** ${project.techStack.join(', ')}');
      }
      if (project.currentSummary.trim().isNotEmpty) {
        buf.writeln();
        buf.writeln('## Current State (Compact Summary)');
        buf.writeln(project.currentSummary.trim());
      }
      if (task != null) {
        buf.writeln();
        buf.writeln('## Active Task To Execute Now');
        buf.writeln('- **${task.title}**');
        if (task.details.trim().isNotEmpty) {
          buf.writeln('  Details: ${task.details.trim()}');
        }
      }
    }

    // Balanced & Full include rules, decisions, and selected snippets.
    if (density == HandoffDensity.balanced || density == HandoffDensity.full) {
      if (project.rules.trim().isNotEmpty) {
        buf.writeln();
        buf.writeln(isArabic ? '## قواعد المشروع (التزم بها)' : '## Project Rules');
        buf.writeln(project.rules.trim());
      }

      if (project.decisions.isNotEmpty) {
        buf.writeln();
        buf.writeln(isArabic ? '## قرارات سابقة معتمدة' : '## Key Decisions');
        final list = density == HandoffDensity.balanced
            ? project.decisions.take(6)
            : project.decisions;
        for (final d in list) {
          buf.writeln('- $d');
        }
      }

      final activeSnippets =
          project.snippets.where((s) => s.includeInHandoff).toList();
      if (activeSnippets.isNotEmpty) {
        buf.writeln();
        buf.writeln(
          isArabic ? '## ملفات / مقتطفات مرتبطة' : '## Relevant Files / Snippets',
        );
        final list = density == HandoffDensity.balanced
            ? activeSnippets.take(2)
            : activeSnippets;
        for (final s in list) {
          buf.writeln('### `${s.pathOrLabel}`');
          buf.writeln('```');
          final content = s.content.trim();
          if (density == HandoffDensity.balanced && content.length > 1400) {
            buf.writeln('${content.substring(0, 1400)}\n// ... (truncated)');
          } else {
            buf.writeln(content);
          }
          buf.writeln('```');
        }
      }
    }

    // Full adds remaining task board and recent history.
    if (density == HandoffDensity.full) {
      final remaining = project.tasks
          .where((t) => t.status != TaskStatus.done && t.id != task?.id)
          .toList();
      if (remaining.isNotEmpty) {
        buf.writeln();
        buf.writeln(isArabic ? '## مهام قادمة (للسياق فقط)' : '## Upcoming Tasks');
        for (final t in remaining) {
          buf.writeln('- [ ] ${t.title}');
        }
      }
      final done =
          project.tasks.where((t) => t.status == TaskStatus.done).toList();
      if (done.isNotEmpty) {
        buf.writeln();
        buf.writeln(isArabic ? '## مهام مكتملة (لا تعيدها)' : '## Completed Tasks');
        for (final t in done.take(8)) {
          buf.writeln('- [x] ${t.title}');
        }
      }
      if (project.history.isNotEmpty) {
        buf.writeln();
        buf.writeln(isArabic ? '## آخر التحويلات' : '## Recent Handoffs');
        for (final h in project.history.take(3)) {
          buf.writeln('- [${h.agentName}] ${h.summary}');
        }
      }
    }

    if (userNote.trim().isNotEmpty) {
      buf.writeln();
      buf.writeln(isArabic ? '## طلب المستخدم الإضافي' : '## Additional Request');
      buf.writeln(userNote.trim());
    }

    if (includeReplyTemplate) {
      buf.writeln();
      buf.writeln('---');
      if (isArabic) {
        buf.writeln(
          'مهم لتوفير التوكن ونقل السياق: في نهاية ردك أضف هذا القسم المختصر جداً لأنسخه إلى التطبيق والوكيل التالي:',
        );
      } else {
        buf.writeln(
          'Important for low-token handoff: end your reply with this short structured block so Relay Hub can update project memory:',
        );
      }
      buf.writeln('```');
      buf.writeln('### HANDOFF SUMMARY');
      buf.writeln('<2-3 concise lines of what changed and current state>');
      buf.writeln('### DONE');
      buf.writeln('- <completed task if any>');
      buf.writeln('### NEXT');
      buf.writeln('- <next task to do>');
      buf.writeln('### DECISIONS');
      buf.writeln('- <new technical decision if any>');
      buf.writeln('```');
    }

    return buf.toString().trim();
  }

  /// Generates a clean AGENTS.md markdown document for GitHub or external IDEs.
  static String buildAgentsMarkdown(ProjectItem project) {
    final buf = StringBuffer();
    buf.writeln('# ${project.name}');
    buf.writeln();
    buf.writeln('## Goal');
    buf.writeln(project.goal.isEmpty ? '-' : project.goal);
    buf.writeln();
    if (project.techStack.isNotEmpty) {
      buf.writeln('## Tech Stack');
      buf.writeln(project.techStack.map((e) => '- $e').join('\n'));
      buf.writeln();
    }
    buf.writeln('## Rules');
    buf.writeln(project.rules.isEmpty ? '- Keep code clean and concise.' : project.rules);
    buf.writeln();
    buf.writeln('## Current State');
    buf.writeln(project.currentSummary.isEmpty ? '-' : project.currentSummary);
    buf.writeln();
    if (project.decisions.isNotEmpty) {
      buf.writeln('## Decisions');
      for (final d in project.decisions) {
        buf.writeln('- $d');
      }
      buf.writeln();
    }
    if (project.tasks.isNotEmpty) {
      buf.writeln('## Tasks');
      for (final t in project.tasks) {
        final mark = t.status == TaskStatus.done ? 'x' : ' ';
        buf.writeln('- [$mark] ${t.title}');
      }
      buf.writeln();
    }
    return buf.toString().trim();
  }

  /// Locally parses an agent's reply without spending any AI tokens.
  static ParsedReply parseReply(String rawText) {
    final text = rawText.trim();
    if (text.isEmpty) {
      return const ParsedReply(summary: '');
    }

    String? summarySection;
    final doneTasks = <String>[];
    final nextTasks = <String>[];
    final decisions = <String>[];

    // Match structured headings emitted by our handoff reply template.
    final lines = text.split('\n');
    String currentSection = '';
    final summaryBuf = StringBuffer();

    final headingPattern = RegExp(r'^#{1,4}\s*(.+?)\s*:?\s*$');
    final bulletPattern = RegExp(r'^\s*[-*•]\s*(?:\[([ xX])\]\s*)?(.+?)\s*$');

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line == '```' || line.startsWith('```')) {
        continue;
      }
      final headingMatch = headingPattern.firstMatch(line);
      if (headingMatch != null) {
        final title = headingMatch.group(1)!.toLowerCase();
        if (title.contains('handoff summary') ||
            title.contains('ملخص التسليم') ||
            title == 'summary' ||
            title == 'ملخص') {
          currentSection = 'summary';
          continue;
        } else if (title.contains('done') ||
            title.contains('completed') ||
            title.contains('منجز') ||
            title.contains('مكتمل')) {
          currentSection = 'done';
          continue;
        } else if (title.contains('next') ||
            title.contains('todo') ||
            title.contains('التالي') ||
            title.contains('القادم')) {
          currentSection = 'next';
          continue;
        } else if (title.contains('decision') || title.contains('قرار')) {
          currentSection = 'decisions';
          continue;
        } else if (currentSection.isNotEmpty) {
          currentSection = '';
        }
      }

      if (currentSection == 'summary' && line.isNotEmpty) {
        summaryBuf.writeln(line);
        continue;
      }

      final bulletMatch = bulletPattern.firstMatch(rawLine);
      if (bulletMatch != null) {
        final checkbox = bulletMatch.group(1);
        final item = bulletMatch.group(2)!.trim();
        if (item.isEmpty || item.startsWith('<')) continue;

        if (currentSection == 'done' || checkbox == 'x' || checkbox == 'X') {
          doneTasks.add(item);
        } else if (currentSection == 'next' || checkbox == ' ') {
          nextTasks.add(item);
        } else if (currentSection == 'decisions') {
          decisions.add(item);
        }
      }
    }

    if (summaryBuf.isNotEmpty) {
      summarySection = summaryBuf.toString().trim();
    }

    // Extract first fenced code block if it looks substantive (and isn't just our template).
    String? snippet;
    final codeRegex = RegExp(r'```(?:[a-zA-Z0-9_+-]*)\n([\s\S]*?)```');
    for (final match in codeRegex.allMatches(text)) {
      final body = match.group(1)?.trim() ?? '';
      if (body.length > 25 &&
          !body.contains('### HANDOFF SUMMARY') &&
          !body.contains('<2-3 concise lines')) {
        snippet = body;
        break;
      }
    }

    // Graceful fallback summary if the external agent didn't include the heading.
    if (summarySection == null || summarySection.isEmpty) {
      final cleaned = text
          .replaceAll(RegExp(r'```[\s\S]*?```'), '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (cleaned.length <= 360) {
        summarySection = cleaned;
      } else {
        summarySection = '${cleaned.substring(0, 357)}...';
      }
    }

    return ParsedReply(
      summary: summarySection,
      completedTasks: doneTasks.toSet().toList(),
      nextTasks: nextTasks.toSet().toList(),
      decisions: decisions.toSet().toList(),
      extractedSnippet: snippet,
    );
  }
}
