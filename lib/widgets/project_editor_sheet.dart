import 'package:material_ui/material_ui.dart';
import '../models/project_model.dart';

class ProjectEditorSheet extends StatefulWidget {
  final ProjectItem? existing;
  final bool isArabic;

  const ProjectEditorSheet({
    super.key,
    this.existing,
    required this.isArabic,
  });

  static Future<Map<String, dynamic>?> show(
    BuildContext context, {
    ProjectItem? existing,
    required bool isArabic,
  }) {
    return showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ProjectEditorSheet(
        existing: existing,
        isArabic: isArabic,
      ),
    );
  }

  @override
  State<ProjectEditorSheet> createState() => _ProjectEditorSheetState();
}

class _ProjectEditorSheetState extends State<ProjectEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _goalCtrl;
  late final TextEditingController _stackCtrl;
  late final TextEditingController _rulesCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _goalCtrl = TextEditingController(text: widget.existing?.goal ?? '');
    _stackCtrl = TextEditingController(
      text: widget.existing?.techStack.join(', ') ?? '',
    );
    _rulesCtrl = TextEditingController(
      text: widget.existing?.rules ??
          '- اكتب كود نظيف ومختصر ولا تعيد كتابة الملفات كاملة.\n- اختم الرد بملخص HANDOFF SUMMARY قصير للتسليم.',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _goalCtrl.dispose();
    _stackCtrl.dispose();
    _rulesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ar = widget.isArabic;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              const SizedBox(height: 14),
              Text(
                widget.existing == null
                    ? (ar ? 'مشروع جديد' : 'New Project')
                    : (ar ? 'تعديل بيانات المشروع' : 'Edit Project'),
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: ar ? 'اسم المشروع' : 'Project name',
                  hintText: ar ? 'مثال: تطبيق إدارة مصاريف' : 'e.g. Budget App',
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? (ar ? 'أدخل اسم المشروع' : 'Required')
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _goalCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: ar ? 'الهدف باختصار' : 'Short goal',
                  hintText: ar
                      ? 'ماذا تريد بناءه؟'
                      : 'What are you building?',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _stackCtrl,
                decoration: InputDecoration(
                  labelText: ar
                      ? 'التقنيات (مفصولة بفاصلة)'
                      : 'Tech stack (comma separated)',
                  hintText: 'Flutter, Supabase, Next.js',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _rulesCtrl,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: ar
                      ? 'قواعد موحدة لكل الوكلاء (AGENTS.md)'
                      : 'Shared rules for all agents',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                icon: const Icon(Icons.save_rounded),
                label: Text(ar ? 'حفظ المشروع' : 'Save Project'),
                onPressed: () {
                  if (!_formKey.currentState!.validate()) return;
                  final stack = _stackCtrl.text
                      .split(',')
                      .map((e) => e.trim())
                      .where((e) => e.isNotEmpty)
                      .toList();
                  Navigator.pop(context, {
                    'name': _nameCtrl.text.trim(),
                    'goal': _goalCtrl.text.trim(),
                    'techStack': stack,
                    'rules': _rulesCtrl.text.trim(),
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
