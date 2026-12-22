import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/agent_model.dart';
import '../models/app_settings.dart';
import '../models/chat_model.dart';
import '../models/project_model.dart';

class StorageService {
  static const _agentsKey = 'relay_hub_agents_v1';
  static const _projectsKey = 'relay_hub_projects_v1';
  static const _settingsKey = 'relay_hub_settings_v1';
  static const _chatKey = 'relay_hub_auto_chat_v1';
  static const _seededKey = 'relay_hub_seeded_v1';

  Future<SharedPreferences> _prefs() => SharedPreferences.getInstance();

  Future<List<AgentProfile>> loadAgents() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_agentsKey);
    final defaults = defaultAgentsCatalog();

    if (raw == null || raw.isEmpty) {
      await saveAgents(defaults);
      return defaults;
    }

    try {
      final saved = AgentProfile.decodeList(raw);
      // Merge any newly added default agents without overwriting user configs.
      final existingIds = saved.map((e) => e.id).toSet();
      final merged = <AgentProfile>[...saved];
      for (final d in defaults) {
        if (!existingIds.contains(d.id)) {
          merged.add(d);
        }
      }
      return merged;
    } catch (_) {
      return defaults;
    }
  }

  Future<void> saveAgents(List<AgentProfile> agents) async {
    final prefs = await _prefs();
    await prefs.setString(_agentsKey, AgentProfile.encodeList(agents));
  }

  Future<List<ProjectItem>> loadProjects() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_projectsKey);
    final seeded = prefs.getBool(_seededKey) ?? false;

    if (raw == null || raw.isEmpty) {
      if (!seeded) {
        final sample = [_buildStarterProject()];
        await prefs.setBool(_seededKey, true);
        await saveProjects(sample);
        return sample;
      }
      return [];
    }

    try {
      return ProjectItem.decodeList(raw);
    } catch (_) {
      return [];
    }
  }

  Future<void> saveProjects(List<ProjectItem> projects) async {
    final prefs = await _prefs();
    await prefs.setString(_projectsKey, ProjectItem.encodeList(projects));
  }

  Future<AppSettings> loadSettings() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      return AppSettings.decode(raw);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await _prefs();
    await prefs.setString(_settingsKey, settings.encode());
  }

  Future<List<AutoChatMessage>> loadChatMessages() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_chatKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return AutoChatMessage.decodeList(raw);
    } catch (_) {
      return [];
    }
  }

  Future<void> saveChatMessages(List<AutoChatMessage> messages) async {
    final prefs = await _prefs();
    // Keep last 120 messages so local storage stays fast and lean.
    final trimmed = messages.length > 120
        ? messages.sublist(messages.length - 120)
        : messages;
    await prefs.setString(_chatKey, AutoChatMessage.encodeList(trimmed));
  }

  String exportBackupJson({
    required List<ProjectItem> projects,
    required List<AgentProfile> agents,
    required AppSettings settings,
    bool includeApiKeys = false,
  }) {
    final payload = {
      'app': 'Relay Hub',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': settings.toJson(),
      'projects': projects.map((e) => e.toJson()).toList(),
      'agents': agents
          .map((e) => e.toJson(includeApiKey: includeApiKeys))
          .toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  ProjectItem _buildStarterProject() {
    final now = DateTime.now();
    return ProjectItem(
      id: 'starter_project_1',
      name: 'متجر إلكتروني بسيط (مثال)',
      goal: 'بناء تطبيق موبايل لمتجر إلكتروني سريع مع سلة مشتريات ودفع عند الاستلام.',
      techStack: const ['Flutter', 'Firebase', 'REST API'],
      rules:
          '- اكتب كود نظيف ومقسّم لملفات صغيرة.\n- التزم بواجهة عربية RTL.\n- لا تعيد كتابة ملف كامل إلا عند الضرورة؛ أعطني التعديل المطلوب فقط لتوفير التوكن.\n- اختم ردك دائماً بملخص قصير للتسليم.',
      currentSummary:
          'تم تصميم هيكل الشاشات الأساسية (الرئيسية، تفاصيل المنتج، السلة). الخطوة التالية هي ربط شاشة السلة بحساب الإجمالي وإضافة نموذج تأكيد الطلب.',
      decisions: const [
        'استخدام Riverpod لإدارة الحالة',
        'دعم الدفع عند الاستلام في النسخة الأولى MVP',
        'البدء بتخزين محلي قبل ربط قاعدة البيانات السحابية',
      ],
      lastAgentName: 'Claude',
      activeTaskId: 'task_2',
      tasks: [
        ProjectTask(
          id: 'task_1',
          title: 'تصميم هيكل الشاشات الرئيسية وتصفح المنتجات',
          details: 'بطاقة المنتج + البحث السريع + التصنيفات',
          status: TaskStatus.done,
          lastAgentName: 'Claude',
          createdAt: now.subtract(const Duration(hours: 6)),
        ),
        ProjectTask(
          id: 'task_2',
          title: 'بناء منطق السلة وحساب الخصم والشحن',
          details: 'إضافة/حذف/تعديل الكمية مع حفظ محلي',
          status: TaskStatus.inProgress,
          lastAgentName: 'Claude',
          createdAt: now.subtract(const Duration(hours: 2)),
        ),
        ProjectTask(
          id: 'task_3',
          title: 'شاشة تأكيد الطلب وإرسال ملخص واتساب',
          details: 'الاسم، العنوان، الهاتف، وملاحظات التوصيل',
          status: TaskStatus.todo,
          createdAt: now.subtract(const Duration(hours: 1)),
        ),
      ],
      snippets: [
        ProjectSnippet(
          id: 'snip_1',
          pathOrLabel: 'lib/models/cart_item.dart',
          content: '''class CartItem {
  final String productId;
  final String title;
  final double price;
  final int qty;

  const CartItem({
    required this.productId,
    required this.title,
    required this.price,
    this.qty = 1,
  });

  double get subtotal => price * qty;
}''',
          includeInHandoff: true,
          updatedAt: now.subtract(const Duration(hours: 2)),
        ),
      ],
      history: [
        HandoffEntry(
          id: 'h_1',
          agentId: 'claude',
          agentName: 'Claude',
          direction: 'received',
          summary: 'أنهى تصميم هيكل الشاشات وموديل CartItem الأساسي ثم انتهت الحصة المجانية.',
          estimatedTokens: 320,
          taskTitle: 'تصميم هيكل الشاشات الرئيسية وتصفح المنتجات',
          timestamp: now.subtract(const Duration(hours: 2)),
        ),
      ],
      updatedAt: now.subtract(const Duration(hours: 2)),
      createdAt: now.subtract(const Duration(days: 1)),
    );
  }
}
