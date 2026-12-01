# Nova Robot — Project Context & Handoff Summary

> **ملف سياق المشروع (لبدء المحادثة الجديدة مباشرة بدون إعادة شرح)**  
> **المسار:** `D:\Projects\Nova Robot`  
> **تاريخ الإنشاء:** 2026-12-01

---

## 1. رؤية المشروع (Vision & Goals)
بناء **سوفت وير مفتوح المصدر كامل (Open-Source)** قابل للنشر على **GitHub** ليستخدمه أي شخص لديه تابلت أو موبايل أندرويد قديم، ويحوله إلى **كمبيوتر مساعد وروبوت مكتبي (Desk Companion Robot & PC Controller)**:

1. **بديل كامل لواجهة سامسونج/أندرويد (Native Android Custom Launcher APK):**
   - يعمل كـ **Default Home Launcher** (يحل محل واجهة سامسونج الثقيلة تماماً ليكون التابلت خفيفاً وسريعاً).
   - **ليس مجرد صفحة ويب في Chrome** — بل تطبيق نيتيف حقيقي (Native APK) له صلاحيات ووصول مباشر لهاردوير التابلت (الصوت، الإضاءة، البطارية، المايك، السماعة/TTS، الكاميرا الأمامية، وفتح التطبيقات المثبتة مثل Spacedesk).
   - يدعم أجهزة الأندرويد القديمة (**Android 8.0 / API 26+** فما فوق) حتى يعمل على أكبر عدد ممكن من التابلتات القديمة.
2. **برنامج مرافق دائم للكمبيوتر (Windows PC Companion Agent):**
   - يعمل في الخلفية (System Tray / Startup) بشكل مستقل ودائم.
   - يتصل بالتابلت عبر **Wi-Fi (الأساسي بدون أسلاك)** + يدعم **USB (`adb reverse`)** كخيار إضافي.
3. **الوظائف الأساسية المستهدفة (Core Features):**
   - **🤖 وش روبوت تفاعلي (Interactive Robot Face):** عينان وتعبيرات حية 60fps تتفاعل مع اللمس، الصوت، الميديا، وحالة اللاب توب.
   - **🧠 مساعد ذكي صوتي ونصي (AI Assistant):** أوامر محلية فورية للتحكم في اللاب + ربط مع AI (مثل Gemini API أو Ollama محلي) مع نطق صوتي (TTS) واستماع (STT).
   - **🎵 التحكم في الميديا والصوت (Media & Volume):** تشغيل/إيقاف/التالي/السابق، عرض اسم الأغنية/الفيديو، وتحكم دقيق في صوت اللاب.
   - **🎛️ لوحة تحكم وماكروز للاب (PC Macro Deck & Telemetry):** فتح البرامج، لقطة شاشة، قفل الجهاز، مراقبة CPU/RAM/Battery لايف، وتحكم ماوس/اختصارات.
   - **🖥️ التكامل مع الشاشة الإضافية (Second Screen):** زر مباشر لفتح تطبيق الشاشة الإضافية (مثل Spacedesk) والعودة لـ Nova Robot بسهولة.

---

## 2. حالة الأجهزة والبيئة الحالية (Hardware & Environment)

### التابلت المستهدف للاختبار:
- **الموديل:** `Samsung Galaxy Tab A 10.1 (2016) LTE` — `SM-T585` (`gtaxllte`)
- **الشاشة:** `1920 × 1200` (10.1 بوصة Full HD+ — مثالية للعرض بالعرض Landscape)
- **المعالج:** `Exynos 7870` (ثماني النواة — نظام 32-bit `armeabi-v7a`)
- **الرام:** `2 GB` (حوالي `1.86 GB` متاح للنظام)
- **النظام:** `Android 8.1.0` (`SDK 27`)
- **ما تم تنفيذه مسبقاً على التابلت عبر ADB:**
  - تفعيل `USB Debugging` بنجاح.
  - مسح **51 تطبيق System Bloatware** (حزمة Microsoft Office، Flipboard، YouTube، Google Search/Maps/Photos/Docs/Music/Videos، وتطبيقات سامسونج الثقيلة).
  - مسح جميع تطبيقات المستخدم الـ 6 ومسح فولدرات WhatsApp و Telegram (تم توفير **14.6 GB** — المساحة الفاضية الآن **18 GB** من 25 GB).
  - تعطيل أنيميشن النظام (`window/transition/animator_duration_scale = 0`).
  - تفعيل `Immersive Fullscreen Mode` و `stay_on_while_plugged_in = 3`.
- **ملاحظة أداء مهمة:** التابلت لا يزال يشعر ببعض الثقل لأن **Samsung Launcher (~115 MB RAM)** و **Google Play Services (~130 MB RAM)** ما زالا يعملان في الخلفية. استبدال Samsung Launcher بتطبيق **Nova Robot Launcher** (وتعطيل خدمات جوجل غير الضرورية اختيارياً) سيحدث فرقاً كبيراً في السرعة.

### اللاب توب (بيئة التطوير):
- **النظام:** Windows
- **الأدوات المثبتة وجاهزة:**
  - `Flutter 3.47.4` (channel stable) + `Dart`
  - `Node.js v24.16.0`
  - `ADB` (متصل ومجهز)
  - `spacedesk` (الـ Driver مثبت بالفعل على اللاب)
- **عنوان الشبكة المحلية (Wi-Fi):** `192.168.1.5` (تم التأكد من أن التابلت يصل للاب عبر Wi-Fi بدون حظر Firewall).

---

## 3. مستودعات GitHub الجاهزة (للفحص، الاستلهام، أو الدمج)

تم البحث عن أفضل المشاريع مفتوحة المصدر الشبيهة لدراستها قبل البدء (يمكن عمل Clone وفحصها أو دمج أفضل أجزائها):

| المستودع | التقنية | الرخصة | ماذا يمكن أن نأخذ / ندمج منه؟ |
|---|---|---|---|
| **`chrisuthe/hearth`** | Flutter (Android Launcher) | Open Source | معمارية **Flutter Tablet Kiosk / Home Launcher** لتحويل التابلت القديم لشاشة ذكية بديلة لواجهة أندرويد. |
| **`airobot-comm/airobot-assistant`** | Kotlin (Android 11+ / API 30+) | **MIT** | أفكار **تفاعل الروبوت، المشاعر الديناميكية، والتفاعل الصوتي الكامل** مع وكلاء AI *(ملاحظة: يستهدف API 30+، لذا سنصمم نسختنا لتدعم API 26+ لتعمل على Android 8.1)*. |
| **`nawka12/FuseLauncher`** | Flutter (Dart 3) | Open Source | مرجع نظيف لبناء **Android Home Launcher** بـ Flutter (قائمة التطبيقات، فتح التطبيقات، إعداد `HOME` intent في `AndroidManifest.xml`). |
| **`Macro-Deck-App/Macro-Deck`** | C# / WebSocket | **Apache 2.0** | مرجع قوي لبروتوكول **التحكم في الويندوز والماكروز والميديا** (تجنب استخدام الاسم/العلامة التجارية). |
| **`KDE Connect`** | Kotlin / C++ | GPL | مرجع للربط العميق بين أندرويد وويندوز (ميديا، ماوس، كيبورد، Clipboard، أوامر). |

---

## 4. نموذج أولي تم بناؤه مسبقاً (يمكن إعادة استخدام الـ Windows Bridge منه)
تم بناء نموذج أولي (Web Prototype) في:
`C:\Users\makar\.gemini\antigravity\scratch\desk-companion`
- **أهم ملف مفيد جداً لإعادة الاستخدام:** `win-bridge.ps1` (جسر Windows PowerShell + inline C# Win32/CoreAudio يتحكم لحظياً في الصوت الدقيق 0-100%، الكتم، الميديا، النافذة النشطة، CPU/RAM/Battery، وفتح البرامج).

---

## 5. الخطوات المقترحة للمحادثة الجديدة (Next Steps)
1. **فحص المستودعات المرشحة** (`chrisuthe/hearth`, `nawka12/FuseLauncher`, `airobot-comm/airobot-assistant`) لمعرفة ما سنستخدمه كقاعدة أو ندمجه.
2. **تصميم معمارية `Nova Robot` النهائية** (مثلاً Monorepo يحتوي على):
   - `/tablet_launcher` — تطبيق **Flutter Native Android Launcher (APK)** يدعم API 26+ (Android 8.0+) ويستبدل واجهة سامسونج بالكامل.
   - `/pc_agent` — برنامج **Windows Companion Agent** خفيف يعمل تلقائياً في الـ System Tray عبر WebSocket (Wi-Fi + USB).
3. **تحديد مواصفات النسخة الأولى (`v1.0 MVP`)** واختبارها مباشرة على التابلت `SM-T585` كـ Default Launcher!
4. تجهيز `README.md` ورخصة مفتوحة المصدر (مثل MIT) لنشر المشروع على **GitHub**.
