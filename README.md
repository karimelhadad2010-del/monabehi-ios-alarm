# منبّهي — تطبيق منبه بالتاريخ للآيفون (SwiftUI)

هذا المجلد يحتوي على الكود المصدري الكامل لتطبيق iPhone أصلي (Native) بلغة **SwiftUI** يدعم اللغة العربية (RTL) والمنبهات المربوطة بتاريخ ووقت محددين عبر `UNCalendarNotificationTrigger`.

## الملفات
- `DateAlarmApp.swift` — نقطة تشغيل التطبيق وإدارة أزرار الإشعار (غفوة / إيقاف).
- `Models.swift` — نموذج المنبهات، قواعد التكرار، التصنيفات، والحفظ التلقائي عبر `UserDefaults`.
- `NotificationManager.swift` — جدولة الإشعارات المربوطة بتاريخ ووقت محددين ودعم **Time-Sensitive Notifications**.
- `ContentView.swift` — الواجهة الرئيسية (الساعة + التاريخ الميلادي والهجري + القائمة + التقويم).
- `AddAlarmView.swift` — شاشة إضافة/تعديل منبه مع تقويم تفاعلي وأزرار توقيت سريع.

## طريقة التشغيل على آيفون (عبر Xcode)
1. افتح **Xcode** على جهاز Mac (الإصدار 15 أو أحدث، هدف نشر **iOS 17+** لأن `ContentUnavailableView` متاح بدءاً من iOS 17).
2. اختر **File → New → Project → iOS → App**، واكتب اسم المشروع `DateAlarmApp` واختر واجهة **SwiftUI**.
3. اسحب الملفات الخمسة `.swift` داخل المشروع (واستبدل `ContentView.swift` و`DateAlarmApp.swift`).
4. من إعدادات المشروع (**Signing & Capabilities**):
   - اختر حساب Apple ID الخاص بك في **Team**.
   - أضف قدرة **Time Sensitive Notifications** ليظهر التنبيه حتى أثناء وضع التركيز (Focus).
5. وصّل الآيفون بالكابل واضغط **Run (⌘R)**.

## استخراج ملف `.ipa` بدون جهاز Mac (عبر GitHub Actions)
1. ارفع محتويات هذا المجلد (بما فيها مجلد `.github/workflows/build-ipa.yml` وملف `project.yml` و`Info.plist`) إلى مستودع GitHub خاص أو عام على الفرع `main`.
2. سيتم تشغيل workflow باسم **Build Unsigned iOS IPA** تلقائياً على خادم `macos-latest`.
3. بعد انتهاء البناء (حوالي دقيقتين إلى 3 دقائق)، ادخل تبويب **Actions → آخر تشغيل → Artifacts** وحمّل ملف **`DateAlarmApp-unsigned-ipa`**.
4. فك الضغط وستجد **`DateAlarmApp-unsigned.ipa`** جاهزاً للتوقيع والتثبيت على الآيفون عبر **Sideloadly** أو **AltStore** أو **SideStore** أو **TrollStore**.

## ملاحظة مهمة حول صوت المنبه على iOS
- الإشعارات المحلية في iOS تعمل حتى لو كان التطبيق مغلقاً أو الشاشة مقفلة، لكن مدة الصوت الافتراضية للإشعار تكون قصيرة (حتى 30 ثانية مع نغمة مخصصة بصيغة `.caf`).
- لإضافة نغمة منبه مخصصة، ضع ملف صوت `alarm.caf` (أقل من 30 ثانية) داخل المشروع، ثم استبدل `content.sound = .default` بـ `content.sound = UNNotificationSound(named: UNNotificationSoundName("alarm.caf"))`.
