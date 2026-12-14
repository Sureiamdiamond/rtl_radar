<p align="center">
  <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/images/banner.png" alt="RTL Radar" width="100%">
</p>

<p align="center">
  <a href="https://pub.dev/packages/rtl_radar"><img src="https://img.shields.io/pub/v/rtl_radar.svg?color=40C4FF" alt="pub version"></a>
  <a href="https://github.com/Sureiamdiamond/rtl_radar/actions/workflows/ci.yaml"><img src="https://github.com/Sureiamdiamond/rtl_radar/actions/workflows/ci.yaml/badge.svg" alt="CI"></a>
  <a href="https://github.com/Sureiamdiamond/rtl_radar/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="MIT license"></a>
  <a href="https://sureiamdiamond.github.io/rtl_radar/"><img src="https://img.shields.io/badge/demo-live-2979FF.svg" alt="Live demo"></a>
</p>

<div dir="rtl">

<p align="center">
  <b>خطاهای چیدمان راست‌به‌چپ و متن دوجهته را در اپ Flutter خود پیدا کنید، همراه با فایل و خطِ دقیقی که باید اصلاح شود.</b><br>
  <a href="https://sureiamdiamond.github.io/rtl_radar/">دموی زنده</a> · <a href="https://github.com/Sureiamdiamond/rtl_radar/blob/main/README.md">English</a>
</p>

</div>

<div dir="rtl">

## چرا

- **باگ‌های RTL تا وقتی کسی زبان را عوض نکند دیده نمی‌شوند.** چیدمانی که در انگلیسی کاملاً درست به نظر می‌رسد، ممکن است در فارسی یا عربی به هم بریزد و تا وقتی کاربری گزارش ندهد، کسی متوجه نمی‌شود.
- **APIهای غیرجهت‌دار `Flutter` بی‌صدا خراب می‌شوند.** `EdgeInsets.only(left: 24)`، `Alignment.centerLeft`، `Positioned(right: 12)` و `TextAlign.left` وقتی چیدمان آینه می‌شود، سمت فیزیکی خود را حفظ می‌کنند، پس فاصله‌ها در جای اشتباه قرار می‌گیرند.
- **خطاهای متن دوجهته به‌سختی دیده می‌شوند.** شماره تلفنی مثل `+98 912 123 4567` یا نام محصولی مثل `C++` داخل یک جمله‌ی فارسی ممکن است ارقامش برعکس یا نمادهایش در سمت اشتباه نمایش داده شوند.

`rtl_radar` روی صفحه‌ی زنده‌ی اپ شما اجرا می‌شود، این مشکلات را برجسته می‌کند و به شما می‌گوید چه چیزی را تغییر دهید.

## امکانات

- هر مشکل را روی صفحه با یک نشان شماره‌دار و یک کادر مشخص می‌کند.
- مسیر منبع هر `widget` را به شکل `file:line:column` نشان می‌دهد؛ این کار با ردیابی ساخت `widget` در Flutter انجام می‌شود. فقط `widget`هایی که خودتان نوشته‌اید گزارش می‌شوند.
- برای هر مشکل یک اصلاح قابل کپی ارائه می‌دهد، مثل `EdgeInsetsDirectional.only(start: 24)`.
- دکمه‌ی Flip جهت متن را برعکس می‌کند تا هر دو جهت را بررسی کنید. می‌توانید فقط ویجت مورد انتخاب‌شده را برعکس کنید (پیش‌فرض) یا کل برنامه را.
- نمای فهرستی از همه‌ی مشکلات با دکمه‌های قبلی و بعدی.
- متد `printReport()` روی کنترلر، کل گزارش را در کنسول چاپ می‌کند.
- هشت قانون داخلی و امکان تعریف قوانین سفارشی خودتان.
- با `RtlIgnore` یک زیردرخت را نادیده بگیرید، یا با `ignorePaths` فایل‌ها را بر اساس مسیرشان کنار بگذارید.
- به هیچ چیزی جز SDK فلاتر وابسته نیست.
- در بیلدهای release به‌طور پیش‌فرض غیرفعال است.

## امتحانش کنید

[دموی زنده](https://sureiamdiamond.github.io/rtl_radar/) را باز کنید: یک صفحه‌ی فروشگاه فارسی با سوئیچی بین نسخه‌ی دارای باگ و نسخه‌ی اصلاح‌شده. RTL Radar روشن شروع می‌شود؛ روی یکی از نشان‌های شماره‌دار بزنید تا مشکل و اصلاحش را ببینید، یا به نسخه‌ی درست بروید و ببینید شمارش به صفر می‌رسد. (دموی وب یک build از نوع release است، پس مسیر فایل‌ها را نشان نمی‌دهد. برای دیدنشان، [نمونه](https://github.com/Sureiamdiamond/rtl_radar/tree/main/example) را در حالت debug اجرا کنید.)

</div>

<p align="center">
  <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/tour.gif" width="300" alt="تور RTL Radar">
</p>

| **۱. روشن کردن** | **۲. زدن روی نشان** | **۳. فهرست همه مشکلات** |
| :---: | :---: | :---: |
| <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/overview.gif" width="200" alt="۱. روشن کردن"> | <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/details.gif" width="200" alt="۲. زدن روی نشان"> | <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/list.gif" width="200" alt="۳. فهرست همه مشکلات"> |

| **۴. برعکس کردن جهت** | **۵. اصلاح؛ شمارش صفر می‌شود** |
| :---: | :---: |
| <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/flip.gif" width="200" alt="۴. برعکس کردن جهت"> | <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/fix.gif" width="200" alt="۵. اصلاح؛ شمارش صفر می‌شود"> |

<div dir="rtl">

## نصب

</div>

```sh
flutter pub add rtl_radar
```

<div dir="rtl">

## شروع سریع

</div>

```dart
import 'package:flutter/material.dart';
import 'package:rtl_radar/rtl_radar.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      builder: RtlRadar.builder(),
      home: const HomePage(), // your screen
    );
  }
}
```

<div dir="rtl">

`overlay` به‌طور پیش‌فرض خاموش است. برای روشن کردنش روی برچسب کپسولی **RTL Radar** در گوشه‌ی پایین‑چپ بزنید. با `initiallyActive: true` می‌توانید آن را از ابتدا روشن شروع کنید.

### ترکیب با `builder` موجود

اگر اپ شما از قبل `MaterialApp.builder` دارد، خودتان `child` را بپیچید:

</div>

```dart
MaterialApp(
  builder: (context, child) => RtlRadar(
    child: MyOtherWrapper(child: child!),
  ),
  home: const HomePage(),
)
```

<div dir="rtl">

پارامترهای `RtlRadar.builder()` عبارت‌اند از `enabled`، `rules`، `ignorePaths`، `initiallyActive` و `showInfo`. سازنده‌ی `RtlRadar` همچنین `scanInterval` را می‌پذیرد.

## قوانین

| شناسه قانون | شدت | کد اشتباه | اصلاح |
| --- | --- | --- | --- |
| `directional-insets` | خطا | `EdgeInsets.only(left: 24)` | `EdgeInsetsDirectional.only(start: 24)` |
| `directional-alignment` | خطا | `Alignment.centerLeft` | `AlignmentDirectional.centerStart` |
| `directional-borders` | خطا | `BorderRadius.only(topLeft: Radius.circular(16))`، یا یک `Border` که دو طرف چپ و راستش متفاوت است | `BorderRadiusDirectional.only(topStart: Radius.circular(16))`، یا `BorderDirectional` |
| `directional-positioned` | خطا | `Positioned(right: 12, ...)` | `PositionedDirectional(end: 12, ...)` |
| `text-align` | هشدار | `TextAlign.left` | `TextAlign.start` |
| `mirrored-icons` | هشدار | `Icon(Icons.keyboard_arrow_right)` | `Icon(Icons.chevron_right)` |
| `bidi-text` | هشدار | `Text('+98 912 123 4567')` | `Text(BidiFix.ltr('+98 912 123 4567'))` |
| `hardcoded-direction` | اطلاع | `Row(textDirection: TextDirection.ltr, ...)` | `textDirection` را حذف کنید، یا اگر عمدی است، ویجت را در `RtlIgnore` قرار دهید |

توضیحات:

- قانون `directional-positioned` ویجت‌های `Positioned` را که `left` و `right` آن‌ها برابرند، مثل `Positioned.fill`، نادیده می‌گیرد.
- مواردِ `info` پنهان‌اند، مگر اینکه `showInfo: true` بدهید.

## متن دوجهته

مشکلات دوجهته از ترکیب متن چپ‌به‌راست و راست‌به‌چپ در یک رشته به وجود می‌آیند. `BidiAnalyzer` (که آن هم export شده است) سه نوع مشکل را گزارش می‌کند:

**۱. `foreignDirectionEdges`:** کل یک رشته برخلاف جهت پاراگراف است و با علامت نگارشی یا عدد شروع یا تمام می‌شود. مثال تحلیلگر `Hello!` در چیدمان RTL است که به صورت `!Hello` نمایش داده می‌شود.

</div>

```dart
// Before
Text('Hello!')

// After
Text('Hello!', textDirection: TextDirection.ltr)
// or
Text(BidiFix.ltr('Hello!'))
```

<div dir="rtl">

**۲. `reorderedNumbers`:** رشته‌ای که فقط عدد و نماد دارد داخل یک پاراگراف RTL قرار گرفته، پس گروه‌هایش به ترتیب معکوس نمایش داده می‌شوند. `+98 912 123 4567` به صورت `4567 123 912 98+` نشان داده می‌شود.

</div>

```dart
// Before
Text('+98 912 123 4567')

// After
Text(BidiFix.ltr('+98 912 123 4567'))
```

<div dir="rtl">

**۳. `detachedSymbols`:** نمادهایی که به یک کلمه‌ی با جهت مخالف چسبیده‌اند، از آن جدا می‌شوند. `C++` یا `.NET` داخل یک جمله‌ی فارسی ممکن است به صورت `++C` یا `NET.` نمایش داده شوند.

</div>

```dart
// Before
Text('من با C++ و .NET کار می‌کنم')

// After
Text(BidiFix.fix('من با C++ و .NET کار می‌کنم', rtl: true))
```

<div dir="rtl">

### توابع کمکی `BidiFix`

`BidiFix` متن را داخل `isolate`های یونیکد می‌پیچد؛ این `isolate`ها یک قطعه‌ی تعبیه‌شده را کنار هم نگه می‌دارند، بدون اینکه روی متن اطرافش اثری بگذارند. موتور متن Flutter از آن‌ها پشتیبانی می‌کند.

| تابع | نتیجه |
| --- | --- |
| `BidiFix.ltr(text)` | همیشه از چپ به راست چیده می‌شود؛ مثلاً برای شماره تلفن یا نام انگلیسی |
| `BidiFix.rtl(text)` | همیشه از راست به چپ چیده می‌شود |
| `BidiFix.auto(text)` | جهت از اولین حرف قوی خود متن پیروی می‌کند؛ برای محتوای کاربر مناسب است |
| `BidiFix.fix(text, rtl: true)` | هر مشکلی را که `BidiAnalyzer` پیدا کند می‌پیچد، و اگر مشکلی نباشد، `text` را بدون تغییر برمی‌گرداند |

اگر خواستید متن را خودتان بررسی کنید، `BidiAnalyzer.analyze(text, rtl: true)` فهرستی از اشیای `BidiIssue` را برای آن رشته برمی‌گرداند.

## کنترل از داخل کد

با `RtlRadarController` می‌توانید رادار را روشن کنید، جزئیات یک مشکل یا فهرست را باز کنید، جهت را برعکس کنید و به مشکلات پیدا‌شده دسترسی داشته باشید. برای تست‌های integration، گرفتن اسکرین‌شات و دموهای راهنما مفید است (گیف‌های بالا هم همین‌طور ضبط شده‌اند).

</div>

```dart
final radar = RtlRadarController();

MaterialApp(
  builder: RtlRadar.builder(controller: radar),
  home: const HomePage(),
);

radar.isActive = true;      // same as tapping the pill
radar.select(0);            // show the first issue's details
radar.isListOpen = true;    // show every issue
radar.isFlipped = true;     // preview the other direction
radar.flipScope = RtlFlipScope.app; // flip the whole app (default: selected widget only)
print(radar.issues.length); // what is on screen right now
```

<div dir="rtl">

## استفاده در تست‌ها

کل اپ را در یک `widget test` اسکن کنید و اگر مشکلی پیدا شد، تست را شکست دهید:

</div>

```dart
testWidgets('home screen has no RTL issues', (tester) async {
  await tester.pumpWidget(const MyApp());
  final issues = RtlScanner().scanApp();
  expect(issues, isEmpty, reason: formatRtlReport(issues));
});
```

<div dir="rtl">

`formatRtlReport` همان متن خوانای گزارشی را برمی‌گرداند که `RtlRadarController.printReport()` چاپ می‌کند.

## نادیده گرفتن موارد

</div>

<div dir="rtl">

- **`RtlIgnore`** کل زیردرخت خودش را نادیده می‌گیرد. از آن برای ویجت‌هایی استفاده کنید که عمداً به جهت خاصی وابسته‌اند، مثل فیلد شماره تلفن:

</div>

```dart
RtlIgnore(
  child: Text('+98 912 123 4567'),
)
```

<div dir="rtl">

- **`ignorePaths`** ویجت‌هایی را نادیده می‌گیرد که مسیر فایل سازنده‌شان شامل یکی از رشته‌های داده‌شده باشد:

</div>

```dart
RtlRadar.builder(ignorePaths: ['/generated/'])
```

<div dir="rtl">

- **`showInfo: true`** موارد `info` را هم نشان می‌دهد، مثل مقادیر `textDirection` که مستقیم در کد نوشته شده‌اند.

## قوانین سفارشی

از `RtlRule` ارث‌بری کنید، سپس قانون خود را کنار قوانین داخلی به `rules` بدهید:

</div>

```dart
import 'package:flutter/material.dart';
import 'package:rtl_radar/rtl_radar.dart';

class PersianLtrRule extends RtlRule {
  const PersianLtrRule();

  @override
  String get id => 'persian-text-forced-ltr';

  @override
  void check(RtlRuleContext context) {
    final Widget w = context.widget;
    if (w is! Text) return;
    final String? text = w.data;
    if (w.textDirection != TextDirection.ltr || text == null) return;
    if (!RegExp(r'[؀-ۿ]').hasMatch(text)) return;
    context.report(
      RtlSeverity.warning,
      'Persian text is forced to LTR and will be displayed in the wrong order.',
      suggestion: 'Remove textDirection so the text inherits the app direction.',
    );
  }
}

// Usage
RtlRadar.builder(rules: [...RtlRules.all, const PersianLtrRule()]);
```

<div dir="rtl">

متد `check` روی هر ویجتی که ساخته‌اید اجرا می‌شود. برای هر مشکل `context.report(severity, message, suggestion: ...)` را صدا بزنید و با خواندن `context.isRtl` یا `context.textDirection` تصمیم بگیرید چه چیزی را گزارش کنید.

## نحوه‌ی کار

`rtl_radar` درخت `element` صفحه‌ی شما را پیمایش می‌کند. موقعیت ساخت هر ویجت را می‌خواند (همان داده‌ای که Flutter DevTools با `--track-widget-creation` استفاده می‌کند)، بنابراین فقط ویجت‌هایی را نگه می‌دارد که خودتان نوشته‌اید و ویجت‌های داخل Flutter یا پکیج‌های pub را کنار می‌گذارد. هر قانون ویجتی را که دریافت می‌کند بررسی می‌کند و مشکلات را گزارش می‌دهد. سپس overlay روی هر مشکل یک کادر و یک نشان می‌کشد، و پنل جزئیات پیام، اصلاح و مکان منبع را نشان می‌دهد.

## پیش‌نیازها

- `Flutter` نسخه‌ی ۳٫۲۹ یا جدیدتر (`Dart` نسخه‌ی ۳٫۷+).
- شماره‌ی خط و فایل منبع به حالت debug نیاز دارد، یعنی اجرا از IDE یا با `flutter run` یا `flutter test`. بدون ردیابی ساخت (در buildهای release و profile، مثل دموی وب)، رادار همچنان کار می‌کند: ساختار داخلی ویجت‌های خودِ Flutter را کنار می‌گذارد و بقیه را بررسی می‌کند، ولی محل فایل را نمی‌تواند نشان دهد.

## مجوز

MIT © [Parsa Banitaba](https://parsabanitaba.ir). متن کامل را در [LICENSE](https://github.com/Sureiamdiamond/rtl_radar/blob/main/LICENSE) ببینید.

</div>
