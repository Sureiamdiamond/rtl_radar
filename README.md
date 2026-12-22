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

<p align="center">
  <b>Find right-to-left layout and bidi text bugs in your Flutter app, with the exact file and line, and fix most of them with one command.</b>
</p>

<p align="center">
  <a href="https://sureiamdiamond.github.io/rtl_radar/"><b>Live demo</b></a> &nbsp;·&nbsp;
  <a href="#quick-start">Quick start</a> &nbsp;·&nbsp;
  <a href="#fix-it-automatically">Auto-fix</a> &nbsp;·&nbsp;
  <a href="#rules">Rules</a> &nbsp;·&nbsp;
  <a href="#use-it-in-ci">CI</a> &nbsp;·&nbsp;
  <a href="https://pub.dev/documentation/rtl_radar/latest/">API docs</a> &nbsp;·&nbsp;
  <a href="https://github.com/Sureiamdiamond/rtl_radar/blob/main/README.fa.md">فارسی</a>
</p>

## Before / After

```dart
// Before: the space stays on the left when the layout flips
Padding(padding: EdgeInsets.only(left: 24), child: label)
Positioned(right: 12, top: 0, child: badge)

// After: the space follows the reading direction
Padding(padding: EdgeInsetsDirectional.only(start: 24), child: label)
PositionedDirectional(end: 12, top: 0, child: badge)
```

The radar finds the calls in the Before lines on your live screen and points to the After version as the fix. Then one command rewrites them for you:

```sh
dart run rtl_radar:fix
```

<p align="center">
  <img src="https://raw.githubusercontent.com/Sureiamdiamond/rtl_radar/main/doc/media/autofix.gif" width="100%" alt="The fix command previews and applies six changes, and the app follows the reading direction">
</p>

## Quick start

1. Add the package:

   ```sh
   flutter pub add rtl_radar
   ```

2. Pass `RtlRadar.builder()` to your app:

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

3. Run the app and tap the **RTL Radar** pill in the bottom-left corner to switch the overlay on. Tap a numbered badge to see the problem and its fix.

## Why

- **RTL bugs are invisible until someone flips the language.** A layout that looks perfect in English can be broken in Persian or Arabic, and nobody notices until a user reports it.
- **Flutter's non-directional APIs silently break.** `EdgeInsets.only(left: 24)`, `Alignment.centerLeft`, `Positioned(right: 12)` and `TextAlign.left` keep their physical side when the layout mirrors, so the spacing lands in the wrong place.
- **Bidi text bugs are hard to spot.** A phone number like `+98 912 123 4567` or a product name like `C++` inside a Persian sentence can display with its digits reversed or its symbols on the wrong side.

`rtl_radar` runs on your live screen, highlights these problems, and tells you what to change.

## Features

- Highlights each problem on the screen with a numbered badge and an outline. The selected issue has a pulsing glow.
- Shows the source `file:line:column` of the widget, using Flutter's widget creation tracking. Only widgets from your own code are reported.
- Fixes the code for you: `dart run rtl_radar:fix` previews the changes as a diff, and `--apply` writes them ([details](#fix-it-automatically)).
- Gives a copyable fix for each issue, such as `EdgeInsetsDirectional.only(start: 24)`.
- Flip button that switches the text direction, so you can check both directions. It flips only the selected issue's widget (the default) or the whole app.
- List view of all issues, with filter chips (All, Errors, Warnings, Info) and previous and next navigation.
- Baseline for large apps: fail CI only on issues that are new (`RtlBaseline`).
- Report export as JSON or Markdown (`formatRtlReportJson`, `formatRtlReportMarkdown`, and `exportJson()` or `exportMarkdown()` on the controller).
- `printReport()` on the controller prints the full report to the console.
- Ten built-in rules, plus your own custom rules.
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

## Options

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

`RtlRadar.builder()` accepts `enabled`, `rules`, `ignorePaths`, `initiallyActive`, `showInfo`, `controller` and `animate`. The `RtlRadar` constructor also accepts `scanInterval`.

## Rules

The ten built-in rules:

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
| `transform-offset` | warning | `Transform.translate(offset: Offset(12, 0), ...)` | `Transform.translate(offset: Offset(12 * (Directionality.of(context) == TextDirection.rtl ? -1 : 1), 0), ...)`, which negates `dx` in RTL |
| `hardcoded-directionality` | info | `Directionality(textDirection: TextDirection.ltr, ...)` | Remove it to inherit the app direction, or wrap it in `RtlIgnore` if it is intentional |

Notes:

- `directional-positioned` skips `Positioned` widgets where `left` and `right` are equal, such as `Positioned.fill`.
- `hardcoded-direction` checks `textDirection` on `Row`, `Column`, `Wrap` and `Stack`. `hardcoded-directionality` checks `Directionality` widgets.
- `transform-offset` also checks `FractionalTranslation`.
- `info` issues are hidden unless you pass `showInfo: true`.

## Fix it automatically

`dart run rtl_radar:fix` reads the Dart files in `lib` and rewrites left/right code to start/end code. The app does not have to run, so it also covers screens you have not opened. It only shows a diff until you pass `--apply`:

```sh
dart run rtl_radar:fix           # preview
dart run rtl_radar:fix --apply   # write the changes
dart format . && flutter analyze # then check the result
```

**Which side is the start?** By default the tool assumes the screens were designed in a left-to-right language, so `left` becomes `start`. If your app was designed in Persian, Arabic or another right-to-left language, pass `--rtl` and `right` becomes `start`. With the right choice the app looks the same as before in its own language, and mirrors correctly in the other direction.

| Rule | Fixed automatically |
| --- | --- |
| `directional-insets` | `EdgeInsets.only`, `EdgeInsets.fromLTRB` |
| `directional-alignment` | `Alignment.centerLeft` and the other left and right constants |
| `directional-borders` | `BorderRadius.only`, `BorderRadius.horizontal`, `Border` |
| `directional-positioned` | `Positioned`, `AnimatedPositioned` |
| `text-align` | `TextAlign.left`, `TextAlign.right` |
| `mirrored-icons` | `Icons.keyboard_arrow_left`, `Icons.keyboard_arrow_right` and their variants |

The other rules need a decision from you, so they stay in the overlay.

**It is careful.** A value is changed only when it goes straight into a Flutter parameter that accepts the directional type. Anything else, such as `final EdgeInsets p = EdgeInsets.only(left: 8)` or `InkWell.borderRadius`, is left alone; insets and corners like these are listed for a manual look. In a test on more than 2,600 files of Flutter's own source, tests and samples it made over 560 changes and added no analyzer errors. It does not know your types, though, so commit first and review the diff.

| Option | What it does |
| --- | --- |
| `--apply` | Write the changes |
| `--rtl` | The screens were designed in a right-to-left language |
| `--rules=<id,id>` | Fix only these rules |
| `--set-exit-if-changed` | Exit with code 1 when there is something to fix, for CI |
| `lib/a.dart lib/screens` | Check these files or folders instead of `lib` |

Keep a line as it is with a `// rtl_radar: ignore` comment on it or on the line above, or a whole file with `// rtl_radar: ignore_file`. Code inside `RtlIgnore` or `Directionality` and generated files are skipped.

The engine is also available in Dart: `RtlFixer().fix(source)` from `package:rtl_radar/fixer.dart`.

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

## Use it in CI

A large app may have issues that cannot all be fixed at once. A baseline records the issues you accept for now, so the test fails only on new ones.

Create the baseline once from the current issues and commit the file:

```dart
import 'dart:io';

testWidgets('write RTL baseline', (tester) async {
  await tester.pumpWidget(const MyApp());
  File('rtl_baseline.json').writeAsStringSync(
    RtlBaseline.fromIssues(RtlScanner().scanApp()).toJson(),
  );
});
```

Then check the app against it. The scan returns only the issues the baseline does not know, so the expectation is still empty:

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

A baseline key is the rule id, the file and the message. Line and column numbers are not part of it, so editing code around a known issue does not invalidate it. Identical issues are counted: if the baseline knows two copies, a third one is reported as new. The message is part of the key, so an issue whose message changes, for example a number inside it, is reported as new.

To keep new left/right code out without running the app, add `dart run rtl_radar:fix --set-exit-if-changed` as a CI step.

For CI artifacts or a pull request comment, format the report as JSON or Markdown:

```dart
final issues = RtlScanner().scanApp();
File('rtl_report.json').writeAsStringSync(formatRtlReportJson(issues));
File('rtl_report.md').writeAsStringSync(formatRtlReportMarkdown(issues));
```

The controller has the same exports for the issues on screen. `listFilter` limits the issue list to one severity; the badges on the screen still show every issue:

```dart
radar.exportJson();     // the issues on screen as JSON
radar.exportMarkdown(); // the same issues as a Markdown report
radar.listFilter = RtlSeverity.error; // list only errors
```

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

- **`showInfo: true`** also shows `info` issues, such as hard-coded `textDirection` values and `Directionality` widgets.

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

## Good to know

The selected issue pulses on the screen. Pass `animate: false` to `RtlRadar.builder()` to turn the pulse off. It is also off automatically when the system asks for reduced motion.

## How it works

`rtl_radar` walks the element tree of your screen. It reads each widget's creation location (the same `--track-widget-creation` data Flutter DevTools uses), so it keeps only the widgets you wrote and ignores the ones inside Flutter and pub packages. Each rule checks the widget it gets and reports problems. The overlay then paints a box and a badge over each problem, and the detail panel shows the message, the fix and the source location.

## Requirements

- Flutter 3.29 or newer (Dart 3.7+).
- Source file and line numbers need debug mode, started from your IDE or with `flutter run` or `flutter test`. Without creation tracking (release and profile builds, such as the web demo), the radar still works: it skips what Flutter's own widgets build internally and checks the rest, but it cannot show file locations.

## Contributing

Did a rule report correct code, or miss a bug? [Open an issue](https://github.com/Sureiamdiamond/rtl_radar/issues/new/choose) with a few lines of code. Pull requests are welcome too: [CONTRIBUTING.md](https://github.com/Sureiamdiamond/rtl_radar/blob/main/.github/CONTRIBUTING.md) shows how to run the project and how to add a rule or a fix.

## License

MIT © [Parsa Banitaba](https://parsabanitaba.ir). See [LICENSE](https://github.com/Sureiamdiamond/rtl_radar/blob/main/LICENSE).
