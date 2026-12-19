# گزارش تغییرات — yona Player (دسامبر ۲۰۲۶)

خلاصه‌ی فنی تغییرات این نسخه. گزارش کامل با راهنمای تصویری در فایل
`گزارش-تغییرات-yona-player.docx` (کنار این فایل در پکیج تحویلی) آمده است.

## ۱) اعلان پخش در نوار اعلان (مهم‌ترین اصلاح)

**علت مشکل:** در اندروید ۱۳+ مجوز `POST_NOTIFICATIONS` باید در زمان اجرا گرفته شود.
اگر کاربر دو بار رد کند، به حالت `permanentlyDenied` می‌رود و از آن به بعد
`request()` بی‌صدا شکست می‌خورد — نه اعلانی دیده می‌شود، نه سرویس پس‌زمینه دوام می‌آورد.

**اصلاحات:**
- `lib/services/permissions_service.dart` (جدید): جریان کامل مجوز اعلان و باتری؛
  در حالت permanentlyDenied یک دیالوگ تم‌دار با دکمه‌ی «رفتن به تنظیمات» باز می‌شود.
- مجوز اعلان حالا **پیش از** `AudioService.init` در `main()` گرفته می‌شود.
- اعلان «چسبیده» شد (`androidNotificationOngoing: true`) تا سوایپ ناخواسته سرویس را نکشد.
- `lib/services/library_service.dart`: درخواست مجوز اعلان از اسکن کتابخانه جدا شد.

## ۲) پخش در پس‌زمینه (MIUI/HyperOS)

- در اولین پخش، استثنای «بهینه‌سازی باتری» با دیالوگ توضیحی درخواست می‌شود
  (مجوز `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` به مانیفست اضافه شد).
- کارت «اعلان و پخش در پس‌زمینه» در تنظیمات: وضعیت اعلان/باتری + دکمه‌ی اصلاح + راهنمای MIUI.
- جدا شدن هدفون از جک (becomingNoisy) پخش را pause می‌کند؛ در pause اعلان و سرویس زنده می‌مانند.

## ۳) انیمیشن خلاقانه‌ی تعویض آهنگ — «حباب‌ترکی»

- `lib/widgets/track_switch_fx.dart` (جدید): در صفحه‌ی پخش، محتوای قبلی با جهتِ
  دکمه‌ی «بعدی/قبلی» بیرون سُر می‌خورد و بزرگ/محو می‌شود؛ ۱۲ حباب نارنجی از مرکز
  می‌ترکند و محتوای جدید با چشمک فنری (easeOutBack) وارد می‌شود.
- جهت انیمیشن از `AudioController.transitionDirection` (جدید) می‌آید.
- مینی‌پلیر: عنوان/خواننده با AnimatedSwitcher جهت‌دار تعویض می‌شود.

## ۴) انیمیشن آهنگ جاری در لیست‌ها

- `lib/widgets/playing_indicator.dart` (جدید): اکولایزر ۴میله‌ای «مایع» با گرادیان نارنجی؛
  در pause نرم فرود می‌کند اما ردیف جاری قابل تشخیص می‌ماند.
- `lib/widgets/song_tile.dart`: پرده‌ی حباب‌شکل (هم‌شکل Blob خود آهنگ) + اکولایزر
  + کپسول نارنجی ضربان‌دار در لبه‌ی ردیف + ته‌رنگ نارنجی ملایم پس‌زمینه.
  در کتابخانه، صف پخش و پلی‌لیست‌ها به‌طور خودکار اعمال می‌شود.

## ۵) انیمیشن حبابی در حال پخش (صفحه‌ی پخش)

- `lib/widgets/bubble_orbit.dart` (جدید): ۵ حباب روی مدار بیضی‌وار مایل دور کاور
  (عبور از جلو/عقب = توهم سه‌بعدی) + ۶ حباب ریز «شامپاینی» صعودی از قوس پایین.
- `PlayingArtwork` پارامتر `bubbles` گرفت (فقط صفحه‌ی پخش؛ ریتم نبض ۲.۴s تم).

## ۶) دارک‌مود/لایت‌مود

- ماتریس دوتایی فیلتر تیره عددی بازبینی شد ✓؛ اسپلش از `?android:colorBackground`
  تم را دنبال می‌کند ✓؛ همه‌ی اجزای جدید با هر دو حالت هم‌خوانی رنگی دارند.
- تنها مورد بهداشتی: import غیرضروری `foundation` در `library_provider.dart` حذف شد.

## ۷) جزیره‌ی پویا — دور دوربین (ویژگی جدید)

- وابستگی جدید: `flutter_overlay_window: ^1.0.2` (فقط اندروید؛ بدون تداخل).
- `lib/overlay/island_app.dart` (جدید): کپسول چارکول ۳۰۰×۷۶dp با کاور حبابی چرخان،
  عنوان، اکولایزر و هاله‌ی نارنجی نبض‌دار — در موتور جدا، روی همه‌ی اپ‌ها.
- `lib/services/island_service.dart` (جدید): همگام‌سازی وضعیت (shareData) + کنترل لمسی.
- تعامل: ضربه = پخش/توقف، دوبارضربه = بعدی، نگه‌داشتن = قبلی؛ قابل جابه‌جایی با کشیدن.
- مجوزها: `SYSTEM_ALERT_WINDOW` + `FOREGROUND_SERVICE_SPECIAL_USE` + سرویس
  `OverlayService` در مانیفست. سوییچ روشن/خاموش در تنظیمات.
- نکته: اعلان پخشِ سالم حالا «اعلان متمرکز» HyperOS را هم فعال می‌کند (کاور دور
  دوربین توسط خود سیستم).

## نصب و تست

```bash
flutter pub get
flutter run
```

پس از اولین پخش، پنجره‌های مجوز اعلان و باتری را تأیید کنید. در MIUI:
«تنظیمات ← اعلان‌ها ← yona Player» همه‌ی کانال‌ها روشن، و در «مصرف باتری»
حالت «بدون محدودیت» + «خودکار راه‌اندازی» (Autostart) فعال باشد. برای جزیره:
مجوز «نمایش روی صفحه» و «نمایش پنجره‌های شناور در پس‌زمینه» را بدهید.

## فایل‌های تغییر‌یافته/افزوده

| فایل | تغییر |
|---|---|
| `pubspec.yaml` | افزودن flutter_overlay_window ^1.0.2 |
| `android/app/src/main/AndroidManifest.xml` | مجوزهای SYSTEM_ALERT_WINDOW، FGS specialUse، battery + سرویس OverlayService |
| `lib/main.dart` | overlayMain، مجوزها پیش از AudioService.init، سرویس جزیره، اعلان چسبیده |
| `lib/app.dart` | کلید ناوبر ریشه برای دیالوگ‌های سرویس‌ها |
| `lib/services/permissions_service.dart` | **جدید** — جریان مجوز اعلان/باتری |
| `lib/services/island_service.dart` | **جدید** — همگام‌سازی جزیره |
| `lib/overlay/island_app.dart` | **جدید** — رابط جزیره‌ی پویا |
| `lib/services/audio_controller.dart` | جهت تعویض ترک + becomingNoisy |
| `lib/state/player_provider.dart` | گِیت مجوز در پخش + افشای جهت |
| `lib/services/library_service.dart` | جداسازی مجوز اعلان از اسکن |
| `lib/services/preferences_service.dart` | کلیدهای جزیره و پرچم‌های مجوز |
| `lib/widgets/track_switch_fx.dart` | **جدید** — حباب‌ترکی تعویض آهنگ |
| `lib/widgets/bubble_orbit.dart` | **جدید** — حباب مداری/صعودی/ترکی |
| `lib/widgets/playing_indicator.dart` | **جدید** — اکولایزر مایع |
| `lib/widgets/song_tile.dart` | نشان‌های ضربان‌دار ردیف جاری |
| `lib/widgets/track_artwork.dart` | پارامتر bubbles برای PlayingArtwork |
| `lib/widgets/mini_player.dart` | تعویض نرم جهت‌دار عنوان |
| `lib/screens/now_playing_screen.dart` | حباب‌ترکی + حباب‌های دور کاور |
| `lib/screens/settings_screen.dart` | کارت اعلان/پس‌زمینه + سوییچ جزیره |
| `lib/state/library_provider.dart` | پاک‌سازی import |

**تأیید کیفیت:** `flutter pub get` ✓ — `flutter analyze`: صفر خطا و هشدار ✓ —
`flutter test`: همه‌ی تست‌ها پاس ✓
