import 'package:material_ui/material_ui.dart';
import '../models/chat_model.dart';
import '../services/launcher_service.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/paste_reply_sheet.dart';

class AutoAiScreen extends StatefulWidget {
  final AppController controller;
  final VoidCallback onOpenApiSettings;

  const AutoAiScreen({
    super.key,
    required this.controller,
    required this.onOpenApiSettings,
  });

  @override
  State<AutoAiScreen> createState() => _AutoAiScreenState();
}

class _AutoAiScreenState extends State<AutoAiScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty || widget.controller.isSendingAutoChat) return;
    _inputCtrl.clear();
    await widget.controller.sendAutoMessage(text);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final ar = c.isArabic;
    final cs = Theme.of(context).colorScheme;
    final readyApis = c.readyApiAgents;
    final project = c.selectedProject;

    return Scaffold(
      appBar: AppBar(
        title: Text(ar ? 'التبديل التلقائي (API)' : 'Auto-Failover AI'),
        actions: [
          if (c.chatMessages.isNotEmpty)
            IconButton(
              tooltip: ar ? 'مسح المحادثة' : 'Clear chat',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: c.clearAutoChat,
            ),
          IconButton(
            tooltip: ar ? 'إعدادات المفاتيح' : 'API settings',
            icon: const Icon(Icons.tune_rounded),
            onPressed: widget.onOpenApiSettings,
          ),
        ],
      ),
      body: Column(
        children: [
          // Live failover chain bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
            decoration: BoxDecoration(
              color: cs.surface,
              border: Border(bottom: BorderSide(color: cs.outline)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (readyApis.isEmpty)
                  Row(
                    children: [
                      const Icon(
                        Icons.key_off_rounded,
                        size: 18,
                        color: AppTheme.warnAmber,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          ar
                              ? 'أضف مفتاح API مجاني (Gemini / Groq / OpenRouter) للتبديل التلقائي عند نفاد الرصيد.'
                              : 'Add a free API key (Gemini / Groq / OpenRouter) for automatic failover.',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      TextButton(
                        onPressed: widget.onOpenApiSettings,
                        child: Text(ar ? 'إعداد' : 'Setup'),
                      ),
                    ],
                  )
                else ...[
                  SizedBox(
                    height: 30,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: readyApis.length,
                      separatorBuilder: (_, _) => const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(Icons.arrow_forward_rounded, size: 14),
                      ),
                      itemBuilder: (context, i) {
                        final a = readyApis[i];
                        final exhausted =
                            a.effectiveQuotaStatus().name == 'exhausted';
                        final color = exhausted
                            ? AppTheme.dangerRose
                            : Color(a.colorValue);
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: color.withValues(alpha: 0.45),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${i + 1}. ${a.name}${exhausted ? " (⏳)" : ""}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: color,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (project != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          Switch(
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            value: c.settings.attachProjectMemoryInAutoChat,
                            onChanged: (v) => c.updateSettings(
                              c.settings.copyWith(
                                attachProjectMemoryInAutoChat: v,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              ar
                                  ? 'إرفاق ذاكرة «${project.name}» تلقائياً'
                                  : 'Attach "${project.name}" memory',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),

          // Messages list
          Expanded(
            child: c.chatMessages.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      const SizedBox(height: 20),
                      EmptyStateCard(
                        icon: Icons.autorenew_rounded,
                        title: ar
                            ? 'تبديل تلقائي عند خطأ 429 أو نفاد الحصة'
                            : 'Automatic failover on 429 / Quota errors',
                        subtitle: ar
                            ? 'اكتب طلبك هنا. إذا انتهت حصة المزوّد الأول (مثلاً Gemini API)، ينتقل التطبيق فوراً للمزوّد الثاني (مثلاً Groq ثم OpenRouter) بنفس ذاكرة مشروعك.'
                            : 'If provider #1 hits quota limit (429), Relay Hub automatically switches to provider #2 using the same project memory.',
                        action: OutlinedButton.icon(
                          icon: const Icon(Icons.key_rounded),
                          label: Text(
                            ar
                                ? 'إضافة مفاتيح API المجانية'
                                : 'Add Free API Keys',
                          ),
                          onPressed: widget.onOpenApiSettings,
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                    itemCount: c.chatMessages.length,
                    itemBuilder: (context, i) {
                      final msg = c.chatMessages[i];
                      return _MessageBubble(
                        message: msg,
                        isArabic: ar,
                        onSaveToProject: (project != null && !msg.isUser && !msg.isError)
                            ? () => _importReplyToProject(context, msg)
                            : null,
                      );
                    },
                  ),
          ),

          if (c.isSendingAutoChat)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    ar
                        ? 'جاري الاتصال بسلسلة المزوّدين...'
                        : 'Routing through available APIs...',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ],
              ),
            ),

          // Input bar
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: BoxDecoration(
                color: cs.surface,
                border: Border(top: BorderSide(color: cs.outline)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputCtrl,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: ar
                            ? 'اسأل أو اطلب خطوة من مشروعك...'
                            : 'Ask or continue your project...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: c.isSendingAutoChat ? null : _send,
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _importReplyToProject(
    BuildContext context,
    AutoChatMessage msg,
  ) async {
    final c = widget.controller;
    final project = c.selectedProject;
    if (project == null) return;
    final matching = c.apiAgents.where((a) => a.id == msg.agentId).toList();
    final res = await PasteReplySheet.show(
      context,
      project: project,
      agents: c.apiAgents,
      initialAgent: matching.isNotEmpty ? matching.first : null,
      initialText: msg.text,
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
    if (context.mounted) {
      showAppToast(
        context,
        c.isArabic ? 'تم حفظ الرد في ذاكرة المشروع' : 'Saved to project memory',
      );
    }
  }
}

class _MessageBubble extends StatelessWidget {
  final AutoChatMessage message;
  final bool isArabic;
  final VoidCallback? onSaveToProject;

  const _MessageBubble({
    required this.message,
    required this.isArabic,
    this.onSaveToProject,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isUser = message.isUser;
    final badgeColor = message.isError
        ? AppTheme.dangerRose
        : Color(message.agentColorValue ?? AppTheme.primaryIndigo.toARGB32());

    return Align(
      alignment:
          isUser ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.86,
        ),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: isUser
              ? cs.primary.withValues(alpha: 0.9)
              : (message.isError
                  ? AppTheme.dangerRose.withValues(alpha: 0.12)
                  : cs.surfaceContainerHighest),
          borderRadius: BorderRadius.circular(16),
          border: isUser
              ? null
              : Border.all(
                  color: message.isError
                      ? AppTheme.dangerRose.withValues(alpha: 0.45)
                      : cs.outline,
                ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: badgeColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    message.isError
                        ? (isArabic ? 'تعذّر التنفيذ' : 'Error')
                        : (message.agentName ?? 'AI'),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: badgeColor,
                    ),
                  ),
                  if (message.failovers.length > 1) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.warnAmber.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isArabic
                            ? 'تبديل تلقائي (${message.failovers.length})'
                            : 'Failover (${message.failovers.length})',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.warnAmber,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
            ],
            SelectableText(
              message.text,
              style: TextStyle(
                color: isUser ? Colors.white : cs.onSurface,
                fontSize: 13.5,
                height: 1.48,
              ),
            ),
            if (message.failovers.length > 1) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: message.failovers.map((att) {
                  final c = att.succeeded
                      ? AppTheme.successEmerald
                      : AppTheme.dangerRose;
                  return Text(
                    '${att.agentName}${att.statusCode != null ? " (${att.statusCode})" : ""}',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: c,
                    ),
                  );
                }).toList(),
              ),
            ],
            if (!isUser && !message.isError) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () async {
                      await LauncherService.copyText(message.text);
                      if (context.mounted) {
                        showAppToast(
                          context,
                          isArabic ? 'تم النسخ' : 'Copied',
                        );
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.copy_rounded, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            isArabic ? 'نسخ' : 'Copy',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (onSaveToProject != null) ...[
                    const SizedBox(width: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: onSaveToProject,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.bookmark_add_outlined,
                              size: 14,
                              color: AppTheme.accentTeal,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isArabic ? 'حفظ بالمشروع' : 'Save to memory',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.accentTeal,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
