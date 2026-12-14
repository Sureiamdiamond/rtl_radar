<p align="center">
  <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/images/banner.png" alt="RTL Radar" width="100%">
</p>

<p align="center">
  <a href="https://pub.dev/packages/rtl_radar"><img src="https://img.shields.io/pub/v/rtl_radar.svg?color=40C4FF" alt="pub version"></a>
  <a href="https://github.com/Sureiamdiamond/rtl_radar/actions/workflows/ci.yaml"><img src="https://github.com/Sureiamdiamond/rtl_radar/actions/workflows/ci.yaml/badge.svg" alt="CI"></a>
  <a href="https://github.com/Sureiamdiamond/rtl_radar/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="MIT license"></a>
  <a href="https://sureiamdiamond.github.io/rtl_radar/"><img src="https://img.shields.io/badge/demo-live-2979FF.svg" alt="Live demo"></a>
</p>

<p align="center">
  <b>Find right-to-left layout and bidi text bugs in your Flutter app, with the exact file and line to fix.</b><br>
  <a href="https://sureiamdiamond.github.io/rtl_radar/">Live demo</a> ·
  <a href="https://github.com/Sureiamdiamond/rtl_radar/blob/main/README.fa.md">راهنمای فارسی</a>
</p>

## Why

- **RTL bugs are invisible until someone flips the language.** A layout that looks perfect in English can be broken in Persian or Arabic, and nobody notices until a user reports it.
- **Flutter's non-directional APIs silently break.** `EdgeInsets.only(left: 24)`, `Alignment.centerLeft`, `Positioned(right: 12)` and `TextAlign.left` keep their physical side when the layout mirrors, so the spacing lands in the wrong place.
- **Bidi text bugs are hard to spot.** A phone number like `+98 912 123 4567` or a product name like `C++` inside a Persian sentence can display with its digits reversed or its symbols on the wrong side.

`rtl_radar` runs on your live screen, highlights these problems, and tells you what to change.

## Features

- Highlights each problem on the screen with a numbered badge and an outline.
- Shows the source `file:line:column` of the widget, using Flutter's widget creation tracking. Only widgets from your own code are reported.
- Gives a copyable fix for each issue, such as `EdgeInsetsDirectional.only(start: 24)`.
- Flip button that switches the text direction, so you can check both directions. It flips only the selected issue's widget (the default) or the whole app.
- List view of all issues, with previous and next navigation.
- `printReport()` on the controller prints the full report to the console.
- Eight built-in rules, plus your own custom rules.
- Skip a subtree with `RtlIgnore`, or skip files by path with `ignorePaths`.
- No dependencies beyond the Flutter SDK.
- Disabled in release builds by default.

## Try it

Open the [live demo](https://sureiamdiamond.github.io/rtl_radar/): a Persian shop screen with a switch between a buggy and a fixed version. The radar starts on; tap a numbered badge to see the problem and its fix, or switch to the fixed version and watch the count drop to zero. (The web demo is a release build, so it shows no source locations; run the [example](https://github.com/Sureiamdiamond/rtl_radar/tree/main/example) in debug mode to see them.)

<p align="center">
  <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/tour.gif" width="300" alt="RTL Radar tour">
</p>

| **1. Turn it on** | **2. Tap a badge** | **3. All issues in a list** |
| :---: | :---: | :---: |
| <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/overview.gif" width="200" alt="1. Turn it on"> | <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/details.gif" width="200" alt="2. Tap a badge"> | <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/list.gif" width="200" alt="3. All issues in a list"> |

| **4. Flip the direction** | **5. Fix it, count drops to 0** |
| :---: | :---: |
| <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/flip.gif" width="200" alt="4. Flip the direction"> | <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/fix.gif" width="200" alt="5. Fix it, count drops to 0"> |

## Install

```sh
flutter pub add rtl_radar
```

## Quick start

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

The overlay starts switched off. Tap the **RTL Radar** pill in the bottom-left corner to turn it on. Pass `initiallyActive: true` to start it on.

### Combining with an existing builder

If your app already uses `MaterialApp.builder`, wrap the child yourself:

```dart
MaterialApp(
  builder: (context, child) => RtlRadar(
    child: MyOtherWrapper(child: child!),
  ),
  home: const HomePage(),
)
```

`RtlRadar.builder()` accepts `enabled`, `rules`, `ignorePaths`, `initiallyActive` and `showInfo`. The `RtlRadar` constructor also accepts `scanInterval`.

## Rules

| Rule id | Severity | Bad code | Fix |
| --- | --- | --- | --- |
| `directional-insets` | error | `EdgeInsets.only(left: 24)` | `EdgeInsetsDirectional.only(start: 24)` |
| `directional-alignment` | error | `Alignment.centerLeft` | `AlignmentDirectional.centerStart` |
| `directional-borders` | error | `BorderRadius.only(topLeft: Radius.circular(16))`, or a `Border` with different left and right sides | `BorderRadiusDirectional.only(topStart: Radius.circular(16))`, or `BorderDirectional` |
| `directional-positioned` | error | `Positioned(right: 12, ...)` | `PositionedDirectional(end: 12, ...)` |
| `text-align` | warning | `TextAlign.left` | `TextAlign.start` |
| `mirrored-icons` | warning | `Icon(Icons.keyboard_arrow_right)` | `Icon(Icons.chevron_right)` |
| `bidi-text` | warning | `Text('+98 912 123 4567')` | `Text(BidiFix.ltr('+98 912 123 4567'))` |
| `hardcoded-direction` | info | `Row(textDirection: TextDirection.ltr, ...)` | Remove `textDirection`, or wrap the widget in `RtlIgnore` if it is intentional |

Notes:

- `directional-positioned` skips `Positioned` widgets where `left` and `right` are equal, such as `Positioned.fill`.
- `info` issues are hidden unless you pass `showInfo: true`.

## Bidi text

Bidi problems come from mixing left-to-right and right-to-left text in one string. `BidiAnalyzer` (exported too) reports three kinds of problem:

**1. `foreignDirectionEdges`:** a whole string runs against the paragraph direction and starts or ends with punctuation or a number. The analyzer's example is `Hello!` in an RTL layout, which shows as `!Hello`.

```dart
// Before
Text('Hello!')

// After
Text('Hello!', textDirection: TextDirection.ltr)
// or
Text(BidiFix.ltr('Hello!'))
```

**2. `reorderedNumbers`:** a string with only numbers and symbols sits in an RTL paragraph, so its groups are shown in reverse order. `+98 912 123 4567` shows as `4567 123 912 98+`.

```dart
// Before
Text('+98 912 123 4567')

// After
Text(BidiFix.ltr('+98 912 123 4567'))
```

**3. `detachedSymbols`:** symbols attached to an embedded word of the other direction get separated from it. `C++` or `.NET` inside a Persian sentence can show as `++C` or `NET.`.

```dart
// Before
Text('من با C++ و .NET کار می‌کنم')

// After
Text(BidiFix.fix('من با C++ و .NET کار می‌کنم', rtl: true))
```

### BidiFix helpers

`BidiFix` wraps text in Unicode isolates, which keep an embedded piece together without affecting its surroundings. Flutter's text engine supports them.

| Helper | Result |
| --- | --- |
| `BidiFix.ltr(text)` | Always laid out left-to-right, e.g. a phone number or an English name |
| `BidiFix.rtl(text)` | Always laid out right-to-left |
| `BidiFix.auto(text)` | Direction follows the text's own first strong character, useful for user content |
| `BidiFix.fix(text, rtl: true)` | Wraps every problem that `BidiAnalyzer` finds, and returns `text` unchanged when there is none |

`BidiAnalyzer.analyze(text, rtl: true)` returns the list of `BidiIssue` objects for a string, if you want to check text yourself.

## Drive it from code

`RtlRadarController` switches the radar on, opens an issue or the list, flips the direction and exposes what it found. It is handy for integration tests, screenshots and guided demos (the GIFs above are recorded this way).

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

## Use it in tests

Scan the whole app in a widget test and fail when issues are found:

```dart
testWidgets('home screen has no RTL issues', (tester) async {
  await tester.pumpWidget(const MyApp());
  final issues = RtlScanner().scanApp();
  expect(issues, isEmpty, reason: formatRtlReport(issues));
});
```

`formatRtlReport` returns the same readable text that `RtlRadarController.printReport()` prints.

## Ignoring things

- **`RtlIgnore`** skips its whole subtree. Use it for widgets that are direction-specific on purpose, such as a phone-number field:

  ```dart
  RtlIgnore(
    child: Text('+98 912 123 4567'),
  )
  ```

- **`ignorePaths`** skips widgets whose creation file path contains any of the given substrings:

  ```dart
  RtlRadar.builder(ignorePaths: ['/generated/'])
  ```

- **`showInfo: true`** also shows `info` issues, such as hard-coded `textDirection` values.

## Custom rules

Extend `RtlRule`, then pass your rule with the built-in ones:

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

`check` runs on every widget you created. Call `context.report(severity, message, suggestion: ...)` for each problem, and read `context.isRtl` or `context.textDirection` to decide what to report.

## How it works

`rtl_radar` walks the element tree of your screen. It reads each widget's creation location (the same `--track-widget-creation` data Flutter DevTools uses), so it keeps only the widgets you wrote and ignores the ones inside Flutter and pub packages. Each rule checks the widget it gets and reports problems. The overlay then paints a box and a badge over each problem, and the detail panel shows the message, the fix and the source location.

## Requirements

- Flutter 3.29 or newer (Dart 3.7+).
- Source file and line numbers need debug mode, started from your IDE or with `flutter run` or `flutter test`. Without creation tracking (release and profile builds, such as the web demo), the radar still works: it skips what Flutter's own widgets build internally and checks the rest, but it cannot show file locations.

## License

MIT © [Parsa Banitaba](https://parsabanitaba.ir). See [LICENSE](https://github.com/Sureiamdiamond/rtl_radar/blob/main/LICENSE).

