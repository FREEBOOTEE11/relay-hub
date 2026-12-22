import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:relay_hub/main.dart';
import 'package:relay_hub/models/agent_model.dart';
import 'package:relay_hub/models/project_model.dart';
import 'package:relay_hub/services/ai_router_service.dart';
import 'package:relay_hub/services/handoff_service.dart';
import 'package:relay_hub/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  ProjectItem sampleProject() {
    final now = DateTime(2026, 12, 22);
    return ProjectItem(
      id: 'p1',
      name: 'تطبيق المهام',
      goal: 'بناء تطبيق مهام يومية سريع',
      techStack: const ['Flutter', 'SQLite'],
      rules: '- استخدم كود بسيط ونظيف.',
      currentSummary: 'تم بناء شاشة القائمة الرئيسية.',
      decisions: const ['اعتماد التخزين المحلي أولاً'],
      lastAgentName: 'Claude',
      activeTaskId: 't2',
      tasks: [
        ProjectTask(
          id: 't1',
          title: 'تصميم القائمة',
          status: TaskStatus.done,
          createdAt: now,
        ),
        ProjectTask(
          id: 't2',
          title: 'إضافة التذكيرات',
          details: 'إشعار محلي قبل الموعد بـ 10 دقائق',
          status: TaskStatus.inProgress,
          createdAt: now,
        ),
      ],
      snippets: [
        ProjectSnippet(
          id: 's1',
          pathOrLabel: 'lib/task.dart',
          content: 'class Task { final String title; Task(this.title); }',
          includeInHandoff: true,
          updatedAt: now,
        ),
      ],
      createdAt: now,
      updatedAt: now,
    );
  }

  group('HandoffService', () {
    test('estimates tokens for empty, English, and Arabic text', () {
      expect(HandoffService.estimateTokens(''), 0);
      expect(HandoffService.estimateTokens('Hello world test'), greaterThan(0));
      final arTokens = HandoffService.estimateTokens('مرحباً بك في تطبيق تسليم المشاريع');
      expect(arTokens, greaterThan(5));
    });

    test('packet size grows from ultraCompact -> balanced -> full', () {
      final project = sampleProject();
      final ultra = HandoffService.buildHandoffPacket(
        project: project,
        density: HandoffDensity.ultraCompact,
        includeReplyTemplate: false,
      );
      final balanced = HandoffService.buildHandoffPacket(
        project: project,
        density: HandoffDensity.balanced,
        includeReplyTemplate: false,
      );
      final full = HandoffService.buildHandoffPacket(
        project: project,
        density: HandoffDensity.full,
        includeReplyTemplate: true,
      );

      expect(ultra.contains('إضافة التذكيرات'), isTrue);
      expect(ultra.contains('lib/task.dart'), isFalse);
      expect(balanced.contains('lib/task.dart'), isTrue);
      expect(balanced.contains('اعتماد التخزين المحلي أولاً'), isTrue);
      expect(full.contains('مهام مكتملة'), isTrue);
      expect(full.contains('### HANDOFF SUMMARY'), isTrue);
      expect(full.length, greaterThan(balanced.length));
      expect(balanced.length, greaterThan(ultra.length));
    });

    test('parses structured reply headings and code snippets locally', () {
      const reply = '''
Great progress! Here is the code:

```dart
void scheduleReminder(String title) {
  print("Reminder set for \$title");
}
```

### HANDOFF SUMMARY
تم تجهيز دالة الجدولة المحلية وربطها بنموذج المهام.
### DONE
- إضافة التذكيرات
### NEXT
- اختبار الإشعارات على Android 14
### DECISIONS
- استخدام flutter_local_notifications
''';

      final parsed = HandoffService.parseReply(reply);
      expect(parsed.summary, contains('تم تجهيز دالة الجدولة المحلية'));
      expect(parsed.completedTasks, contains('إضافة التذكيرات'));
      expect(parsed.nextTasks, contains('اختبار الإشعارات على Android 14'));
      expect(parsed.decisions, contains('استخدام flutter_local_notifications'));
      expect(parsed.extractedSnippet, contains('scheduleReminder'));
    });
  });

  group('AgentProfile quota cooldown', () {
    test('returns exhausted while in cooldown and available after expiration', () {
      final now = DateTime(2026, 12, 22, 12, 0);
      final agent = defaultAgentsCatalog().first.copyWith(
            quotaStatus: QuotaStatus.exhausted,
            cooldownUntil: now.add(const Duration(minutes: 30)),
          );
      expect(agent.effectiveQuotaStatus(now), QuotaStatus.exhausted);
      expect(
        agent.effectiveQuotaStatus(now.add(const Duration(minutes: 31))),
        QuotaStatus.available,
      );
    });
  });

  group('AiRouterService auto-failover', () {
    test('automatically fails over from Groq 429 to Gemini 200', () async {
      final mockClient = MockClient((request) async {
        if (request.url.host.contains('groq.com')) {
          return http.Response(
            jsonEncode({'error': {'message': 'Rate limit exceeded'}}),
            429,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.host.contains('googleapis.com')) {
          return http.Response(
            jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {'text': 'تم استكمال العمل من Gemini API!'}
                    ]
                  }
                }
              ]
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not found', 404);
      });

      final router = AiRouterService(client: mockClient);
      final providers = [
        const AgentProfile(
          id: 'p_groq',
          name: 'Groq',
          shortCode: 'Gq',
          taglineAr: '',
          taglineEn: '',
          webUrl: '',
          colorValue: 0xFFF97316,
          mode: AgentMode.api,
          protocol: ApiProtocol.openAiCompatible,
          apiEndpoint: 'https://api.groq.com/openai/v1/chat/completions',
          apiModel: 'llama-3.3-70b-versatile',
          apiKey: 'gsk_test',
          priority: 1,
        ),
        const AgentProfile(
          id: 'p_gemini',
          name: 'Gemini API',
          shortCode: 'G+',
          taglineAr: '',
          taglineEn: '',
          webUrl: '',
          colorValue: 0xFF3B82F6,
          mode: AgentMode.api,
          protocol: ApiProtocol.gemini,
          apiEndpoint: 'https://generativelanguage.googleapis.com/v1beta',
          apiModel: 'gemini-2.5-flash',
          apiKey: 'AIza_test',
          priority: 2,
        ),
      ];

      final res = await router.sendWithFailover(
        providers: providers,
        prompt: 'Continue project',
      );

      expect(res.succeeded, isTrue);
      expect(res.usedAgentId, 'p_gemini');
      expect(res.text, contains('Gemini API'));
      expect(res.exhaustedAgentIds, contains('p_groq'));
      expect(res.attempts.length, 2);
      expect(res.attempts.first.statusCode, 429);
      expect(res.attempts.last.statusCode, 200);
    });
  });

  group('RelayHubApp UI smoke test', () {
    testWidgets('renders starter Arabic project and switches tabs cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.6;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final controller = AppController();
      await controller.init();

      await tester.pumpWidget(RelayHubApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.text('Relay Hub'), findsOneWidget);
      expect(find.text('متجر إلكتروني بسيط (مثال)'), findsOneWidget);

      // Navigate to Handoff tab and verify famous agents appear
      await tester.tap(find.text('التسليم'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Copilot'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Manus'), findsOneWidget);
      expect(find.text('Claude'), findsOneWidget);
      expect(find.text('ChatGPT'), findsOneWidget);
      expect(find.text('Gemini'), findsOneWidget);
      expect(find.text('Grok'), findsOneWidget);
      expect(find.text('Copilot'), findsOneWidget);

      // Navigate to Auto AI tab
      await tester.tap(find.text('تلقائي'));
      await tester.pumpAndSettle();
      expect(find.textContaining('429'), findsWidgets);

      // Navigate to Agents tab
      await tester.tap(find.text('الوكلاء'));
      await tester.pumpAndSettle();
      expect(find.text('الوكلاء والإعدادات'), findsOneWidget);
    });
  });
}
