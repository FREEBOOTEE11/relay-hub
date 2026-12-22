import 'package:material_ui/material_ui.dart';
import '../models/agent_model.dart';
import '../models/project_model.dart';
import '../services/handoff_service.dart';
import '../services/launcher_service.dart';
import '../theme/app_theme.dart';
import 'common_widgets.dart';

class PasteReplyResult {
  final AgentProfile? agent;
  final String rawReply;
  final String summary;
  final List<String> doneTasks;
  final List<String> nextTasks;
  final List<String> decisions;
  final bool markActiveTaskDone;
  final bool saveSnippet;
  final bool markAgentExhausted;
  final String? extractedSnippet;

  const PasteReplyResult({
    required this.agent,
    required this.rawReply,
    required this.summary,
    required this.doneTasks,
    required this.nextTasks,
    required this.decisions,
    required this.markActiveTaskDone,
    required this.saveSnippet,
    required this.markAgentExhausted,
    this.extractedSnippet,
  });
}

class PasteReplySheet extends StatefulWidget {
  final ProjectItem project;
  final List<AgentProfile> agents;
  final AgentProfile? initialAgent;
  final String? initialText;
  final bool isArabic;

  const PasteReplySheet({
    super.key,
    required this.project,
    required this.agents,
    this.initialAgent,
    this.initialText,
    required this.isArabic,
  });

  static Future<PasteReplyResult?> show(
    BuildContext context, {
    required ProjectItem project,
    required List<AgentProfile> agents,
    AgentProfile? initialAgent,
    String? initialText,
    required bool isArabic,
  }) {
    return showModalBottomSheet<PasteReplyResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => PasteReplySheet(
        project: project,
        agents: agents,
        initialAgent: initialAgent,
        initialText: initialText,
        isArabic: isArabic,
      ),
    );
  }

  @override
  State<PasteReplySheet> createState() => _PasteReplySheetState();
}

class _PasteReplySheetState extends State<PasteReplySheet> {
  late final TextEditingController _rawCtrl;
  late final TextEditingController _summaryCtrl;
  AgentProfile? _selectedAgent;
  ParsedReply _parsed = const ParsedReply(summary: '');
  bool _markActiveDone = false;
  bool _saveSnippet = false;
  bool _markExhausted = false;

  @override
  void initState() {
    super.initState();
    _selectedAgent = widget.initialAgent ??
        (widget.agents.isNotEmpty ? widget.agents.first : null);
    _rawCtrl = TextEditingController(text: widget.initialText ?? '');
    _summaryCtrl = TextEditingController();
    if (_rawCtrl.text.trim().isNotEmpty) {
      _analyze(_rawCtrl.text);
    }
  }

  @override
  void dispose() {
    _rawCtrl.dispose();
    _summaryCtrl.dispose();
    super.dispose();
  }

  void _analyze(String text) {
    final result = HandoffService.parseReply(text);
    setState(() {
      _parsed = result;
      _summaryCtrl.text = result.summary;
      _saveSnippet = result.extractedSnippet != null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ar = widget.isArabic;
    final cs = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: cs.outline,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      ar ? 'استيراد رد الوكيل وتحديث الذاكرة' : 'Import Agent Reply',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.content_paste_rounded, size: 18),
                    label: Text(ar ? 'لصق' : 'Paste'),
                    onPressed: () async {
                      final clip = await LauncherService.readClipboard();
                      if (clip.trim().isNotEmpty) {
                        _rawCtrl.text = clip;
                        _analyze(clip);
                      } else if (context.mounted) {
                        showAppToast(
                          context,
                          ar ? 'الحافظة فارغة' : 'Clipboard is empty',
                        );
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _selectedAgent?.id,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: ar ? 'الرد قادم من' : 'Reply from agent',
                ),
                items: widget.agents
                    .map(
                      (a) => DropdownMenuItem(
                        value: a.id,
                        child: Text(a.name),
                      ),
                    )
                    .toList(),
                onChanged: (id) {
                  setState(() {
                    _selectedAgent = widget.agents.firstWhere(
                      (a) => a.id == id,
                      orElse: () => widget.agents.first,
                    );
                  });
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _rawCtrl,
                maxLines: 5,
                onChanged: _analyze,
                decoration: InputDecoration(
                  labelText: ar
                      ? 'الصق رد Claude / ChatGPT / Manus / Gemini ...'
                      : 'Paste the agent reply here',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _summaryCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: ar
                      ? 'الملخص الجديد الذي سيُرسل للوكيل التالي'
                      : 'Compact summary for the next agent',
                  alignLabelWithHint: true,
                ),
              ),
              if (_parsed.completedTasks.isNotEmpty ||
                  _parsed.nextTasks.isNotEmpty ||
                  _parsed.decisions.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.accentTeal.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.accentTeal.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ar
                            ? 'تم استخراج عناصر تلقائياً (بدون استهلاك توكن):'
                            : 'Auto-extracted locally (0 tokens):',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          color: AppTheme.accentTeal,
                        ),
                      ),
                      if (_parsed.completedTasks.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '✅ ${ar ? "مكتمل" : "Done"}: ${_parsed.completedTasks.length}',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                      if (_parsed.nextTasks.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '⏭️ ${ar ? "مهام قادمة" : "Next"}: ${_parsed.nextTasks.length}',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                      if (_parsed.decisions.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '📌 ${ar ? "قرارات" : "Decisions"}: ${_parsed.decisions.length}',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              if (widget.project.activeTask != null)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: _markActiveDone,
                  title: Text(
                    ar
                        ? 'تعليم المهمة الحالية كمكتملة: ${widget.project.activeTask!.title}'
                        : 'Mark active task done: ${widget.project.activeTask!.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onChanged: (v) => setState(() => _markActiveDone = v ?? false),
                ),
              if (_parsed.extractedSnippet != null)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: _saveSnippet,
                  title: Text(
                    ar
                        ? 'حفظ أول بلوك كود كمقتطف للوكيل التالي'
                        : 'Save first code block as snippet',
                  ),
                  onChanged: (v) => setState(() => _saveSnippet = v ?? false),
                ),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: _markExhausted,
                title: Text(
                  ar
                      ? 'تحديد ${_selectedAgent?.name ?? "الوكيل"} كمنتهي الرصيد (Cooldown)'
                      : 'Mark ${_selectedAgent?.name ?? "agent"} out of quota',
                  style: const TextStyle(color: AppTheme.warnAmber),
                ),
                onChanged: (v) => setState(() => _markExhausted = v ?? false),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                icon: const Icon(Icons.auto_fix_high_rounded),
                label: Text(
                  ar ? 'تحديث ذاكرة المشروع' : 'Update Project Memory',
                ),
                onPressed: () {
                  if (_rawCtrl.text.trim().isEmpty &&
                      _summaryCtrl.text.trim().isEmpty) {
                    showAppToast(
                      context,
                      ar ? 'الصق الرد أو اكتب ملخصاً أولاً' : 'Paste a reply first',
                      isError: true,
                    );
                    return;
                  }
                  Navigator.pop(
                    context,
                    PasteReplyResult(
                      agent: _selectedAgent,
                      rawReply: _rawCtrl.text.trim(),
                      summary: _summaryCtrl.text.trim(),
                      doneTasks: _parsed.completedTasks,
                      nextTasks: _parsed.nextTasks,
                      decisions: _parsed.decisions,
                      markActiveTaskDone: _markActiveDone,
                      saveSnippet: _saveSnippet,
                      markAgentExhausted: _markExhausted,
                      extractedSnippet: _parsed.extractedSnippet,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
