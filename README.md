# 🎬 YJ Converter — MP4 to 3GP

تطبيق Flutter محترف لتحويل ملفات MP4 إلى صيغة 3GP محسّنة لأجهزة Android القديمة والأجهزة ذات الموارد المحدودة.

## ✨ المميزات

- ✅ تحويل MP4 إلى 3GP بجودة عالية
- ✅ دعم أجهزة Android القديمة (API 24+)
- ✅ استخدام FFmpeg الكامل بدون قيود
- ✅ واجهة مستخدم سلسة وسريعة
- ✅ دعم التحويل المتوازي
- ✅ معمارية نظيفة (Clean Architecture)
- ✅ إدارة الحالة بـ BLoC

## 🚀 البناء والتطوير

### المتطلبات
- Flutter >= 3.4.0
- Java 17 أو أعلى
- Android SDK (compileSdk 35)
- Flutter pub

### التثبيت
```bash
flutter clean
flutter pub get
flutter run
```

### البناء
```bash
# بناء APK
flutter build apk --release

# بناء App Bundle لـ Google Play
flutter build appbundle --release
```

## 🔄 GitHub Actions Workflows

### Build Workflow (`.github/workflows/build.yml`)
يتم تشغيل البناء تلقائياً عند:
- **Push** إلى الفرع `main`
- **Pull Request** إلى الفرع `main`
- **Manual Trigger** عبر GitHub UI

**ما يفعله:**
- ✅ استخراج المستودع
- ✅ إعداد Java 17
- ✅ إعداد Flutter
- ✅ تنزيل التبعيات
- ✅ تحليل الكود
- ✅ بناء APK
- ✅ بناء App Bundle
- ✅ تحميل الملفات الناتجة كـ Artifacts

### Tests Workflow (`.github/workflows/tests.yml`)
يتم تشغيل الاختبارات عند:
- **Push** إلى الفرع `main`
- **Pull Request** إلى الفرع `main`

**ما يفعله:**
- ✅ تحليل الكود (`flutter analyze`)
- ✅ تشغيل الاختبارات مع التغطية
- ✅ فحص الصيغة (`flutter format`)
- ✅ رفع تقارير التغطية إلى Codecov

## 📁 هيكل المشروع

```
yj_converter/
├── .github/
│   └── workflows/
│       ├── build.yml      # بناء التطبيق
│       └── tests.yml      # الاختبارات والتحليل
├── android/
│   ├── app/
│   │   └── build.gradle
│   ├── settings.gradle
│   ├── gradle.properties
│   └── local.properties
├── lib/
│   ├── core/
│   │   └── theme/
│   │       └── app_theme.dart
│   ├── data/
│   │   ├── datasources/
│   │   │   └── ffmpeg_datasource.dart
│   │   └── repositories_impl/
│   │       ├── converter_repository_impl.dart
│   │       └── video_repository_impl.dart
│   ├── domain/
│   │   ├── entities/
│   │   │   └── video_item.dart
│   │   ├── repositories/
│   │   │   ├── converter_repository.dart
│   │   │   └── video_repository.dart
│   │   └── usecases/
│   │       ├── convert_video_usecase.dart
│   │       └── pick_videos_usecase.dart
│   ├── presentation/
│   │   ├── bloc/
│   │   │   ├── converter_bloc.dart
│   │   │   ├── converter_event.dart
│   │   │   └── converter_state.dart
│   │   ├── pages/
│   │   │   └── home_page.dart
│   │   └── widgets/
│   │       └── video_item_card.dart
│   └── main.dart
├── pubspec.yaml
├── .metadata
├── .gitignore
└── yj_fixes.sh
```

## 📦 التبعيات الرئيسية

- **flutter_bloc**: v8.1.6 - إدارة الحالة
- **ffmpeg_kit_flutter_new_full**: v2.0.0 - معالجة الفيديو
- **file_picker**: v8.0.0 - اختيار الملفات
- **shared_preferences**: v2.2.3 - حفظ التفضيلات
- **path_provider**: v2.1.2 - مسارات التطبيق
- **google_fonts**: v6.2.1 - الخطوط
- **gap**: v3.0.1 - الفراغات
- **flutter_animate**: v4.5.0 - الرسوميات

## 🛠️ معمارية التطبيق

### Clean Architecture
```
Presentation Layer
    ↓
Domain Layer (Business Logic)
    ↓
Data Layer (Repositories & Datasources)
```

### BLoC Pattern
```
Event → Bloc → State → UI Update
```

## 🔐 الأمان والأداء

- ✅ Null Safety
- ✅ معالجة الأخطاء السليمة
- ✅ استخدام مسارات مؤقتة لتوفير الذاكرة
- ✅ تحويل متسلسل لتجنب ازدحام النظام
- ✅ تنظيف الملفات المؤقتة تلقائياً

## 📊 إعدادات البناء

| الخاصية | القيمة |
|--------|--------|
| **SDK** | >= 3.4.0 |
| **Min API** | 24 |
| **Target API** | 35 |
| **Compile SDK** | 35 |
| **Java Version** | 17 |
| **NDK Version** | 26.1.10909125 |

## 🎯 الخطوات التالية

1. **تخصيص البيانات**:
   - تعديل package name
   - إضافة icon وsplash screen
   - تحديث معلومات التطبيق

2. **الاختبار**:
   - إضافة unit tests
   - إضافة widget tests
   - اختبار على أجهزة فعلية

3. **النشر**:
   - إنشاء حساب Google Developer
   - توقيع التطبيق
   - تحميل على Google Play

## 📝 الترخيص

هذا المشروع مفتوح المصدر ومتاح للاستخدام الحر.

## 👨‍💻 المساهمة

المساهمات مرحب بها! يرجى:
1. عمل Fork للمستودع
2. إنشاء فرع جديد
3. عمل commit للتغييرات
4. فتح pull request

---

**تم البناء بـ ❤️ باستخدام Flutter و FFmpeg**
