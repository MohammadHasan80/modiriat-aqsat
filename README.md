<div dir="rtl" align="center">

# 💳 مدیریت اقساط

**اپلیکیشن شخصی مدیریت وام و اقساط — کاملاً آفلاین، با تقویم شمسی، تومان و یادآوری بومی اندروید**

رابط کاربری لوکس «طلایی شامپاینی و مسی» (Champagne Gold & Copper Dark UI) روی اُبسیدین مات • بدون سرور و بدون اینترنت • متن‌باز

[![Latest Release](https://img.shields.io/github/v/release/MohammadHasan80/modiriat-aqsat?style=flat-square&logo=github&labelColor=1A1712&color=EAB308)](https://github.com/MohammadHasan80/modiriat-aqsat/releases/latest)
[![Android APK](https://img.shields.io/badge/Android-APK-3DDC84?style=flat-square&logo=android&logoColor=white&labelColor=1A1712)](https://github.com/MohammadHasan80/modiriat-aqsat/releases/latest)
[![Platform](https://img.shields.io/badge/Flutter-3.47-02569B?style=flat-square&logo=flutter&logoColor=white&labelColor=1A1712)](https://flutter.dev)
[![License](https://img.shields.io/github/license/MohammadHasan80/modiriat-aqsat?style=flat-square&labelColor=1A1712&color=A1A1AA)](LICENSE)
[![Build](https://img.shields.io/github/actions/workflow/status/MohammadHasan80/modiriat-aqsat/release.yml?style=flat-square&label=Release%20CI&logo=githubactions&logoColor=white&labelColor=1A1712&color=EAB308)](https://github.com/MohammadHasan80/modiriat-aqsat/actions)

### ⬇️ دانلود مستقیم آخرین نسخه

<a href="https://github.com/MohammadHasan80/modiriat-aqsat/releases/latest"><img alt="Download APK" src="https://img.shields.io/badge/📥_دانلود_APK-آخرین_نسخه-EAB308?style=for-the-badge&labelColor=1A1712" height="44"></a>

همه نسخه‌ها با **کلید دائمی و ثابت** امضا می‌شوند؛ هر نسخه جدید مستقیماً روی نسخه نصب‌شده **به‌روزرسانی** می‌شود و هیچ داده‌ای از بین نمی‌رود.

</div>

---

<div dir="rtl">

## 🆕 تازه‌های نسخه ۱.۴.۰ — طراحی Champagne Gold & Copper

- **چهره‌ی کاملاً نو:** پس‌زمینه اُبسیدین مات (`#0A0A0C` → `#12110E`) با درخشش گرم طلایی پشت کارت‌های خلاصه، کارت‌های شیشه‌ای برنزی با **حاشیه فلزی ۱ پیکسلی طلایی شامپاینی** و لبه برجسته (specular)، و آیکون‌های خطی ظریف با وزن ۱.۵px به‌جای جعبه‌های پر آبی.
- **طلایی شامپاینی (`#EAB308` / `#FACC15`)** برای دکمه‌های اصلی («پرداخت شد»، «ثبت»، +)، نوارهای پیشرفت، آیکون فعال ناوبری و **حلقه پیشرفت درخشان** کنار «کل بدهی باقی‌مانده».
- **مسی گرم (`#F97316` / `#EA580C`)** فقط برای موعدها: نشان‌های «۱۰ روز دیگر» و «سررسید: ۱۴۰۵/۰۹/۱۷» با قرص مسی تیره و حاشیه مسی ظریف.
- **اسکرول نرم ۶۰ تا ۱۲۰ فریم بر ثانیه:** بلور سنگین `BackdropFilter` از همه کارت‌ها و لیست‌های قابل اسکرول حذف شد و ظاهر شیشه‌ای با گرادیان‌های سبک GPU-friendly + `RepaintBoundary` شبیه‌سازی می‌شود؛ بلور واقعی فقط برای Bottom Sheetها حفظ شده است.
- **رفع کامل خطای زیرخط زرد دوتایی صفحه قفل:** درخت قفل امنیتی حالا داخل `Scaffold` + `Material(type: MaterialType.transparency)` رندر می‌شود و همه استایل‌ها `TextDecoration.none` دارند.
- **ویجت صفحه اصلی** هم به سبک اُبسیدین مات با حاشیه طلایی بازطراحی شد.

## 🖼 نمای برنامه

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/dashboard.png" alt="داشبورد" width="100%"/><br/>
      <sub><b>داشبورد شیشه‌ای طلایی با حلقه پیشرفت درخشان</b></sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/add_loan_calendar.png" alt="افزودن وام و تقویم شمسی" width="100%"/><br/>
      <sub><b>افزودن/ویرایش وام + تقویم جلالی</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/calendar_view.png" alt="نمای تقویم ماهانه اقساط" width="100%"/><br/>
      <sub><b>تقویم ماهانه با نقاط طلایی/مسی و مجموع هر روز</b></sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/notifications.png" alt="اعلان‌ها و یادآورها" width="100%"/><br/>
      <sub><b>اعلان‌ها و یادآورها (معوق / پیش‌رو / تاریخچه)</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%" colspan="2">
      <img src="docs/screenshots/home_widget.png" alt="ویجت صفحه اصلی" width="100%"/><br/>
      <sub><b>ویجت صفحه اصلی اندروید — اُبسیدین مات و حاشیه طلایی (۴×۲ و ۴×۱ قابل تغییر اندازه)</b></sub>
    </td>
  </tr>
</table>

## ✨ امکانات

### مدیریت وام و اقساط
- **ثبت وام با تقویم شمسی** — دوره‌های ماهانه، دوه‌ماهانه، سه‌ماهانه یا بازه دلخواه روزانه؛ روزهای ۳۱/۳۰ و اسفند کبیسه به‌درستی مدیریت می‌شوند.
- **«پرداخت‌شده تا الان»** — تعداد اقساط پرداخت‌شده هنگام ثبت/ویرایش ذخیره می‌شود، N قسط اول خودکار پرداخت‌شده علامت می‌خورد و **مجموع پرداختی، بدهی باقی‌مانده، درصد پیشرفت و موعد بعدی (N+1)** بلافاصله بازمحاسبه می‌شوند.
- **اقساط با مبلغ متغیر / پلکانی** — روی هر قسطِ پرداخت‌نشده بزنید تا مبلغ و موعدِ همان قسط را مستقل ویرایش کنید؛ بدهی و پیشرفت بلافاصله به‌روز می‌شوند.
- **تسویه یکجا و پیش‌پرداخت** — از منوی ⋮ هر کارت، «تسویه کامل وام» را انتخاب کنید؛ پنجره شیشه‌ای تعداد و مجموع باقی‌مانده را نشان می‌دهد، «تخفیف خوش‌حسابی» اختیاری دارد و با تأیید، همه اقساط باقی‌مانده پرداخت‌شده می‌شوند، همه یادآوری‌های آینده لغو می‌شوند و وام به بخش «تسویه شده» می‌رود.
- **رسید پرداخت** — هنگام زدن «پرداخت شد»، یک Bottom Sheet جمع‌وجور، شماره پیگیری/چک، بانک مبدأ یا یادداشت و تاریخ واقعی پرداخت (شمسی، پیش‌فرض امروز) را ثبت می‌کند؛ این جزئیات در ردیف همان قسط نمایش داده می‌شود.

### تقویم و پایش
- **نمای تقویم ماهانه اقساط** — از آیکون تقویمِ هدر داشبورد باز می‌شود؛ روزهای دارای قسط با **نقطه مسی درخشان (سررسید پیش‌رو) و طلایی (پرداخت‌شده)** مشخص می‌شوند. با لمس هر روز، فهرست اقساطِ همان روز و **مجموع تومانی لازم برای آن روز** نمایش داده می‌شود تا پرداخت‌ها را با حقوق خود هماهنگ کنید.
- **اعلان‌ها و یادآورها** — آیکون زنگِ هدر، صفحه اختصاصی «اعلان‌ها و یادآورها» را باز می‌کند (بخش‌های معوق، پیش‌رو و تاریخچه + پاک‌کردن نشان مسی). یادآوری‌ها با **Exact Alarm** سر ساعتِ دقیق حتی وقتی برنامه بسته است صدا زده می‌شوند و پس از ریبوت دوباره زمان‌بندی می‌شوند.

### ویجت و امنیت
- **ویجت صفحه اصلی اندروید** — کارت اُبسیدین مات با حاشیه طلایی در ابعاد ۴×۲ و ۴×۱ (RTL) با **عنوان قسط بعدی، مبلغ تومان، تاریخ شمسی و نشان روزهای مانده** («۳ روز مانده» / «سررسید امروز»). با هر تغییر داده به‌روز می‌شود و با لمس، خود برنامه باز می‌شود.
- **قفل امنیتی برنامه** — فعال‌سازی از «تنظیمات»: **ورود با اثر انگشت/چهره (BiometricPrompt)** به‌علاوه رمز ۴ رقمی با کی‌پد شیشه‌ای طلایی. قفل هنگام اجرای برنامه و بازگشت از پس‌زمینه فعال می‌شود؛ رمز به‌صورت هش (SHA-256 + salt) ذخیره می‌شود، هرگز متنِ ساده نیست. صفحه قفل در نسخه ۱.۴.۰ کاملاً در قالب طلایی بازطراحی و **باگ زیرخط زرد** رفع شده است.

### آفلاین و پشتیبان‌گیری
- **۱۰۰٪ آفلاین** — همه داده‌ها فقط در SQLite روی همین دستگاه؛ بدون سرور، بدون اینترنت، بدون دسترسی غیرضروری.
- **پشتیبان‌گیری JSON** — خروجی از طریق Share Sheet (ذخیره در گوگل‌درایو/تلگرام/فایل‌منیجر) و بازیابی با فایل‌پیکر؛ همه اقساط، رسیدها و وضعیت‌ها منتقل می‌شوند.
- **فونت وزیرمتن** با اعداد جدولی (tabular numerals)، عناوین سفید صدفی `#F8FAFC`، برچسب‌های خاکستری گرم `#A1A1AA` و پشتیبانی کامل RTL و اعداد فارسی ۰-۹ در همه ورودی‌ها.

## 🚀 عملکرد (۶۰–۱۲۰ فریم بر ثانیه)

- `BackdropFilter/ImageFilter.blur` از کارت‌های داشبورد، کارت‌های وام، لیست اعلان‌ها و تقویم **کاملاً حذف شد**؛ بلورهای چندلایه عامل اصلی افت فریم روی اندروید بودند.
- ظاهر «شیشه مات» با `BoxDecoration`های گرادیانی، پرکننده نیمه‌شفاف `rgba(255,255,255,0.04)` و حاشیه فلزی ۱px شبیه‌سازی می‌شود — هزینه GPU تقریباً صفر.
- هر کارت داخل `RepaintBoundary` است؛ هنگام اسکرول یا انیمیشن، کارت‌های دیگر دوباره رنگ‌آمیزی نمی‌شوند.
- بلور واقعی فقط برای Bottom Sheetهای مودال (رسید پرداخت، تسویه، افزودن وام) با پرچم `blur` اختیاری باقی مانده است.

## 📥 نصب

1. آخرین [`Modiriat-Aghsat-v*.apk`](https://github.com/MohammadHasan80/modiriat-aqsat/releases/latest) را دانلود کنید.
2. اگر نسخه قبلی نصب است، فایل جدید را باز کنید — به‌صورت **به‌روزرسانی درجا** نصب می‌شود و همه داده‌ها حفظ می‌شوند (امضای همه نسخه‌ها یکسان است).
3. اگر پیام «نصب از منابع نامعلوم» آمد، اجازه بدهید و ادامه دهید.
4. برای یادآوری‌های دقیق روی Android 12+، اجازهٔ «زنگ و یادآوری» را تأیید کنید.

> **حداقل نسخه:** Android 7.0 (API 24) — بدون هیچ سرویس گوگل.

## 🔄 به‌روزرسانی و امضای دائمی

هویت برنامه هرگز تغییر نمی‌کند:

| مورد | مقدار ثابت |
|---|---|
| `applicationId` / `namespace` | `com.aghsat.manager` |
| کلید امضا | `android/app/keystore/release-key.jks` |
| پیکربندی امضا | `android/key.properties` (شامل `storeFile`, `storePassword`, `keyAlias`, `keyPassword`) |
| نسخه‌دهی | فقط `versionCode` (+۱، +۲، …) و `versionName` در `pubspec.yaml` بالا می‌روند |

در `android/app/build.gradle` همان `signingConfigs.release` هم به `release` و هم به `debug` اعمال شده است؛ یعنی حتی بیلدهای آزمایشی با همان امضای رسمی‌اند و روی نسخه نصب‌شده قابل نصب‌اند.

> ⚠️ **پشتیبان‌گیری کلید:** فایل `release-key.jks` و `key.properties` را خارج از پوشه پروژه (کلاود/USB) ذخیره کنید. اگر کلید گم شود، **هیچ** نسخه‌ای دیگر روی نسخه فعلی نصب نخواهد شد.

## 🤖 ساخت خودکار (GitHub Actions)

هر نسخه با workflow [`.github/workflows/release.yml`](.github/workflows/release.yml) به‌صورت خودکار ساخته و منتشر می‌شود:

- **تریگر:** پوش تگ `v*.*.*` • پوش به `main` (فقط وقتی نسخهٔ `pubspec.yaml` قبلاً منتشر نشده) • اجرای دستی
- **امضا در CI:** فایل `release-key.jks` و رمزها از Repository Secrets به‌صورت امن تزریق می‌شوند (`KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`) — یعنی CI دقیقاً با همان کلید دائمی امضا می‌کند.
- **خروجی:** `Modiriat-Aghsat-v{نسخه}.apk` + یادداشت انتشار فارسی در [GitHub Releases](https://github.com/MohammadHasan80/modiriat-aqsat/releases).

### ساخت از سورس

```bash
# 1) کلید و رمزها را جایگزین کنید (از پشتیبان خودتان)
cp release-key.jks android/app/keystore/release-key.jks
cp key.properties      android/key.properties

# 2) بیلد نسخه رسمی
flutter pub get
flutter test
flutter build apk --release
# → build/app/outputs/flutter-apk/app-release.apk
```

## 🎨 پالت رنگ (Champagne Gold & Copper)

| نقش | رنگ |
|---|---|
| پس‌زمینه | `#0A0A0C` → `#12110E` |
| پرکننده کارت | `rgba(255,255,255,0.04)` |
| حاشیه کارت | `rgba(234,179,8,0.22)` |
| طلایی شامپاینی | `#EAB308` / `#FACC15` (گرادیان `#FDE047` → `#CA8A04`) |
| مسی گرم | `#F97316` / `#EA580C` (قرص `rgba(234,88,12,0.16)`) |
| متن اصلی / برچسب | `#F8FAFC` / `#A1A1AA` |
| فونت | Vazirmatn (داخل برنامه) |

## 🗂 ساختار پروژه

```
lib/
├── main.dart                  # نقطه ورود + AppLockGate (قفل امنیتی)
├── core/
│   ├── theme/app_theme.dart   # پالت Champagne Gold & Copper + تم سراسری
│   └── widgets/
│       ├── glass_container.dart   # شیشه برنزی سبک (بدون بلور) + RepaintBoundary
│       ├── gold_ring.dart         # حلقه پیشرفت طلایی درخشان (CustomPainter)
│       └── background.dart        # اُبسیدین + درخشش گرم طلایی/مسی
├── data/
│   ├── local/db.dart          # SQLite (loans, installments, notification_log, settings)
│   └── models/models.dart     # Loan / Installment (+ رسید پرداخت)
├── logic/
│   ├── schedule_engine.dart   # تولید موعد اقساط شمسی
│   ├── payment_service.dart   # پرداخت / لغو پرداخت / تسویه کامل
│   ├── notification_service.dart  # Exact Alarm بومی اندروید
│   ├── app_lock_service.dart  # اثر انگشت + رمز ۴ رقمی
│   └── widget_service.dart    # پل داده‌ای ویجت صفحه اصلی
├── state/loan_provider.dart   # وضعیت مرکزی + بازمحاسبه داشبورد
├── ui/
│   ├── screens/               # داشبورد، تقویم اقساط، اعلان‌ها، جزئیات وام، قفل
│   ├── sheets/                # افزودن وام، رسید پرداخت، ویرایش قسط، تسویه، رمز
│   └── widgets/               # کارت وام، تقویم جلالی، کی‌پد شیشه‌ای…
android/
├── app/keystore/release-key.jks   # کلید دائمی امضا (پشتیبان بگیرید!)
├── app/src/main/kotlin/…/MainActivity.kt       # FlutterFragmentActivity + کانال ویجت
├── app/src/main/kotlin/…/AghsatWidgetProvider.kt # ویجت بومی ۴×۲ / ۴×۱ (طلایی/مسی)
└── app/src/main/res/drawable/widget_*.xml      # پس‌زمینه اُبسیدین + نشان‌های طلایی/مسی
.github/workflows/release.yml    # بیلد + انتشار خودکار
docs/screenshots/                # تصاویر README (قالب طلایی)
```

## 🔐 حریم خصوصی

- هیچ دسترسی اینترنتی در مانیفست وجود ندارد؛ داده‌ها از دستگاه خارج نمی‌شوند.
- تنها دسترسی‌ها: یادآوری دقیق (زنگ)، اعلان، اثر انگشت (اختیاری) و ویبره.
- رمز برنامه فقط به‌صورت هش ذخیره می‌شود.

## 📄 لایسنس

منتشرشده تحت [لایسنس MIT](LICENSE).

</div>
