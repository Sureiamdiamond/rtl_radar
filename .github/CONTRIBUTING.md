# Contributing to RTL Radar

Thanks for taking the time to help. This page covers how to report a problem, how to run the project, and how to send a change.

## How to report a problem

Open an issue from the [new issue page](https://github.com/Sureiamdiamond/rtl_radar/issues/new/choose) and pick the form that fits:

- **Bug report** for something that crashes or does not work as the docs describe. This includes the overlay, the fix command, the scanner and the bidi helpers.
- **Wrong or missed report** for a rule that reports correct code, misses a real bug, or suggests or applies a wrong fix.
- **Idea or new rule** for a feature request or a new check.

Search the open issues first. Add your `rtl_radar` version, your Flutter version (`flutter --version`), and a small code sample if you can. For security problems, do not open an issue. Read [SECURITY.md](SECURITY.md) instead.

## Set up and run the example

```sh
git clone https://github.com/Sureiamdiamond/rtl_radar.git
cd rtl_radar
flutter pub get
```

The example is a small Persian shop screen. To run it in Chrome:

```sh
cd example
flutter run -d chrome
```

To run it on a phone, add the platform folders once with `flutter create --platforms=android,ios .`

## Before you open a pull request

Run these from the root of the repository:

```sh
dart format .
flutter analyze
flutter test
```

CI runs `flutter analyze --no-fatal-infos` and `flutter test` on the latest stable Flutter and on 3.29.3. Keep each pull request to one topic. Describe the change and how you tested it in the pull request description. I update the version and the changelog when I release, so you do not need to change them.

## Adding a rule

1. In `lib/src/rules.dart`, write a class that extends `RtlRule`. Give it a kebab-case `id`, such as `directional-insets`, and follow the shape of an existing rule.
2. Add a `static const` for it in `RtlRules`, add it to the `RtlRules.all` list, and add a row to the table in the doc comment above that list.
3. Add tests to `test/new_rules_test.dart`: one case with code the rule must report, and one case with code it must not report.
4. Add a row to the rules table in `README.md` and in `README.fa.md`.

If the command should also fix the new rule, see the next section.

## Adding an automatic fix

The fixer is in `lib/src/fixer.dart`. It is pure Dart and must not import Flutter, so that `dart run rtl_radar:fix` works outside a running app.

A value is changed only when it goes straight into a Flutter parameter that accepts the directional type. The maps at the top of the file (`_insetsParams`, `_alignmentParams`, `_radiusParams`, `_borderParams` and `_textAlignParams`) list those parameters. Add a widget there only after you have checked its parameter type. Then add the rule to `RtlFixer.fixableRules` and to the list of fixable rules in the help text in `bin/fix.dart`.

Add tests to `test/fixer_test.dart` for both cases: the code that should change, and the code that should be left alone.

## Screenshots and GIFs

The files in `doc/media` are recorded from the scenes in `example/lib/demo/scenes.dart` by the Media workflow (`.github/workflows/media.yaml`), so please do not edit them by hand. If your change affects how the demo looks, say so in the pull request. I run the workflow after the merge.

Please follow the [Code of Conduct](CODE_OF_CONDUCT.md) in all project spaces.
