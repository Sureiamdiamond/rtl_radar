// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rtl_radar/rtl_radar.dart';

/// Scans [child] with only [rule], inside an app whose ambient direction is
/// [direction]. Running one rule keeps the other rules out of the results.
Future<List<RtlIssue>> scanWith(
  WidgetTester tester,
  RtlRule rule,
  Widget child, {
  TextDirection direction = TextDirection.rtl,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: direction,
        child: Scaffold(body: child),
      ),
    ),
  );
  return RtlScanner(rules: <RtlRule>[rule]).scanApp();
}

List<String> ids(List<RtlIssue> issues) =>
    issues.map((RtlIssue i) => i.ruleId).toList();

void main() {
  group('transform-offset', () {
    testWidgets('flags a sideways Transform in both directions', (
      WidgetTester tester,
    ) async {
      for (final TextDirection direction in TextDirection.values) {
        final List<RtlIssue> issues = await scanWith(
          tester,
          RtlRules.transformOffset,
          Transform.translate(
            offset: const Offset(12, 0),
            child: const SizedBox(width: 10, height: 10),
          ),
          direction: direction,
        );
        expect(ids(issues), <String>['transform-offset']);
        expect(issues.single.severity, RtlSeverity.warning);
        expect(
          issues.single.suggestion,
          contains('TextDirection.rtl ? -1 : 1'),
        );
      }
    });

    testWidgets('flags FractionalTranslation with a horizontal offset', (
      WidgetTester tester,
    ) async {
      final List<RtlIssue> issues = await scanWith(
        tester,
        RtlRules.transformOffset,
        const FractionalTranslation(
          translation: Offset(0.5, 0),
          child: SizedBox(width: 10, height: 10),
        ),
        direction: TextDirection.ltr,
      );
      expect(ids(issues), <String>['transform-offset']);
      expect(
        issues.single.suggestion,
        contains('FractionalTranslation(translation:'),
      );
    });

    testWidgets('ignores rotation, scale and purely vertical offsets', (
      WidgetTester tester,
    ) async {
      final List<RtlIssue> issues = await scanWith(
        tester,
        RtlRules.transformOffset,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Transform.rotate(
              angle: 0.3,
              child: const SizedBox(width: 10, height: 10),
            ),
            Transform.scale(
              scale: 2,
              child: const SizedBox(width: 10, height: 10),
            ),
            Transform.translate(
              offset: const Offset(0, 8),
              child: const SizedBox(width: 10, height: 10),
            ),
            const FractionalTranslation(
              translation: Offset(0, 0.5),
              child: SizedBox(width: 10, height: 10),
            ),
          ],
        ),
      );
      expect(issues, isEmpty);
    });
  });

  group('hardcoded-directionality', () {
    testWidgets('reports a Directionality written in an LTR app', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: const Scaffold(
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: Text('C++'),
            ),
          ),
        ),
      );
      final List<RtlIssue> issues =
          RtlScanner(
            rules: <RtlRule>[RtlRules.hardcodedDirectionality],
          ).scanApp();
      expect(ids(issues), <String>['hardcoded-directionality']);
      expect(issues.single.severity, RtlSeverity.info);
      expect(issues.single.widgetType, 'Directionality');
      expect(issues.single.suggestion, contains('RtlIgnore'));
    });

    testWidgets('reports the inner Directionality in an RTL app too', (
      WidgetTester tester,
    ) async {
      // The helper's outer Directionality is an issue as well: two in total.
      final List<RtlIssue> issues = await scanWith(
        tester,
        RtlRules.hardcodedDirectionality,
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Text('C++'),
        ),
      );
      expect(ids(issues), <String>[
        'hardcoded-directionality',
        'hardcoded-directionality',
      ]);
    });

    testWidgets('never reports the radar own Directionality', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: const Scaffold(
            body: Directionality(
              key: ValueKey<String>('rtl_radar_chrome'),
              textDirection: TextDirection.rtl,
              child: Text('overlay'),
            ),
          ),
        ),
      );
      final List<RtlIssue> issues =
          RtlScanner(
            rules: <RtlRule>[RtlRules.hardcodedDirectionality],
          ).scanApp();
      expect(issues, isEmpty);
    });
  });
}
