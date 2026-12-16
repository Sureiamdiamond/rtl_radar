// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rtl_radar/rtl_radar.dart';

Future<List<RtlIssue>> scanRtl(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: child),
      ),
    ),
  );
  // The Directionality that this helper wraps around the child is itself an
  // info issue (hardcoded-directionality), so it is left out of the results.
  return RtlScanner()
      .scanApp()
      .where((RtlIssue i) => i.ruleId != 'hardcoded-directionality')
      .toList();
}

List<String> ids(List<RtlIssue> issues) =>
    issues.map((RtlIssue i) => i.ruleId).toList();

void main() {
  testWidgets('EdgeInsets with different left and right', (
    WidgetTester tester,
  ) async {
    final List<RtlIssue> issues = await scanRtl(
      tester,
      const Column(
        children: <Widget>[
          Padding(
            padding: EdgeInsets.only(left: 24),
            child: SizedBox(height: 10),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: SizedBox(height: 10),
          ),
          Padding(
            padding: EdgeInsetsDirectional.only(start: 24),
            child: SizedBox(height: 10),
          ),
        ],
      ),
    );
    expect(ids(issues), <String>['directional-insets']);
    // Written while looking at an RTL screen, "left" means "end".
    expect(issues.single.suggestion, 'EdgeInsetsDirectional.only(end: 24)');
    expect(issues.single.severity, RtlSeverity.error);
  });

  testWidgets('Container padding, margin, alignment and radius', (
    WidgetTester tester,
  ) async {
    final List<RtlIssue> issues = await scanRtl(
      tester,
      Container(
        margin: const EdgeInsets.fromLTRB(4, 0, 12, 0),
        alignment: Alignment.centerLeft,
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.only(topLeft: Radius.circular(16)),
        ),
        child: const SizedBox(width: 10, height: 10),
      ),
    );
    expect(
      ids(issues),
      containsAll(<String>[
        'directional-insets',
        'directional-alignment',
        'directional-borders',
      ]),
    );
    final RtlIssue align = issues.firstWhere(
      (RtlIssue i) => i.ruleId == 'directional-alignment',
    );
    expect(align.suggestion, 'AlignmentDirectional.centerEnd');
    final RtlIssue radius = issues.firstWhere(
      (RtlIssue i) => i.ruleId == 'directional-borders',
    );
    expect(
      radius.suggestion,
      'BorderRadiusDirectional.only(topEnd: Radius.circular(16))',
    );
  });

  testWidgets('Positioned left/right but not fill or directional', (
    WidgetTester tester,
  ) async {
    final List<RtlIssue> issues = await scanRtl(
      tester,
      const SizedBox(
        width: 200,
        height: 200,
        child: Stack(
          children: <Widget>[
            Positioned(
              right: 12,
              top: 12,
              child: SizedBox(width: 10, height: 10),
            ),
            Positioned.fill(child: SizedBox()),
            PositionedDirectional(
              start: 4,
              child: SizedBox(width: 10, height: 10),
            ),
          ],
        ),
      ),
    );
    expect(ids(issues), <String>['directional-positioned']);
    expect(
      issues.single.suggestion,
      'PositionedDirectional(start: 12, top: 12, child: ...)',
    );
  });

  testWidgets('TextAlign.left', (WidgetTester tester) async {
    final List<RtlIssue> issues = await scanRtl(
      tester,
      const Column(
        children: <Widget>[
          Text('سلام', textAlign: TextAlign.left),
          Text('سلام', textAlign: TextAlign.start),
          Text(
            'code()',
            textAlign: TextAlign.left,
            textDirection: TextDirection.ltr,
          ),
        ],
      ),
    );
    expect(ids(issues), <String>['text-align']);
    expect(issues.single.suggestion, 'textAlign: TextAlign.end');
  });

  testWidgets('arrow icons that do not mirror', (WidgetTester tester) async {
    final List<RtlIssue> issues = await scanRtl(
      tester,
      const Row(
        children: <Widget>[
          Icon(Icons.keyboard_arrow_right),
          Icon(Icons.chevron_right),
          Icon(Icons.home),
        ],
      ),
    );
    expect(ids(issues), <String>['mirrored-icons']);
  });

  testWidgets('bidi text', (WidgetTester tester) async {
    final List<RtlIssue> issues = await scanRtl(
      tester,
      Column(
        children: <Widget>[
          const Text('+98 912 123 4567'),
          const Text('من با C++ کار می‌کنم'),
          const Text('سلام دنیا'),
          Text(BidiFix.ltr('+98 912 123 4567')),
        ],
      ),
    );
    expect(ids(issues), <String>['bidi-text', 'bidi-text']);
  });

  testWidgets('hard-coded direction is info', (WidgetTester tester) async {
    final List<RtlIssue> issues = await scanRtl(
      tester,
      const Row(
        textDirection: TextDirection.ltr,
        children: <Widget>[SizedBox()],
      ),
    );
    expect(ids(issues), <String>['hardcoded-direction']);
    expect(issues.single.severity, RtlSeverity.info);
  });

  testWidgets('RtlIgnore skips its subtree', (WidgetTester tester) async {
    final List<RtlIssue> issues = await scanRtl(
      tester,
      const RtlIgnore(
        child: Padding(padding: EdgeInsets.only(left: 24), child: SizedBox()),
      ),
    );
    expect(issues, isEmpty);
  });

  testWidgets('framework widgets are not reported', (
    WidgetTester tester,
  ) async {
    // A plain app with Material widgets only should be clean.
    final List<RtlIssue> issues = await scanRtl(
      tester,
      ListView(
        children: const <Widget>[
          ListTile(title: Text('عنوان'), trailing: Icon(Icons.chevron_right)),
          Card(child: Text('کارت')),
        ],
      ),
    );
    expect(issues, isEmpty, reason: formatRtlReport(issues));
  });

  testWidgets('issues point to the source line', (WidgetTester tester) async {
    final List<RtlIssue> issues = await scanRtl(
      tester,
      const Padding(
        padding: EdgeInsets.only(left: 24),
        child: SizedBox(width: 40, height: 40),
      ),
    );
    if (!RtlScanner.creationTracked) {
      markTestSkipped('widget creation tracking is off in this run');
      return;
    }
    final RtlSourceLocation location = issues.single.location!;
    expect(location.file, endsWith('scanner_test.dart'));
    expect(location.short, startsWith('test/scanner_test.dart:'));
    expect(issues.single.rect, isNotNull);
    expect(issues.single.rect!.height, 40);
  });

  testWidgets('custom rules', (WidgetTester tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.rtl,
        child: Text('TODO'),
      ),
    );
    final List<RtlIssue> issues = RtlScanner(
      rules: const <RtlRule>[_NoTodo()],
    ).scanApp();
    expect(ids(issues), <String>['no-todo']);
  });
}

class _NoTodo extends RtlRule {
  const _NoTodo();

  @override
  String get id => 'no-todo';

  @override
  void check(RtlRuleContext context) {
    final Widget w = context.widget;
    if (w is Text && w.data == 'TODO') {
      context.report(RtlSeverity.warning, 'Untranslated placeholder');
    }
  }
}
