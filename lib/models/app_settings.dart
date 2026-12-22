import 'dart:convert';
import 'project_model.dart';

class AppSettings {
  final bool isDarkMode;
  final bool isArabic;
  final HandoffDensity defaultDensity;
  final bool includeReplyTemplate;
  final bool attachProjectMemoryInAutoChat;
  final int defaultCooldownMinutes;
  final String? selectedProjectId;

  const AppSettings({
    this.isDarkMode = true,
    this.isArabic = true,
    this.defaultDensity = HandoffDensity.balanced,
    this.includeReplyTemplate = true,
    this.attachProjectMemoryInAutoChat = true,
    this.defaultCooldownMinutes = 60,
    this.selectedProjectId,
  });

  AppSettings copyWith({
    bool? isDarkMode,
    bool? isArabic,
    HandoffDensity? defaultDensity,
    bool? includeReplyTemplate,
    bool? attachProjectMemoryInAutoChat,
    int? defaultCooldownMinutes,
    String? selectedProjectId,
  }) {
    return AppSettings(
      isDarkMode: isDarkMode ?? this.isDarkMode,
      isArabic: isArabic ?? this.isArabic,
      defaultDensity: defaultDensity ?? this.defaultDensity,
      includeReplyTemplate: includeReplyTemplate ?? this.includeReplyTemplate,
      attachProjectMemoryInAutoChat:
          attachProjectMemoryInAutoChat ?? this.attachProjectMemoryInAutoChat,
      defaultCooldownMinutes:
          defaultCooldownMinutes ?? this.defaultCooldownMinutes,
      selectedProjectId: selectedProjectId ?? this.selectedProjectId,
    );
  }

  Map<String, dynamic> toJson() => {
        'isDarkMode': isDarkMode,
        'isArabic': isArabic,
        'defaultDensity': defaultDensity.name,
        'includeReplyTemplate': includeReplyTemplate,
        'attachProjectMemoryInAutoChat': attachProjectMemoryInAutoChat,
        'defaultCooldownMinutes': defaultCooldownMinutes,
        'selectedProjectId': selectedProjectId,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final densityStr = json['defaultDensity'] as String? ?? 'balanced';
    return AppSettings(
      isDarkMode: json['isDarkMode'] as bool? ?? true,
      isArabic: json['isArabic'] as bool? ?? true,
      defaultDensity: HandoffDensity.values.firstWhere(
        (e) => e.name == densityStr,
        orElse: () => HandoffDensity.balanced,
      ),
      includeReplyTemplate: json['includeReplyTemplate'] as bool? ?? true,
      attachProjectMemoryInAutoChat:
          json['attachProjectMemoryInAutoChat'] as bool? ?? true,
      defaultCooldownMinutes: json['defaultCooldownMinutes'] as int? ?? 60,
      selectedProjectId: json['selectedProjectId'] as String?,
    );
  }

  String encode() => jsonEncode(toJson());

  static AppSettings decode(String raw) =>
      AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}
