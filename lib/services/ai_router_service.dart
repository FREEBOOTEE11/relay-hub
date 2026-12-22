import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/agent_model.dart';
import '../models/chat_model.dart';

class AiRouterService {
  final http.Client _client;
  final Duration timeout;

  AiRouterService({
    http.Client? client,
    this.timeout = const Duration(seconds: 30),
  }) : _client = client ?? http.Client();

  /// Sends a prompt through the prioritized list of API agents.
  /// Automatically fails over on quota/rate-limit (429/402), overload (503/529), or errors.
  Future<AutoChatResult> sendWithFailover({
    required List<AgentProfile> providers,
    required String prompt,
    String? systemContext,
    List<AutoChatMessage> recentHistory = const [],
    DateTime? now,
  }) async {
    final current = now ?? DateTime.now();
    final ordered = providers
        .where((a) => a.canCallApi)
        .toList()
      ..sort((a, b) => a.priority.compareTo(b.priority));

    // Skip agents currently in cooldown unless ALL of them are in cooldown.
    final activePool = ordered
        .where((a) => a.effectiveQuotaStatus(current) != QuotaStatus.exhausted)
        .toList();

    final candidates = activePool.isNotEmpty ? activePool : ordered;

    if (candidates.isEmpty) {
      return const AutoChatResult(
        succeeded: false,
        errorMessage:
            'لا يوجد مزوّد API مُفعّل بمفتاح صالح حالياً. أضف مفتاحاً مجانياً (مثل Gemini أو Groq أو OpenRouter) من تبويب الوكلاء.',
      );
    }

    final attempts = <FailoverAttempt>[];
    final exhaustedIds = <String>[];

    for (final agent in candidates) {
      try {
        final response = await _invokeSingleAgent(
          agent: agent,
          prompt: prompt,
          systemContext: systemContext,
          recentHistory: recentHistory,
        );

        if (response.succeeded) {
          attempts.add(
            FailoverAttempt(
              agentId: agent.id,
              agentName: agent.name,
              statusCode: 200,
              reason: 'نجح الرد',
              succeeded: true,
            ),
          );
          return AutoChatResult(
            succeeded: true,
            text: response.text,
            usedAgentId: agent.id,
            usedAgentName: agent.name,
            usedAgentColorValue: agent.colorValue,
            attempts: attempts,
            exhaustedAgentIds: exhaustedIds,
          );
        }

        final isQuotaError = _isQuotaStatusCode(response.statusCode) ||
            _looksLikeQuotaText(response.errorMessage);
        if (isQuotaError) {
          exhaustedIds.add(agent.id);
        }

        attempts.add(
          FailoverAttempt(
            agentId: agent.id,
            agentName: agent.name,
            statusCode: response.statusCode,
            reason: response.errorMessage,
            succeeded: false,
          ),
        );
      } on TimeoutException {
        attempts.add(
          FailoverAttempt(
            agentId: agent.id,
            agentName: agent.name,
            reason: 'انتهت مهلة الاتصال (Timeout)',
            succeeded: false,
          ),
        );
      } catch (e) {
        attempts.add(
          FailoverAttempt(
            agentId: agent.id,
            agentName: agent.name,
            reason: 'خطأ اتصال: ${e.toString().split('\n').first}',
            succeeded: false,
          ),
        );
      }
    }

    final lastReason = attempts.isNotEmpty ? attempts.last.reason : 'غير معروف';
    return AutoChatResult(
      succeeded: false,
      attempts: attempts,
      exhaustedAgentIds: exhaustedIds,
      errorMessage: 'فشلت كل المحاولات (${attempts.length}). آخر سبب: $lastReason',
    );
  }

  /// Quick connectivity check for a single API agent in Settings.
  Future<FailoverAttempt> testConnection(AgentProfile agent) async {
    if (!agent.canCallApi) {
      return FailoverAttempt(
        agentId: agent.id,
        agentName: agent.name,
        reason: 'أدخل مفتاح API والرابط والموديل أولاً',
        succeeded: false,
      );
    }

    try {
      final res = await _invokeSingleAgent(
        agent: agent,
        prompt: 'Reply with exactly: OK',
        systemContext: 'You are a connectivity test.',
        recentHistory: const [],
      );
      return FailoverAttempt(
        agentId: agent.id,
        agentName: agent.name,
        statusCode: res.statusCode,
        reason: res.succeeded ? 'متصل بنجاح ✅' : res.errorMessage,
        succeeded: res.succeeded,
      );
    } catch (e) {
      return FailoverAttempt(
        agentId: agent.id,
        agentName: agent.name,
        reason: 'خطأ: ${e.toString().split('\n').first}',
        succeeded: false,
      );
    }
  }

  Future<_SingleResponse> _invokeSingleAgent({
    required AgentProfile agent,
    required String prompt,
    String? systemContext,
    required List<AutoChatMessage> recentHistory,
  }) async {
    if (agent.protocol == ApiProtocol.gemini) {
      return _callGemini(
        agent: agent,
        prompt: prompt,
        systemContext: systemContext,
        recentHistory: recentHistory,
      );
    }
    return _callOpenAiCompatible(
      agent: agent,
      prompt: prompt,
      systemContext: systemContext,
      recentHistory: recentHistory,
    );
  }

  Future<_SingleResponse> _callOpenAiCompatible({
    required AgentProfile agent,
    required String prompt,
    String? systemContext,
    required List<AutoChatMessage> recentHistory,
  }) async {
    final uri = Uri.parse(agent.apiEndpoint!.trim());
    final messages = <Map<String, String>>[];

    if (systemContext != null && systemContext.trim().isNotEmpty) {
      messages.add({'role': 'system', 'content': systemContext.trim()});
    }

    for (final m in recentHistory.reversed.take(6).toList().reversed) {
      if (m.isError || m.text.trim().isEmpty) continue;
      messages.add({
        'role': m.isUser ? 'user' : 'assistant',
        'content': m.text,
      });
    }
    messages.add({'role': 'user', 'content': prompt});

    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (agent.hasApiKey) 'Authorization': 'Bearer ${agent.apiKey!.trim()}',
      if (uri.host.contains('openrouter.ai')) ...{
        'HTTP-Referer': 'https://relayhub.app',
        'X-Title': 'Relay Hub',
      },
    };

    final body = jsonEncode({
      'model': agent.apiModel!.trim(),
      'messages': messages,
      'temperature': 0.4,
    });

    final resp =
        await _client.post(uri, headers: headers, body: body).timeout(timeout);

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      final decoded = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      final choices = decoded['choices'] as List<dynamic>?;
      if (choices != null && choices.isNotEmpty) {
        final msg = (choices.first as Map<String, dynamic>)['message']
            as Map<String, dynamic>?;
        final content = msg?['content'];
        if (content is String && content.trim().isNotEmpty) {
          return _SingleResponse(
            succeeded: true,
            statusCode: resp.statusCode,
            text: content.trim(),
          );
        }
      }
      return _SingleResponse(
        succeeded: false,
        statusCode: resp.statusCode,
        errorMessage: 'الرد فارغ من الخادم',
      );
    }

    return _SingleResponse(
      succeeded: false,
      statusCode: resp.statusCode,
      errorMessage: _extractError(resp.statusCode, resp.bodyBytes),
    );
  }

  Future<_SingleResponse> _callGemini({
    required AgentProfile agent,
    required String prompt,
    String? systemContext,
    required List<AutoChatMessage> recentHistory,
  }) async {
    final base = agent.apiEndpoint!.trim().replaceAll(RegExp(r'/$'), '');
    final model = agent.apiModel!.trim();
    final key = agent.apiKey!.trim();
    final uri = Uri.parse(
      '$base/models/$model:generateContent?key=${Uri.encodeQueryComponent(key)}',
    );

    final contents = <Map<String, dynamic>>[];
    for (final m in recentHistory.reversed.take(6).toList().reversed) {
      if (m.isError || m.text.trim().isEmpty) continue;
      contents.add({
        'role': m.isUser ? 'user' : 'model',
        'parts': [
          {'text': m.text},
        ],
      });
    }
    contents.add({
      'role': 'user',
      'parts': [
        {'text': prompt},
      ],
    });

    final payload = <String, dynamic>{
      'contents': contents,
      if (systemContext != null && systemContext.trim().isNotEmpty)
        'systemInstruction': {
          'parts': [
            {'text': systemContext.trim()},
          ],
        },
      'generationConfig': {
        'temperature': 0.4,
      },
    };

    final resp = await _client
        .post(
          uri,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(timeout);

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      final decoded = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      final candidates = decoded['candidates'] as List<dynamic>?;
      if (candidates != null && candidates.isNotEmpty) {
        final content = (candidates.first as Map<String, dynamic>)['content']
            as Map<String, dynamic>?;
        final parts = content?['parts'] as List<dynamic>?;
        if (parts != null && parts.isNotEmpty) {
          final text = parts
              .whereType<Map<String, dynamic>>()
              .map((p) => p['text']?.toString() ?? '')
              .join('')
              .trim();
          if (text.isNotEmpty) {
            return _SingleResponse(
              succeeded: true,
              statusCode: resp.statusCode,
              text: text,
            );
          }
        }
      }
      return _SingleResponse(
        succeeded: false,
        statusCode: resp.statusCode,
        errorMessage: 'الرد فارغ من Gemini',
      );
    }

    return _SingleResponse(
      succeeded: false,
      statusCode: resp.statusCode,
      errorMessage: _extractError(resp.statusCode, resp.bodyBytes),
    );
  }

  static bool _isQuotaStatusCode(int? code) =>
      code == 429 || code == 402 || code == 503 || code == 529;

  static bool _looksLikeQuotaText(String msg) {
    final lower = msg.toLowerCase();
    return lower.contains('quota') ||
        lower.contains('rate limit') ||
        lower.contains('insufficient') ||
        lower.contains('resource_exhausted') ||
        lower.contains('exceeded');
  }

  static String _extractError(int statusCode, List<int> bodyBytes) {
    if (statusCode == 429) return 'HTTP 429 — انتهت الحصة أو حد الطلبات مؤقتاً';
    if (statusCode == 401 || statusCode == 403) {
      return 'HTTP $statusCode — مفتاح API غير صالح أو مرفوض';
    }
    if (statusCode == 402) return 'HTTP 402 — الرصيد غير كافٍ';
    try {
      final decoded = jsonDecode(utf8.decode(bodyBytes));
      if (decoded is Map<String, dynamic>) {
        final err = decoded['error'];
        if (err is Map<String, dynamic> && err['message'] != null) {
          return 'HTTP $statusCode: ${err['message']}';
        }
        if (err is String) return 'HTTP $statusCode: $err';
      }
    } catch (_) {}
    return 'HTTP $statusCode';
  }
}

class _SingleResponse {
  final bool succeeded;
  final int statusCode;
  final String text;
  final String errorMessage;

  const _SingleResponse({
    required this.succeeded,
    required this.statusCode,
    this.text = '',
    this.errorMessage = '',
  });
}
