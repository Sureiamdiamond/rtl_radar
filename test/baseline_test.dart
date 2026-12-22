// ignore_for_file: deprecated_member_use
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rtl_radar/rtl_radar.dart';

/// A warning on a `Text` at `/app/lib/home.dart:[line]:5`, unless [file] is
/// null, in which case the issue has no location.
RtlIssue issue({
  String rule = 'text-align',
  String message = 'uses TextAlign.left',
  String? file = 'lib/home.dart',
  int line = 3,
}) {
  return RtlIssue(
    ruleId: rule,
    severity: RtlSeverity.warning,
    message: message,
    widgetType: 'Text',
    suggestion: 'textAlign: TextAlign.end',
    location:
        file == null
            ? null
            : RtlSourceLocation(file: '/app/$file', line: line, column: 5),
  );
}

void main() {
  test('keys leave out line and column, and use the shown path', () {
    expect(
      RtlBaseline.keyOf(issue()),
      'text-align|lib/home.dart|uses TextAlign.left',
    );
    expect(
      RtlBaseline.keyOf(issue(line: 99)),
      RtlBaseline.keyOf(issue(line: 3)),
    );
    expect(
      RtlBaseline.keyOf(issue(file: null)),
      'text-align||uses TextAlign.left',
    );
  });

  test('identical known issues are counted', () {
    final RtlBaseline baseline = RtlBaseline.fromIssues(<RtlIssue>[
      issue(),
      issue(line: 40),
      issue(rule: 'bidi-text', message: 'x'),
    ]);
    expect(baseline.counts, <String, int>{
      'bidi-text|lib/home.dart|x': 1,
      'text-align|lib/home.dart|uses TextAlign.left': 2,
    });
    expect(baseline.length, 3);
    expect(baseline.isEmpty, isFalse);
    expect(RtlBaseline.fromIssues(const <RtlIssue>[]).isEmpty, isTrue);
  });

  test('newIssues returns only the issues beyond the baseline', () {
    final RtlBaseline baseline = RtlBaseline.fromIssues(<RtlIssue>[
      issue(),
      issue(line: 9),
    ]);
    final RtlIssue first = issue(line: 1); // absorbed by the first known slot
    final RtlIssue second = issue(line: 2); // absorbed by the second slot
    final RtlIssue third = issue(line: 4); // beyond the baseline: new
    final RtlIssue other = issue(rule: 'mirrored-icons', message: 'arrow');
    final List<RtlIssue> fresh = baseline.newIssues(<RtlIssue>[
      first,
      second,
      third,
      other,
    ]);
    expect(fresh, orderedEquals(<RtlIssue>[third, other]));
    expect(baseline.covers(first), isTrue);
    expect(baseline.covers(other), isFalse);
  });

  test('toJson and fromJson round-trip', () {
    final RtlBaseline baseline = RtlBaseline.fromIssues(<RtlIssue>[
      issue(),
      issue(line: 4),
      issue(rule: 'bidi-text', message: 'x'),
    ]);
    final String json = baseline.toJson();
    final RtlBaseline again = RtlBaseline.fromJson(json);
    expect(again.counts, baseline.counts);
    expect(again.toJson(), json);
    expect(
      again.newIssues(<RtlIssue>[
        issue(line: 70),
        issue(line: 80),
        issue(rule: 'bidi-text', message: 'x'),
      ]),
      isEmpty,
    );
  });

  test('toJson writes a version and sorted keys', () {
    final String json =
        RtlBaseline.fromIssues(<RtlIssue>[
          issue(),
          issue(rule: 'bidi-text', message: 'x'),
        ]).toJson();
    expect(jsonDecode(json), <String, Object?>{
      'version': 1,
      'issues': <String, Object?>{
        'bidi-text|lib/home.dart|x': 1,
        'text-align|lib/home.dart|uses TextAlign.left': 1,
      },
    });
    expect(json.indexOf('bidi-text'), lessThan(json.indexOf('text-align')));
  });

  test('fromJson rejects other versions and bad counts', () {
    expect(
      () => RtlBaseline.fromJson('{"version": 2, "issues": {}}'),
      throwsFormatException,
    );
    expect(
      () => RtlBaseline.fromJson('{"version": 1, "issues": {"a": 0}}'),
      throwsFormatException,
    );
    expect(() => RtlBaseline.fromJson('[]'), throwsFormatException);
  });

  test('formatRtlReportJson is valid JSON with the issue fields', () {
    final String text = formatRtlReportJson(<RtlIssue>[
      issue(),
      issue(file: null, rule: 'mirrored-icons', message: 'arrow'),
    ]);
    final Map<String, Object?> doc = jsonDecode(text) as Map<String, Object?>;
    expect(doc['version'], 1);
    expect(doc['count'], 2);
    final List<Object?> items = doc['issues'] as List<Object?>;
    final Map<String, Object?> first = items.first as Map<String, Object?>;
    expect(first['ruleId'], 'text-align');
    expect(first['severity'], 'warning');
    expect(first['message'], 'uses TextAlign.left');
    expect(first['suggestion'], 'textAlign: TextAlign.end');
    expect(first['file'], 'lib/home.dart');
    expect(first['line'], 3);
    expect(first['column'], 5);
    expect(first['widget'], 'Text');
    final Map<String, Object?> last = items.last as Map<String, Object?>;
    expect(last['file'], isNull);
    expect(last['line'], isNull);
  });

  test('formatRtlReportMarkdown lists each rule id in a table', () {
    final String md = formatRtlReportMarkdown(<RtlIssue>[
      issue(),
      issue(rule: 'bidi-text', message: 'a|b'),
    ]);
    expect(md, contains('## RTL Radar report'));
    expect(md, contains('| Severity | Rule |'));
    expect(md, contains('`text-align`'));
    expect(md, contains('`bidi-text`'));
    expect(md, contains(r'a\|b')); // pipes are escaped inside table cells
    expect(
      formatRtlReportMarkdown(const <RtlIssue>[]),
      contains('No RTL issues found.'),
    );
  });

  testWidgets('scanApp with a baseline reports only new issues', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Padding(
              padding: EdgeInsets.only(left: 40),
              child: Text('سلام', textAlign: TextAlign.left),
            ),
          ),
        ),
      ),
    );
    final RtlScanner scanner = RtlScanner(
      rules: <RtlRule>[RtlRules.directionalInsets, RtlRules.textAlign],
    );
    final List<RtlIssue> first = scanner.scanApp();
    expect(first, hasLength(2));

    expect(scanner.scanApp(baseline: RtlBaseline.fromIssues(first)), isEmpty);
    expect(
      scanner.scanApp(baseline: RtlBaseline.fromIssues(first.take(1))),
      hasLength(1),
    );
    await tester.pumpWidget(const SizedBox());
  });
}
