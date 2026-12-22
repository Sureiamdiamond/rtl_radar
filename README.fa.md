<p align="center">
  <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/images/banner.png" alt="RTL Radar finds right-to-left layout and bidi text bugs in your Flutter app and fixes most of them with one command" width="100%">
</p>

<p align="center">
  <a href="https://pub.dev/packages/rtl_radar"><img src="https://img.shields.io/pub/v/rtl_radar?logo=dart&color=0175C2" alt="pub version"></a>
  <a href="https://pub.dev/packages/rtl_radar/score"><img src="https://img.shields.io/pub/points/rtl_radar?logo=dart&color=0175C2" alt="pub points"></a>
  <a href="https://pub.dev/packages/rtl_radar"><img src="https://img.shields.io/pub/likes/rtl_radar?logo=dart&color=0175C2" alt="pub likes"></a>
  <a href="https://github.com/Sureiamdiamond/rtl_radar/actions/workflows/ci.yaml"><img src="https://github.com/Sureiamdiamond/rtl_radar/actions/workflows/ci.yaml/badge.svg" alt="CI"></a>
  <a href="https://github.com/Sureiamdiamond/rtl_radar/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="MIT license"></a>
  <img src="https://img.shields.io/badge/Flutter-3.29%2B-02569B?logo=flutter" alt="Flutter 3.29 or newer">
</p>

<div dir="rtl">

<p align="center">
  <b>باگ‌های چیدمان راست‌به‌چپ و متن دوجهته را در اپ فلاترتان پیدا کنید، با فایل و خط دقیق، و بیشترشان را با یک دستور درست کنید.</b>
</p>

<p align="center">
  <a href="https://sureiamdiamond.github.io/rtl_radar/"><b>دموی زنده</b></a> &nbsp;·&nbsp;
  <a href="#شروع-سریع">شروع سریع</a> &nbsp;·&nbsp;
  <a href="#اصلاح-خودکار">اصلاح خودکار</a> &nbsp;·&nbsp;
  <a href="#قوانین">قوانین</a> &nbsp;·&nbsp;
  <a dir="ltr" href="#استفاده-در-ci">CI</a> &nbsp;·&nbsp;
  <a dir="rtl" href="https://pub.dev/documentation/rtl_radar/latest/">مستندات API</a> &nbsp;·&nbsp;
  <a dir="ltr" href="https://github.com/Sureiamdiamond/rtl_radar/blob/main/README.md">English</a>
</p>

</div>

<div dir="rtl">

## قبل و بعد

</div>

```dart
// Before: the space stays on the left when the layout flips
Padding(padding: EdgeInsets.only(left: 24), child: label)
Positioned(right: 12, top: 0, child: badge)

// After: the space follows the reading direction
Padding(padding: EdgeInsetsDirectional.only(start: 24), child: label)
PositionedDirectional(end: 12, top: 0, child: badge)
```

<div dir="rtl">

رادار خط‌های «قبل» را روی صفحه‌ی زنده‌ی اپ پیدا می‌کند و نسخه‌ی «بعد» را پیشنهاد می‌دهد. بعد با یک دستور، خودش کد را بازنویسی می‌کند:

</div>

```sh
dart run rtl_radar:fix
```

<p align="center">
  <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/autofix.gif" width="100%" alt="دستور fix شش تغییر را نشان می‌دهد و اعمال می‌کند">
</p>

<div dir="rtl">

## شروع سریع

۱. پکیج را اضافه کنید:

</div>

```sh
flutter pub add rtl_radar
```

<div dir="rtl">

۲. در <code dir="ltr">MaterialApp</code> بنویسید <code dir="ltr">builder: RtlRadar.builder()</code>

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

۳. برنامه را اجرا کنید و روی دکمه‌ی **RTL Radar** در گوشه‌ی پایین‑چپ بزنید تا رادار روشن شود. برای دیدن مشکل و راه درست کردنش، روی یکی از نشان‌های شماره‌دار بزنید.

## چرا

- **باگ‌های RTL تا وقتی کسی زبان را عوض نکند دیده نمی‌شوند.** چیدمانی که در انگلیسی کاملاً درست است، ممکن است در فارسی یا عربی به هم بریزد و تا وقتی کاربری گزارش ندهد، کسی متوجه نمی‌شود.
- **کدهای left و right در فلاتر بی‌صدا خراب می‌شوند.** مقدارهایی مثل <code dir="ltr">EdgeInsets.only(left: 24)</code>، <code dir="ltr">Alignment.centerLeft</code>، <code dir="ltr">Positioned(right: 12)</code> و <code dir="ltr">TextAlign.left</code> وقتی چیدمان آینه می‌شود در همان سمت قبلی می‌مانند، پس فاصله‌ها در جای اشتباه قرار می‌گیرند.
- **باگ‌های متن دوجهته سخت به چشم می‌آیند.** شماره تلفنی مثل <code dir="ltr">+98 912 123 4567</code> یا اسمی مثل <code dir="ltr">C++</code> وسط یک جمله‌ی فارسی ممکن است به‌هم‌ریخته نشان داده شود.

رادار روی صفحه‌ی زنده‌ی اپ اجرا می‌شود، این مشکلات را نشان می‌دهد و می‌گوید چه چیزی را تغییر دهید.

## امکانات

- هر مشکل را روی صفحه با یک کادر و یک نشان شماره‌دار مشخص می‌کند. مشکلی که انتخاب کرده‌اید می‌درخشد.
- محل دقیق هر مشکل را به شکل <code dir="ltr">file:line:column</code> نشان می‌دهد و فقط ویجت‌هایی را گزارش می‌کند که خودتان نوشته‌اید.
- کد را خودش درست می‌کند: <code dir="ltr">dart run rtl_radar:fix</code> تغییرها را نشان می‌دهد و با <code dir="ltr">--apply</code> آن‌ها را در فایل‌ها می‌نویسد ([توضیح بیشتر](#اصلاح-خودکار)).
- برای هر مشکل کد درست را پیشنهاد می‌دهد و می‌توانید آن را کپی کنید، مثل <code dir="ltr">EdgeInsetsDirectional.only(start: 24)</code>.
- دکمه‌ی Flip جهت را برعکس می‌کند تا هر دو حالت را ببینید: فقط برای ویجت انتخاب‌شده (پیش‌فرض) یا برای کل اپ.
- فهرست همه‌ی مشکلات، با فیلترهای <code dir="ltr">All</code>، <code dir="ltr">Errors</code>، <code dir="ltr">Warnings</code> و <code dir="ltr">Info</code> و دکمه‌های قبلی و بعدی.
- برای پروژه‌های بزرگ: با <code dir="ltr">RtlBaseline</code> مشکلات فعلی را ثبت کنید تا CI فقط با مشکل جدید خطا بدهد.
- گزارش را به JSON یا Markdown خروجی می‌دهد: با <code dir="ltr">formatRtlReportJson</code> و <code dir="ltr">formatRtlReportMarkdown</code>، یا روی کنترلر با <code dir="ltr">exportJson()</code> و <code dir="ltr">exportMarkdown()</code>.
- متد <code dir="ltr">printReport()</code> روی کنترلر، کل گزارش را در کنسول چاپ می‌کند.
- ده قانون داخلی دارد و می‌توانید قانون خودتان را هم اضافه کنید.
- با <code dir="ltr">RtlIgnore</code> یک بخش از صفحه را کنار می‌گذارید و با <code dir="ltr">ignorePaths</code> فایل‌های یک مسیر را.
- به هیچ چیزی جز SDK فلاتر وابسته نیست.
- در نسخه‌ی release به‌طور پیش‌فرض خاموش است.

## امتحانش کنید

[دموی زنده](https://sureiamdiamond.github.io/rtl_radar/) را باز کنید: یک صفحه‌ی فروشگاه فارسی که می‌توانید بین نسخه‌ی باگ‌دار و نسخه‌ی درستش جابه‌جا شوید. رادار از اول روشن است. روی یکی از نشان‌های شماره‌دار بزنید تا مشکل و راه درست کردنش را ببینید، یا به نسخه‌ی درست بروید و ببینید تعداد مشکلات صفر می‌شود. (دموی وب نسخه‌ی release است و محل فایل‌ها را نشان نمی‌دهد. برای دیدن آن، [نمونه](https://github.com/Sureiamdiamond/rtl_radar/tree/main/example) را در حالت debug اجرا کنید.)

</div>

<p align="center">
  <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/tour.gif" width="300" alt="تور RTL Radar">
</p>

<div dir="rtl">

| **۱. روشن کردن** | **۲. زدن روی نشان** | **۳. فهرست همه‌ی مشکلات** |
| :---: | :---: | :---: |
| <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/overview.gif" width="200" alt="۱. روشن کردن"> | <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/details.gif" width="200" alt="۲. زدن روی نشان"> | <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/list.gif" width="200" alt="۳. فهرست همه‌ی مشکلات"> |

| **۴. برعکس کردن جهت** | **۵. بعد از اصلاح، تعداد صفر می‌شود** |
| :---: | :---: |
| <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/flip.gif" width="200" alt="۴. برعکس کردن جهت"> | <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/fix.gif" width="200" alt="۵. بعد از اصلاح، تعداد صفر می‌شود"> |

## تنظیمات

رادار به‌طور پیش‌فرض خاموش است. برای روشن کردنش روی دکمه‌ی **RTL Radar** در گوشه‌ی پایین‑چپ بزنید. اگر <code dir="ltr">initiallyActive: true</code> بدهید، از همان اول روشن است.

### اگر از قبل <code dir="ltr">builder</code> دارید

اگر اپ شما از قبل <code dir="ltr">MaterialApp.builder</code> دارد، خودتان <code dir="ltr">child</code> را داخل <code dir="ltr">RtlRadar</code> بگذارید:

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

پارامترهای <code dir="ltr">RtlRadar.builder()</code> عبارت‌اند از <code dir="ltr">enabled</code>، <code dir="ltr">rules</code>، <code dir="ltr">ignorePaths</code>، <code dir="ltr">initiallyActive</code>، <code dir="ltr">showInfo</code>، <code dir="ltr">controller</code> و <code dir="ltr">animate</code>. سازنده‌ی <code dir="ltr">RtlRadar</code> پارامتر <code dir="ltr">scanInterval</code> را هم دارد.

## قوانین

ده قانون داخلی:

| شناسه‌ی قانون | شدت | کد اشتباه | اصلاح |
| --- | --- | --- | --- |
| `directional-insets` | خطا | `EdgeInsets.only(left: 24)` | `EdgeInsetsDirectional.only(start: 24)` |
| `directional-alignment` | خطا | `Alignment.centerLeft` | `AlignmentDirectional.centerStart` |
| `directional-borders` | خطا | `BorderRadius.only(topLeft: Radius.circular(16))`، یا یک `Border` که چپ و راستش فرق دارد | `BorderRadiusDirectional.only(topStart: Radius.circular(16))`، یا `BorderDirectional` |
| `directional-positioned` | خطا | `Positioned(right: 12, ...)` | `PositionedDirectional(end: 12, ...)` |
| `text-align` | هشدار | `TextAlign.left` | `TextAlign.start` |
| `mirrored-icons` | هشدار | `Icon(Icons.keyboard_arrow_right)` | `Icon(Icons.chevron_right)` |
| `bidi-text` | هشدار | `Text('+98 912 123 4567')` | `Text(BidiFix.ltr('+98 912 123 4567'))` |
| `hardcoded-direction` | اطلاع | `Row(textDirection: TextDirection.ltr, ...)` | `textDirection` را حذف کنید، یا اگر عمدی است، ویجت را در `RtlIgnore` قرار دهید |
| `transform-offset` | هشدار | &lrm;`Transform.translate(offset: Offset(12, 0), ...)`&lrm; | &lrm;`Transform.translate(offset: Offset(12 * (Directionality.of(context) == TextDirection.rtl ? -1 : 1), 0), ...)`&lrm;، که در RTL مقدار `dx` را منفی می‌کند |
| `hardcoded-directionality` | اطلاع | `Directionality(textDirection: TextDirection.ltr, ...)` | آن را حذف کنید تا جهت اپ به ارث برسد، یا اگر عمدی است، ویجت را در `RtlIgnore` قرار دهید |

توضیحات:

- قانون <code dir="ltr">directional-positioned</code> ویجت‌های <code dir="ltr">Positioned</code> را که <code dir="ltr">left</code> و <code dir="ltr">right</code> آن‌ها برابرند، مثل <code dir="ltr">Positioned.fill</code>، نادیده می‌گیرد.
- قانون <code dir="ltr">hardcoded-direction</code> مقدار <code dir="ltr">textDirection</code> را روی <code dir="ltr">Row</code>، <code dir="ltr">Column</code>، <code dir="ltr">Wrap</code> و <code dir="ltr">Stack</code> بررسی می‌کند، و <code dir="ltr">hardcoded-directionality</code> ویجت‌های <code dir="ltr">Directionality</code> را.
- قانون <code dir="ltr">transform-offset</code> علاوه بر <code dir="ltr">Transform</code>، ویجت <code dir="ltr">FractionalTranslation</code> را هم بررسی می‌کند.
- مواردِ <code dir="ltr">info</code> پنهان‌اند، مگر اینکه <code dir="ltr">showInfo: true</code> بدهید.

## اصلاح خودکار

دستور <code dir="ltr">dart run rtl_radar:fix</code> فایل‌های Dart داخل <code dir="ltr">lib</code> را می‌خواند و کدهای left/right را به start/end تبدیل می‌کند. لازم نیست اپ اجرا شود، پس صفحه‌هایی را هم که باز نکرده‌اید پوشش می‌دهد. تا وقتی <code dir="ltr">--apply</code> ندهید فقط تغییرها را نشان می‌دهد:

</div>

```sh
dart run rtl_radar:fix           # preview
dart run rtl_radar:fix --apply   # write the changes
dart format . && flutter analyze # then check the result
```

<div dir="rtl">

**شروع کدام سمت است؟** پیش‌فرض این است که صفحه‌ها برای زبانی چپ‌به‌راست طراحی شده‌اند، پس <code dir="ltr">left</code> به <code dir="ltr">start</code> تبدیل می‌شود. اگر اپ شما از اول برای فارسی یا عربی طراحی شده، <code dir="ltr">--rtl</code> را اضافه کنید تا <code dir="ltr">right</code> به <code dir="ltr">start</code> تبدیل شود. با انتخاب درست، ظاهر اپ در زبان خودش تغییر نمی‌کند و در جهت دیگر هم درست آینه می‌شود.

| قانون | چه چیزی خودکار اصلاح می‌شود |
| --- | --- |
| `directional-insets` | `EdgeInsets.only`&rlm;، `EdgeInsets.fromLTRB` |
| `directional-alignment` | `Alignment.centerLeft` و بقیه‌ی ثابت‌های چپ و راست |
| `directional-borders` | `BorderRadius.only`&rlm;، `BorderRadius.horizontal`&rlm;، `Border` |
| `directional-positioned` | `Positioned`&rlm;، `AnimatedPositioned` |
| `text-align` | `TextAlign.left`&rlm;، `TextAlign.right` |
| `mirrored-icons` | `Icons.keyboard_arrow_left`&rlm;، `Icons.keyboard_arrow_right` و مدل‌های دیگرشان |

بقیه‌ی قوانین به تصمیم شما نیاز دارند و در خود رادار نشان داده می‌شوند.

**محتاط عمل می‌کند.** یک مقدار فقط وقتی تغییر می‌کند که مستقیم به پارامتری از فلاتر داده شده باشد که نوع جهت‌دار را قبول می‌کند. به بقیه، مثل <code dir="ltr">final EdgeInsets p = EdgeInsets.only(left: 8)</code> یا <code dir="ltr">InkWell.borderRadius</code>، دست نمی‌زند و فاصله‌ها و گوشه‌هایی از این نوع را فهرست می‌کند تا خودتان نگاه کنید. در آزمایش روی بیش از ۲۶۰۰ فایل از کد، تست‌ها و نمونه‌های خود فلاتر، بیش از ۵۶۰ تغییر داد و هیچ خطای جدیدی در analyzer پیدا نشد. با این حال نوع‌های کد شما را نمی‌شناسد، پس اول کامیت کنید و بعد diff را مرور کنید.

| گزینه | کاربرد |
| --- | --- |
| &lrm;`--apply`&lrm; | تغییرها را در فایل‌ها می‌نویسد |
| &lrm;`--rtl`&lrm; | صفحه‌ها برای زبانی راست‌به‌چپ طراحی شده‌اند |
| &lrm;`--rules=<id,id>`&lrm; | فقط همین قوانین را اصلاح می‌کند |
| &lrm;`--set-exit-if-changed`&lrm; | اگر چیزی برای اصلاح باشد با کد ۱ خارج می‌شود؛ مناسب CI |
| `lib/a.dart lib/screens` | به‌جای `lib` این فایل‌ها یا پوشه‌ها را بررسی می‌کند |

برای دست‌نخورده ماندن یک خط، کامنت <code dir="ltr">// rtl_radar: ignore</code> را روی همان خط یا خط بالایی بگذارید، و برای کل فایل <code dir="ltr">// rtl_radar: ignore_file</code> را. کدهای داخل <code dir="ltr">RtlIgnore</code> و <code dir="ltr">Directionality</code> و فایل‌های تولیدشده نادیده گرفته می‌شوند.

از داخل Dart هم در دسترس است: <code dir="ltr">RtlFixer().fix(source)</code> از <code dir="ltr">package:rtl_radar/fixer.dart</code>.

## متن دوجهته

مشکل دوجهته وقتی پیش می‌آید که متن چپ‌به‌راست و راست‌به‌چپ در یک رشته کنار هم باشند. کلاس <code dir="ltr">BidiAnalyzer</code> (که خودتان هم می‌توانید از آن استفاده کنید) سه نوع مشکل را پیدا می‌کند:

**۱. رشته‌ی خلاف جهت (<code dir="ltr">foreignDirectionEdges</code>):** کل رشته برخلاف جهت پاراگراف است و با علامت یا عدد شروع یا تمام می‌شود. مثلاً <code dir="ltr">Hello!</code> در چیدمان RTL به شکل <code dir="ltr">!Hello</code> دیده می‌شود.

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

**۲. عددهای جابه‌جا (<code dir="ltr">reorderedNumbers</code>):** گروه‌های رشته‌ای که فقط عدد و علامت دارد، در پاراگراف RTL برعکس چیده می‌شوند. مثلاً <code dir="ltr">+98 912 123 4567</code> به شکل <code dir="ltr">4567 123 912 98+</code> دیده می‌شود.

</div>

```dart
// Before
Text('+98 912 123 4567')

// After
Text(BidiFix.ltr('+98 912 123 4567'))
```

<div dir="rtl">

**۳. علامت‌های جداشده (<code dir="ltr">detachedSymbols</code>):** علامت‌هایی که به کلمه‌ای با جهت مخالف چسبیده‌اند، از آن جدا می‌شوند. مثلاً <code dir="ltr">C++</code> و <code dir="ltr">.NET</code> وسط یک جمله‌ی فارسی ممکن است به شکل <code dir="ltr">++C</code> و <code dir="ltr">NET.</code> دیده شوند.

</div>

```dart
// Before
Text('من با C++ و .NET کار می‌کنم')

// After
Text(BidiFix.fix('من با C++ و .NET کار می‌کنم', rtl: true))
```

<div dir="rtl">

### توابع کمکی <code dir="ltr">BidiFix</code>

کلاس <code dir="ltr">BidiFix</code> متن را بین کاراکترهای isolate یونیکد می‌گذارد. این کاراکترها یک تکه متن را کنار هم نگه می‌دارند، بدون اینکه روی متن اطرافش اثر بگذارند. موتور متن فلاتر از آن‌ها پشتیبانی می‌کند.

| تابع | نتیجه |
| --- | --- |
| `BidiFix.ltr(text)` | همیشه از چپ به راست چیده می‌شود؛ مثلاً برای شماره تلفن یا نام انگلیسی |
| `BidiFix.rtl(text)` | همیشه از راست به چپ چیده می‌شود |
| `BidiFix.auto(text)` | جهت را از اولین حرف خود متن می‌گیرد؛ برای متنی که کاربر وارد می‌کند مناسب است |
| `BidiFix.fix(text, rtl: true)` | هر مشکلی را که `BidiAnalyzer` پیدا کند درست می‌کند، و اگر مشکلی نباشد `text` را بدون تغییر برمی‌گرداند |

اگر می‌خواهید خودتان متن را بررسی کنید، <code dir="ltr">BidiAnalyzer.analyze(text, rtl: true)</code> مشکلات آن رشته را به شکل فهرستی از <code dir="ltr">BidiIssue</code> برمی‌گرداند.

## کنترل از داخل کد

با <code dir="ltr">RtlRadarController</code> می‌توانید رادار را روشن کنید، جزئیات یک مشکل یا فهرست را باز کنید، جهت را برعکس کنید و به مشکلات پیداشده دسترسی داشته باشید. برای تست‌های integration، گرفتن اسکرین‌شات و ساختن دمو به کار می‌آید (گیف‌های بالا هم همین‌طور ضبط شده‌اند).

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

کل اپ را در یک تست ویجت اسکن کنید تا اگر مشکلی بود، تست رد شود:

</div>

```dart
testWidgets('home screen has no RTL issues', (tester) async {
  await tester.pumpWidget(const MyApp());
  final issues = RtlScanner().scanApp();
  expect(issues, isEmpty, reason: formatRtlReport(issues));
});
```

<div dir="rtl">

تابع <code dir="ltr">formatRtlReport</code> همان متنی را برمی‌گرداند که <code dir="ltr">RtlRadarController.printReport()</code> چاپ می‌کند.

## استفاده در CI

در اپ‌های بزرگ معمولاً نمی‌شود همه‌ی مشکلات را یک‌جا حل کرد. در baseline مشکلاتی را که فعلاً می‌پذیرید ثبت می‌کنید تا تست فقط با مشکل جدید رد شود.

یک بار baseline را از مشکلات فعلی بسازید و فایلش را کامیت کنید:

</div>

```dart
import 'dart:io';

testWidgets('write RTL baseline', (tester) async {
  await tester.pumpWidget(const MyApp());
  File('rtl_baseline.json').writeAsStringSync(
    RtlBaseline.fromIssues(RtlScanner().scanApp()).toJson(),
  );
});
```

<div dir="rtl">

بعد اپ را با آن بررسی کنید. اسکن فقط مشکلاتی را برمی‌گرداند که در baseline نیستند، پس باز هم باید فهرست خالی باشد:

</div>

```dart
testWidgets('no new RTL issues', (tester) async {
  await tester.pumpWidget(const MyApp());
  final baseline = RtlBaseline.fromJson(
    File('rtl_baseline.json').readAsStringSync(),
  );
  final issues = RtlScanner().scanApp(baseline: baseline);
  expect(issues, isEmpty, reason: formatRtlReport(issues));
});
```

<div dir="rtl">

کلید هر مشکل در baseline سه بخش دارد: شناسه‌ی قانون، فایل و پیام. شماره‌ی خط و ستون جزو کلید نیست، پس ویرایش کد اطراف یک مشکل ثبت‌شده آن را باطل نمی‌کند. مشکلات یکسان شمرده می‌شوند: اگر دو مورد ثبت شده باشد، مورد سوم مشکل جدید حساب می‌شود. پیام هم جزو کلید است، پس اگر چیزی داخل پیام عوض شود (مثلاً یک عدد)، آن هم مشکل جدید حساب می‌شود.

برای اینکه بدون اجرای اپ جلوی ورود کد left/right جدید را بگیرید، <code dir="ltr">dart run rtl_radar:fix --set-exit-if-changed</code> را به CI اضافه کنید.

برای artifactهای CI یا کامنت pull request، گزارش را به JSON یا Markdown تبدیل کنید:

</div>

```dart
final issues = RtlScanner().scanApp();
File('rtl_report.json').writeAsStringSync(formatRtlReportJson(issues));
File('rtl_report.md').writeAsStringSync(formatRtlReportMarkdown(issues));
```

<div dir="rtl">

روی کنترلر هم همین خروجی‌ها را برای مشکلات روی صفحه دارید. با <code dir="ltr">listFilter</code> فهرست را به یک شدت محدود می‌کنید؛ نشان‌های روی صفحه همچنان همه‌ی مشکلات را نشان می‌دهند:

</div>

```dart
radar.exportJson();     // the issues on screen as JSON
radar.exportMarkdown(); // the same issues as a Markdown report
radar.listFilter = RtlSeverity.error; // list only errors
```

<div dir="rtl">

## نادیده گرفتن موارد

- ویجت **<code dir="ltr">RtlIgnore</code>** همه‌ی چیزهای داخل خودش را نادیده می‌گیرد. برای جاهایی است که عمداً جهت ثابت دارند، مثل فیلد شماره تلفن:

</div>

```dart
RtlIgnore(
  child: Text('+98 912 123 4567'),
)
```

<div dir="rtl">

- پارامتر **<code dir="ltr">ignorePaths</code>** ویجت‌هایی را نادیده می‌گیرد که مسیر فایلشان یکی از این متن‌ها را داشته باشد:

</div>

```dart
RtlRadar.builder(ignorePaths: ['/generated/'])
```

<div dir="rtl">

- با **<code dir="ltr">showInfo: true</code>** موارد <code dir="ltr">info</code> هم نشان داده می‌شوند، مثل مقدار <code dir="ltr">textDirection</code> که مستقیم در کد نوشته شده و ویجت‌های <code dir="ltr">Directionality</code>.

## قوانین سفارشی

از <code dir="ltr">RtlRule</code> ارث ببرید و قانون خودتان را کنار قوانین داخلی به <code dir="ltr">rules</code> بدهید:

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

متد <code dir="ltr">check</code> روی هر ویجتی که ساخته‌اید اجرا می‌شود. برای هر مشکل <code dir="ltr">context.report(severity, message, suggestion: ...)</code> را صدا بزنید و با <code dir="ltr">context.isRtl</code> یا <code dir="ltr">context.textDirection</code> تصمیم بگیرید چه چیزی را گزارش کنید.

## نکته‌ها

درخشش مشکل انتخاب‌شده را می‌توانید با <code dir="ltr">animate: false</code> در <code dir="ltr">RtlRadar.builder()</code> خاموش کنید. اگر کاهش حرکت (reduced motion) در سیستم روشن باشد، خودش خاموش می‌شود.

## نحوه‌ی کار

رادار درخت <code dir="ltr">element</code> صفحه را مرور می‌کند. محل ساخت هر ویجت را می‌خواند (همان داده‌ای که Flutter DevTools با <code dir="ltr">--track-widget-creation</code> استفاده می‌کند)، پس فقط ویجت‌هایی را نگه می‌دارد که خودتان نوشته‌اید و ویجت‌های داخل فلاتر یا پکیج‌های pub را کنار می‌گذارد. هر قانون، ویجت را بررسی می‌کند و مشکل را گزارش می‌دهد. بعد رادار روی هر مشکل یک کادر و یک نشان می‌کشد، و کارت جزئیات پیام، کد درست و محل فایل را نشان می‌دهد.

## پیش‌نیازها

- فلاتر نسخه‌ی ۳٫۲۹ یا جدیدتر (دارت نسخه‌ی ۳٫۷ یا جدیدتر).
- محل فایل و شماره‌ی خط فقط در حالت debug نشان داده می‌شود، یعنی وقتی از IDE یا با <code dir="ltr">flutter run</code> یا <code dir="ltr">flutter test</code> اجرا می‌کنید. در نسخه‌های release و profile (مثل دموی وب) رادار باز هم کار می‌کند: ساختار داخلی ویجت‌های خود فلاتر را کنار می‌گذارد و بقیه را بررسی می‌کند، ولی نمی‌تواند محل فایل را نشان دهد.

## مشارکت

اگر قانونی کد درست را خطا گرفت یا باگی را ندید، با چند خط کد [یک issue باز کنید](https://github.com/Sureiamdiamond/rtl_radar/issues/new/choose). از pull request هم استقبال می‌شود. در [راهنمای مشارکت](https://github.com/Sureiamdiamond/rtl_radar/blob/main/.github/CONTRIBUTING.md) نوشته شده پروژه چطور اجرا می‌شود و چطور می‌توانید قانون یا اصلاح جدید اضافه کنید.

## مجوز

این پروژه با مجوز MIT منتشر شده است. © [Parsa Banitaba](https://parsabanitaba.ir). متن کامل را در [LICENSE](https://github.com/Sureiamdiamond/rtl_radar/blob/main/LICENSE) ببینید.

</div>
