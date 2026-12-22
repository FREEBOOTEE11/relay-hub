import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import '../models/agent_model.dart';
import '../services/launcher_service.dart';
import '../theme/app_theme.dart';
import 'common_widgets.dart';

class AgentEditorSheet extends StatefulWidget {
  final AgentProfile? existing;
  final AgentMode defaultMode;
  final bool isArabic;
  final Future<void> Function(AgentProfile agent) onSave;
  final Future<String> Function(AgentProfile agent)? onTest;
  final VoidCallback? onDelete;

  const AgentEditorSheet({
    super.key,
    this.existing,
    this.defaultMode = AgentMode.api,
    required this.isArabic,
    required this.onSave,
    this.onTest,
    this.onDelete,
  });

  static Future<void> show(
    BuildContext context, {
    AgentProfile? existing,
    AgentMode defaultMode = AgentMode.api,
    required bool isArabic,
    required Future<void> Function(AgentProfile agent) onSave,
    Future<String> Function(AgentProfile agent)? onTest,
    VoidCallback? onDelete,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => AgentEditorSheet(
        existing: existing,
        defaultMode: defaultMode,
        isArabic: isArabic,
        onSave: onSave,
        onTest: onTest,
        onDelete: onDelete,
      ),
    );
  }

  @override
  State<AgentEditorSheet> createState() => _AgentEditorSheetState();
}

class _AgentEditorSheetState extends State<AgentEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late AgentMode _mode;
  late ApiProtocol _protocol;
  late bool _enabled;
  late bool _obscureKey = true;
  bool _testing = false;
  String? _testResult;

  late final TextEditingController _nameCtrl;
  late final TextEditingController _shortCtrl;
  late final TextEditingController _urlCtrl;
  late final TextEditingController _endpointCtrl;
  late final TextEditingController _modelCtrl;
  late final TextEditingController _keyCtrl;
  late final TextEditingController _strengthsCtrl;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _mode = e?.mode ?? widget.defaultMode;
    _protocol = e?.protocol ?? ApiProtocol.openAiCompatible;
    _enabled = e?.isEnabled ?? true;

    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _shortCtrl = TextEditingController(text: e?.shortCode ?? '');
    _urlCtrl = TextEditingController(text: e?.webUrl ?? '');
    _endpointCtrl = TextEditingController(
      text: e?.apiEndpoint ?? 'https://api.groq.com/openai/v1/chat/completions',
    );
    _modelCtrl = TextEditingController(text: e?.apiModel ?? '');
    _keyCtrl = TextEditingController(text: e?.apiKey ?? '');
    _strengthsCtrl = TextEditingController(text: e?.strengths ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _shortCtrl.dispose();
    _urlCtrl.dispose();
    _endpointCtrl.dispose();
    _modelCtrl.dispose();
    _keyCtrl.dispose();
    _strengthsCtrl.dispose();
    super.dispose();
  }

  AgentProfile _buildDraft() {
    final existing = widget.existing;
    final cleanName = _nameCtrl.text.trim();
    final shortCode = _shortCtrl.text.trim().isNotEmpty
        ? _shortCtrl.text.trim()
        : (cleanName.length >= 2
            ? cleanName.substring(0, 2)
            : (cleanName.isEmpty ? 'AI' : cleanName));

    return AgentProfile(
      id: existing?.id ?? 'custom_${const Uuid().v4().substring(0, 8)}',
      name: cleanName.isEmpty ? 'Custom Agent' : cleanName,
      shortCode: shortCode,
      taglineAr: existing?.taglineAr ??
          (_mode == AgentMode.api
              ? 'مزوّد API مخصص للتبديل التلقائي'
              : 'وكيل مخصص بوضع التسليم السريع'),
      taglineEn: existing?.taglineEn ??
          (_mode == AgentMode.api
              ? 'Custom auto-failover API provider'
              : 'Custom companion handoff agent'),
      webUrl: _urlCtrl.text.trim(),
      colorValue: existing?.colorValue ?? 0xFF6366F1,
      mode: _mode,
      protocol: _mode == AgentMode.api ? _protocol : null,
      apiEndpoint: _mode == AgentMode.api ? _endpointCtrl.text.trim() : null,
      apiModel: _mode == AgentMode.api ? _modelCtrl.text.trim() : null,
      apiKey: _mode == AgentMode.api ? _keyCtrl.text.trim() : null,
      isEnabled: _enabled,
      isCustom: existing?.isCustom ?? true,
      priority: existing?.priority ?? 99,
      quotaStatus: existing?.quotaStatus ?? QuotaStatus.available,
      cooldownUntil: existing?.cooldownUntil,
      strengths: _strengthsCtrl.text.trim(),
      totalHandoffs: existing?.totalHandoffs ?? 0,
      totalFailovers: existing?.totalFailovers ?? 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ar = widget.isArabic;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isNew = widget.existing == null;

    return Padding(
      padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.outline,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isNew
                            ? (ar ? 'إضافة وكيل / API مخصص' : 'Add Custom Agent / API')
                            : (ar
                                ? 'إعداد ${widget.existing!.name}'
                                : 'Configure ${widget.existing!.name}'),
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (!isNew &&
                        widget.existing!.isCustom &&
                        widget.onDelete != null)
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppTheme.dangerRose,
                        ),
                        onPressed: () {
                          widget.onDelete!();
                          Navigator.pop(context);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (isNew) ...[
                  SegmentedButton<AgentMode>(
                    segments: [
                      ButtonSegment(
                        value: AgentMode.companion,
                        icon: const Icon(Icons.open_in_new_rounded, size: 18),
                        label: Text(ar ? 'موقع / تطبيق' : 'Companion'),
                      ),
                      ButtonSegment(
                        value: AgentMode.api,
                        icon: const Icon(Icons.bolt_rounded, size: 18),
                        label: Text(ar ? 'API تلقائي' : 'Auto API'),
                      ),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (s) => setState(() => _mode = s.first),
                  ),
                  const SizedBox(height: 12),
                ],
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _enabled,
                  title: Text(ar ? 'تفعيل الوكيل' : 'Enable agent'),
                  onChanged: (v) => setState(() => _enabled = v),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _nameCtrl,
                        decoration: InputDecoration(
                          labelText: ar ? 'الاسم' : 'Name',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? (ar ? 'مطلوب' : 'Required')
                            : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 1,
                      child: TextFormField(
                        controller: _shortCtrl,
                        maxLength: 3,
                        decoration: InputDecoration(
                          labelText: ar ? 'رمز' : 'Code',
                          counterText: '',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_mode == AgentMode.companion) ...[
                  TextFormField(
                    controller: _urlCtrl,
                    decoration: InputDecoration(
                      labelText: ar ? 'الرابط الرسمي للوكيل' : 'Official URL',
                      hintText: 'https://...',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? (ar ? 'أدخل الرابط' : 'Required')
                        : null,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_mode == AgentMode.api) ...[
                  DropdownButtonFormField<ApiProtocol>(
                    initialValue: _protocol,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: ar ? 'نوع البروتوكول' : 'Protocol',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: ApiProtocol.openAiCompatible,
                        child: Text('OpenAI Compatible (Groq / OpenRouter / Ollama)'),
                      ),
                      DropdownMenuItem(
                        value: ApiProtocol.gemini,
                        child: Text('Google Gemini Native REST'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _protocol = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _keyCtrl,
                    obscureText: _obscureKey,
                    decoration: InputDecoration(
                      labelText: ar
                          ? 'مفتاح API (يُحفظ على جهازك فقط)'
                          : 'API Key (stored locally only)',
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureKey
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_rounded,
                        ),
                        onPressed: () =>
                            setState(() => _obscureKey = !_obscureKey),
                      ),
                    ),
                  ),
                  if (widget.existing?.webUrl.isNotEmpty ?? false)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        icon: const Icon(Icons.key_rounded, size: 16),
                        label: Text(
                          ar
                              ? 'احصل على مفتاح رسمي مجاناً'
                              : 'Get official API key',
                        ),
                        onPressed: () => LauncherService.openExternalUrl(
                          widget.existing!.webUrl,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _endpointCtrl,
                    decoration: InputDecoration(
                      labelText: ar ? 'API Endpoint' : 'API Endpoint',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _modelCtrl,
                    decoration: InputDecoration(
                      labelText: ar ? 'اسم الموديل (Model ID)' : 'Model ID',
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (widget.onTest != null)
                    OutlinedButton.icon(
                      icon: _testing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.wifi_tethering_rounded),
                      label: Text(
                        ar ? 'اختبار الاتصال الآن' : 'Test connection',
                      ),
                      onPressed: _testing
                          ? null
                          : () async {
                              setState(() {
                                _testing = true;
                                _testResult = null;
                              });
                              final msg = await widget.onTest!(_buildDraft());
                              if (!mounted) return;
                              setState(() {
                                _testing = false;
                                _testResult = msg;
                              });
                            },
                    ),
                  if (_testResult != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _testResult!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                ],
                TextFormField(
                  controller: _strengthsCtrl,
                  decoration: InputDecoration(
                    labelText: ar ? 'نقاط القوة (اختياري)' : 'Strengths',
                    hintText: ar ? 'تخطيط • كود • مراجعة' : 'Planning • Code',
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  icon: const Icon(Icons.save_rounded),
                  label: Text(ar ? 'حفظ' : 'Save'),
                  onPressed: () async {
                    if (!_formKey.currentState!.validate()) return;
                    await widget.onSave(_buildDraft());
                    if (context.mounted) {
                      showAppToast(
                        context,
                        ar ? 'تم الحفظ بنجاح' : 'Saved successfully',
                      );
                      Navigator.pop(context);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
