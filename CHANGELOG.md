## 0.3.1

* `dart run rtl_radar:fix` now also rewrites Dart's shorthand syntax, which new Flutter code often uses. `padding: .only(left: 16)` becomes `padding: EdgeInsetsDirectional.only(start: 16)`, because `.only(start: 16)` does not compile without the full name. `textAlign: .left` becomes `textAlign: .start`.

## 0.3.0

* New command: `dart run rtl_radar:fix` rewrites left/right code to start/end code. It previews a diff, and `--apply` writes it. It covers insets, alignment, borders, `Positioned`, `TextAlign` and arrow icons.
* `--rtl` for apps designed in a right-to-left language, `--rules` to pick rules, and `--set-exit-if-changed` for CI.
* `// rtl_radar: ignore` and `// rtl_radar: ignore_file` comments for the command.
* `RtlFixer` in `package:rtl_radar/fixer.dart` gives the same fixes from Dart code.
* The text report mentions the command when it can help.

## 0.2.0

Not published on its own. Its changes are part of 0.3.0.

* The selected issue has a pulsing glow, and the overlay text is a little larger. The glow can be turned off with `animate: false`, and it is off when the system asks for reduced motion.
* Filter chips (All, Errors, Warnings, Info) in the issue list, and `RtlRadarController.listFilter` to set the filter from code.
* `RtlBaseline` to accept known issues, and `RtlScanner().scanApp(baseline:)` to report only new ones.
* `formatRtlReportJson` and `formatRtlReportMarkdown`, and `RtlRadarController.exportJson()` and `exportMarkdown()`.
* Two new rules: `transform-offset` (warning) and `hardcoded-directionality` (info). There are now 10 built-in rules.
* `animate` option on `RtlRadar` and `RtlRadar.builder()`.

## 0.1.3

* Fix four missing `@override` annotations so the package scores full static-analysis points.
* The RTL Radar icon is now the first screenshot, so it is the package thumbnail on pub.dev.

## 0.1.2

* Flip can now preview only the selected widget (`RtlFlipScope.selected`, the default) or the whole app (`RtlFlipScope.app`).
* Simpler toolbar and detail card. The Log button is removed; `printReport()` stays.

## 0.1.1

* Republished with phone-sized GIFs of every feature, the screenshot gallery and the blue look.
* Added `RtlRadarController` and the interactive live demo.

## 0.1.0

* First release.
* `RtlRadar` debug overlay: highlights RTL problems on the live screen, shows the source `file:line`, a copyable fix, a "flip direction" button and a console report.
* `RtlRadarController` to drive the overlay from code.
* `RtlScanner` for widget tests and CI.
* 8 built-in rules: directional insets, alignment, borders, `Positioned`, `TextAlign`, non-mirroring arrow icons, bidi text and hard-coded directions.
* `BidiAnalyzer` and `BidiFix` for bidirectional text.
