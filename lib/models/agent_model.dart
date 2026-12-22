import 'dart:convert';

enum AgentMode { companion, api }

enum ApiProtocol { openAiCompatible, gemini }

enum QuotaStatus { available, low, exhausted }

class AgentProfile {
  final String id;
  final String name;
  final String shortCode;
  final String taglineAr;
  final String taglineEn;
  final String webUrl;
  final int colorValue;
  final AgentMode mode;
  final ApiProtocol? protocol;
  final String? apiEndpoint;
  final String? apiModel;
  final String? apiKey;
  final bool isEnabled;
  final bool isCustom;
  final int priority; // lower = tried first in Auto Failover
  final QuotaStatus quotaStatus;
  final DateTime? cooldownUntil;
  final String strengths; // e.g. "تخطيط، كود، أتمتة"
  final int totalHandoffs;
  final int totalFailovers;

  const AgentProfile({
    required this.id,
    required this.name,
    required this.shortCode,
    required this.taglineAr,
    required this.taglineEn,
    required this.webUrl,
    required this.colorValue,
    required this.mode,
    this.protocol,
    this.apiEndpoint,
    this.apiModel,
    this.apiKey,
    this.isEnabled = true,
    this.isCustom = false,
    this.priority = 10,
    this.quotaStatus = QuotaStatus.available,
    this.cooldownUntil,
    this.strengths = '',
    this.totalHandoffs = 0,
    this.totalFailovers = 0,
  });

  bool get hasApiKey =>
      apiKey != null && apiKey!.trim().isNotEmpty;

  /// True for local/custom endpoints like Ollama that do not strictly need a key.
  bool get isLocalEndpoint {
    final endpoint = apiEndpoint?.toLowerCase() ?? '';
    return endpoint.contains('localhost') ||
        endpoint.contains('127.0.0.1') ||
        endpoint.contains('10.0.2.2') ||
        endpoint.contains('192.168.') ||
        endpoint.contains('10.');
  }

  bool get canCallApi =>
      mode == AgentMode.api &&
      isEnabled &&
      (apiEndpoint?.trim().isNotEmpty ?? false) &&
      (apiModel?.trim().isNotEmpty ?? false) &&
      (hasApiKey || isLocalEndpoint);

  QuotaStatus effectiveQuotaStatus([DateTime? now]) {
    final current = now ?? DateTime.now();
    if (cooldownUntil != null && cooldownUntil!.isAfter(current)) {
      return QuotaStatus.exhausted;
    }
    if (cooldownUntil != null && cooldownUntil!.isBefore(current) && quotaStatus == QuotaStatus.exhausted) {
      return QuotaStatus.available;
    }
    return quotaStatus;
  }

  Duration? remainingCooldown([DateTime? now]) {
    final current = now ?? DateTime.now();
    if (cooldownUntil == null || !cooldownUntil!.isAfter(current)) {
      return null;
    }
    return cooldownUntil!.difference(current);
  }

  AgentProfile copyWith({
    String? name,
    String? shortCode,
    String? taglineAr,
    String? taglineEn,
    String? webUrl,
    int? colorValue,
    AgentMode? mode,
    ApiProtocol? protocol,
    String? apiEndpoint,
    String? apiModel,
    String? apiKey,
    bool? isEnabled,
    bool? isCustom,
    int? priority,
    QuotaStatus? quotaStatus,
    DateTime? cooldownUntil,
    bool clearCooldown = false,
    String? strengths,
    int? totalHandoffs,
    int? totalFailovers,
  }) {
    return AgentProfile(
      id: id,
      name: name ?? this.name,
      shortCode: shortCode ?? this.shortCode,
      taglineAr: taglineAr ?? this.taglineAr,
      taglineEn: taglineEn ?? this.taglineEn,
      webUrl: webUrl ?? this.webUrl,
      colorValue: colorValue ?? this.colorValue,
      mode: mode ?? this.mode,
      protocol: protocol ?? this.protocol,
      apiEndpoint: apiEndpoint ?? this.apiEndpoint,
      apiModel: apiModel ?? this.apiModel,
      apiKey: apiKey ?? this.apiKey,
      isEnabled: isEnabled ?? this.isEnabled,
      isCustom: isCustom ?? this.isCustom,
      priority: priority ?? this.priority,
      quotaStatus: quotaStatus ?? this.quotaStatus,
      cooldownUntil: clearCooldown ? null : (cooldownUntil ?? this.cooldownUntil),
      strengths: strengths ?? this.strengths,
      totalHandoffs: totalHandoffs ?? this.totalHandoffs,
      totalFailovers: totalFailovers ?? this.totalFailovers,
    );
  }

  Map<String, dynamic> toJson({bool includeApiKey = true}) => {
        'id': id,
        'name': name,
        'shortCode': shortCode,
        'taglineAr': taglineAr,
        'taglineEn': taglineEn,
        'webUrl': webUrl,
        'colorValue': colorValue,
        'mode': mode.name,
        'protocol': protocol?.name,
        'apiEndpoint': apiEndpoint,
        'apiModel': apiModel,
        'apiKey': includeApiKey ? apiKey : null,
        'isEnabled': isEnabled,
        'isCustom': isCustom,
        'priority': priority,
        'quotaStatus': quotaStatus.name,
        'cooldownUntil': cooldownUntil?.toIso8601String(),
        'strengths': strengths,
        'totalHandoffs': totalHandoffs,
        'totalFailovers': totalFailovers,
      };

  factory AgentProfile.fromJson(Map<String, dynamic> json) {
    final modeStr = json['mode'] as String? ?? 'companion';
    final protoStr = json['protocol'] as String?;
    final quotaStr = json['quotaStatus'] as String? ?? 'available';
    final cooldownStr = json['cooldownUntil'] as String?;

    return AgentProfile(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Agent',
      shortCode: json['shortCode'] as String? ?? 'AI',
      taglineAr: json['taglineAr'] as String? ?? '',
      taglineEn: json['taglineEn'] as String? ?? '',
      webUrl: json['webUrl'] as String? ?? '',
      colorValue: json['colorValue'] as int? ?? 0xFF6366F1,
      mode: AgentMode.values.firstWhere(
        (e) => e.name == modeStr,
        orElse: () => AgentMode.companion,
      ),
      protocol: protoStr == null
          ? null
          : ApiProtocol.values.firstWhere(
              (e) => e.name == protoStr,
              orElse: () => ApiProtocol.openAiCompatible,
            ),
      apiEndpoint: json['apiEndpoint'] as String?,
      apiModel: json['apiModel'] as String?,
      apiKey: json['apiKey'] as String?,
      isEnabled: json['isEnabled'] as bool? ?? true,
      isCustom: json['isCustom'] as bool? ?? false,
      priority: json['priority'] as int? ?? 10,
      quotaStatus: QuotaStatus.values.firstWhere(
        (e) => e.name == quotaStr,
        orElse: () => QuotaStatus.available,
      ),
      cooldownUntil:
          cooldownStr == null ? null : DateTime.tryParse(cooldownStr),
      strengths: json['strengths'] as String? ?? '',
      totalHandoffs: json['totalHandoffs'] as int? ?? 0,
      totalFailovers: json['totalFailovers'] as int? ?? 0,
    );
  }

  static String encodeList(List<AgentProfile> items, {bool includeApiKeys = true}) =>
      jsonEncode(items.map((e) => e.toJson(includeApiKey: includeApiKeys)).toList());

  static List<AgentProfile> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(AgentProfile.fromJson)
        .toList();
  }
}

List<AgentProfile> defaultAgentsCatalog() {
  return const [
    // === Official Companion Agents (Free & Legal Handoff Mode) ===
    AgentProfile(
      id: 'manus',
      name: 'Manus',
      shortCode: 'M',
      taglineAr: 'وكيل مهام مستقل وتنفيذ خطوات معقدة',
      taglineEn: 'Autonomous multi-step agent',
      webUrl: 'https://manus.im/app',
      colorValue: 0xFF7C3AED,
      mode: AgentMode.companion,
      priority: 1,
      strengths: 'تخطيط • تنفيذ • بحث • بناء مشاريع',
    ),
    AgentProfile(
      id: 'claude',
      name: 'Claude',
      shortCode: 'C',
      taglineAr: 'ممتاز في المعمارية وكتابة كود نظيف',
      taglineEn: 'Strong architecture & clean code',
      webUrl: 'https://claude.ai/new',
      colorValue: 0xFFD97757,
      mode: AgentMode.companion,
      priority: 2,
      strengths: 'هيكلة كود • مراجعة • منطق عميق',
    ),
    AgentProfile(
      id: 'chatgpt',
      name: 'ChatGPT',
      shortCode: 'G',
      taglineAr: 'GPT متعدد الاستخدامات لتحليل وتطوير المشاريع',
      taglineEn: 'Versatile GPT coding & planning',
      webUrl: 'https://chatgpt.com',
      colorValue: 0xFF10A37F,
      mode: AgentMode.companion,
      priority: 3,
      strengths: 'تخطيط • تصحيح أخطاء • كتابة محتوى',
    ),
    AgentProfile(
      id: 'gemini_web',
      name: 'Gemini',
      shortCode: 'Gm',
      taglineAr: 'سياق ضخم وسرعة ممتازة مع تحليل الملفات',
      taglineEn: 'Long context & fast reasoning',
      webUrl: 'https://gemini.google.com/app',
      colorValue: 0xFF4285F4,
      mode: AgentMode.companion,
      priority: 4,
      strengths: 'ملفات كبيرة • بحث • UI/UX',
    ),
    AgentProfile(
      id: 'grok',
      name: 'Grok',
      shortCode: 'Gk',
      taglineAr: 'تفكير سريع ومتابعة أحدث الأخبار والأدوات',
      taglineEn: 'Fast reasoning & live insights',
      webUrl: 'https://grok.com',
      colorValue: 0xFF475569,
      mode: AgentMode.companion,
      priority: 5,
      strengths: 'تحليل سريع • حلول مبتكرة • بحث حي',
    ),
    AgentProfile(
      id: 'copilot',
      name: 'Copilot',
      shortCode: 'Cp',
      taglineAr: 'GitHub Copilot مخصص للكود والمستودعات',
      taglineEn: 'GitHub Copilot for code & PRs',
      webUrl: 'https://github.com/copilot',
      colorValue: 0xFF6E40C9,
      mode: AgentMode.companion,
      priority: 6,
      strengths: 'GitHub • Pull Requests • إكمال كود',
    ),
    AgentProfile(
      id: 'deepseek',
      name: 'DeepSeek',
      shortCode: 'DS',
      taglineAr: 'قوي جداً في البرمجة والاستدلال الرياضي مجاناً',
      taglineEn: 'Strong free coding & reasoning',
      webUrl: 'https://chat.deepseek.com',
      colorValue: 0xFF2563EB,
      mode: AgentMode.companion,
      priority: 7,
      strengths: 'برمجة • DeepThink • مجاني قوي',
    ),
    AgentProfile(
      id: 'perplexity',
      name: 'Perplexity',
      shortCode: 'Px',
      taglineAr: 'بحث موثّق بالمصادر وحل مشاكل المكتبات',
      taglineEn: 'Cited search & debugging docs',
      webUrl: 'https://www.perplexity.ai',
      colorValue: 0xFF14B8A6,
      mode: AgentMode.companion,
      priority: 8,
      strengths: 'توثيق • مصادر • حل أخطاء حديثة',
    ),
    AgentProfile(
      id: 'qwen',
      name: 'Qwen',
      shortCode: 'Q',
      taglineAr: 'بديل مجاني ممتاز للبرمجة واللغات المتعددة',
      taglineEn: 'Great free coding & Arabic support',
      webUrl: 'https://chat.qwen.ai',
      colorValue: 0xFF4F46E5,
      mode: AgentMode.companion,
      priority: 9,
      strengths: 'كود • عربي قوي • مجاني',
    ),

    // === Auto-Switch Free Tier / BYOK Official APIs ===
    AgentProfile(
      id: 'api_gemini',
      name: 'Gemini API',
      shortCode: 'G+',
      taglineAr: 'Google AI Studio (يدعم باقة مجانية رسمية)',
      taglineEn: 'Google AI Studio official free tier',
      webUrl: 'https://aistudio.google.com/apikey',
      colorValue: 0xFF3B82F6,
      mode: AgentMode.api,
      protocol: ApiProtocol.gemini,
      apiEndpoint: 'https://generativelanguage.googleapis.com/v1beta',
      apiModel: 'gemini-2.5-flash',
      priority: 1,
      strengths: 'تبديل تلقائي • سريع • Free Tier',
    ),
    AgentProfile(
      id: 'api_groq',
      name: 'Groq API',
      shortCode: 'Gq',
      taglineAr: 'سرعة فائقة (يدعم باقة مجانية رسمية)',
      taglineEn: 'Ultra-fast inference free tier',
      webUrl: 'https://console.groq.com/keys',
      colorValue: 0xFFF97316,
      mode: AgentMode.api,
      protocol: ApiProtocol.openAiCompatible,
      apiEndpoint: 'https://api.groq.com/openai/v1/chat/completions',
      apiModel: 'llama-3.3-70b-versatile',
      priority: 2,
      strengths: 'سرعة عالية جداً • OpenAI Compatible',
    ),
    AgentProfile(
      id: 'api_openrouter',
      name: 'OpenRouter',
      shortCode: 'OR',
      taglineAr: 'مفتاح واحد لموديلات مجانية (:free) ومدفوعة',
      taglineEn: 'One key for :free & paid models',
      webUrl: 'https://openrouter.ai/keys',
      colorValue: 0xFF8B5CF6,
      mode: AgentMode.api,
      protocol: ApiProtocol.openAiCompatible,
      apiEndpoint: 'https://openrouter.ai/api/v1/chat/completions',
      apiModel: 'meta-llama/llama-3.3-70b-instruct:free',
      priority: 3,
      strengths: 'تنوع موديلات • :free models',
    ),
    AgentProfile(
      id: 'api_ollama',
      name: 'Ollama (محلي)',
      shortCode: 'Ol',
      taglineAr: 'اتصال مباشر بجهازك — صفر تكلفة وتوكن مفتوح',
      taglineEn: 'Local LAN server — unlimited & free',
      webUrl: 'https://ollama.com',
      colorValue: 0xFF0EA5E9,
      mode: AgentMode.api,
      protocol: ApiProtocol.openAiCompatible,
      apiEndpoint: 'http://192.168.1.100:11434/v1/chat/completions',
      apiModel: 'qwen2.5-coder:7b',
      isEnabled: false,
      priority: 4,
      strengths: 'محلي 100% • خصوصية • بلا حدود',
    ),
  ];
}
