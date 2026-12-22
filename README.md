# Relay Hub

تطبيق أندرويد مجاني وقانوني لإدارة مشاريعك وتبديل الشغل بسلاسة بين الـ AI Agents بدون ضياع السياق أو استهلاك توكن إضافي.

## التحميل المباشر (APK)
* **[اضغط هنا للتحميل المباشر: RelayHub-v1.0.0.apk](https://github.com/FREEBOOTEE11/relay-hub/raw/main/releases/RelayHub-v1.0.0.apk)**
* أو من صفحة الملف: [releases/RelayHub-v1.0.0.apk](releases/RelayHub-v1.0.0.apk)

* يدعم Android 7.0+ (`minSdkVersion 24`، `targetSdkVersion 36`)
* يدعم جميع معالجات أندرويد (`arm64-v8a`, `armeabi-v7a`, `x86_64`)

## المزايا الأساسية
1. **ذاكرة مشروع مشتركة (Shared Memory):**
   * ملخص حالي مضغوط، قرارات معتمدة، قواعد موحدة `AGENTS.md`، قائمة مهام، ومقتطفات كود / `git diff` انتقائية لتقليل استهلاك التوكن.
2. **وضع التسليم الذكي (`Handoff Mode` — مجاني وقانوني 100%):**
   * يضم: **Manus, Claude, ChatGPT, Gemini, Grok, GitHub Copilot, DeepSeek, Perplexity, Qwen** + إمكانية إضافة أي وكيل مخصص.
   * نسخ حزمة التسليم المضغوطة وفتح التطبيق/الموقع الرسمي بضغطة واحدة، مع تتبع حالة الرصيد (`Cooldown`).
   * تحليل ذكي محلي للردود (صفر توكن) + دعم المشاركة المباشرة من تطبيقات الأندرويد (`Share -> Relay Hub`).
3. **وضع التبديل التلقائي (`Auto API Failover — BYOK`):**
   * يدعم رسمياً **Gemini API** و**Groq** و**OpenRouter** (موديلات `:free`) و**Ollama المحلي**.
   * ينتقل تلقائياً للمزوّد التالي عند خطأ `429` أو `402` أو `503`.
4. **خصوصية كاملة:**
   * كل مشاريعك ومفاتيح API محفوظة محلياً على جهازك فقط.

## التطوير والبناء
```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
