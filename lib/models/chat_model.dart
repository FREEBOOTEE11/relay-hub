import 'dart:convert';

class FailoverAttempt {
  final String agentId;
  final String agentName;
  final int? statusCode;
  final String reason;
  final bool succeeded;

  const FailoverAttempt({
    required this.agentId,
    required this.agentName,
    this.statusCode,
    required this.reason,
    required this.succeeded,
  });

  Map<String, dynamic> toJson() => {
        'agentId': agentId,
        'agentName': agentName,
        'statusCode': statusCode,
        'reason': reason,
        'succeeded': succeeded,
      };

  factory FailoverAttempt.fromJson(Map<String, dynamic> json) =>
      FailoverAttempt(
        agentId: json['agentId'] as String? ?? '',
        agentName: json['agentName'] as String? ?? '',
        statusCode: json['statusCode'] as int?,
        reason: json['reason'] as String? ?? '',
        succeeded: json['succeeded'] as bool? ?? false,
      );
}

class AutoChatMessage {
  final String id;
  final bool isUser;
  final String text;
  final String? agentId;
  final String? agentName;
  final int? agentColorValue;
  final List<FailoverAttempt> failovers;
  final int estimatedTokens;
  final DateTime timestamp;
  final bool isError;

  const AutoChatMessage({
    required this.id,
    required this.isUser,
    required this.text,
    this.agentId,
    this.agentName,
    this.agentColorValue,
    this.failovers = const [],
    this.estimatedTokens = 0,
    required this.timestamp,
    this.isError = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'isUser': isUser,
        'text': text,
        'agentId': agentId,
        'agentName': agentName,
        'agentColorValue': agentColorValue,
        'failovers': failovers.map((e) => e.toJson()).toList(),
        'estimatedTokens': estimatedTokens,
        'timestamp': timestamp.toIso8601String(),
        'isError': isError,
      };

  factory AutoChatMessage.fromJson(Map<String, dynamic> json) =>
      AutoChatMessage(
        id: json['id'] as String? ?? '',
        isUser: json['isUser'] as bool? ?? true,
        text: json['text'] as String? ?? '',
        agentId: json['agentId'] as String?,
        agentName: json['agentName'] as String?,
        agentColorValue: json['agentColorValue'] as int?,
        failovers: (json['failovers'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(FailoverAttempt.fromJson)
            .toList(),
        estimatedTokens: json['estimatedTokens'] as int? ?? 0,
        timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
            DateTime.now(),
        isError: json['isError'] as bool? ?? false,
      );

  static String encodeList(List<AutoChatMessage> items) =>
      jsonEncode(items.map((e) => e.toJson()).toList());

  static List<AutoChatMessage> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(AutoChatMessage.fromJson)
        .toList();
  }
}

class AutoChatResult {
  final bool succeeded;
  final String text;
  final String? usedAgentId;
  final String? usedAgentName;
  final int? usedAgentColorValue;
  final List<FailoverAttempt> attempts;
  final List<String> exhaustedAgentIds;
  final String? errorMessage;

  const AutoChatResult({
    required this.succeeded,
    this.text = '',
    this.usedAgentId,
    this.usedAgentName,
    this.usedAgentColorValue,
    this.attempts = const [],
    this.exhaustedAgentIds = const [],
    this.errorMessage,
  });
}
