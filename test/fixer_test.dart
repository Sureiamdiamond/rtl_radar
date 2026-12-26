import 'package:flutter_test/flutter_test.dart';
import 'package:rtl_radar/fixer.dart';

/// The code after the fix.
String fixed(String code, {bool rtl = false}) =>
    RtlFixer(writtenForRtl: rtl).fix(code).source;

/// Checks that [code] is not changed.
void expectSame(String code) => expect(fixed(code), code);

void main() {
  group('directional-insets', () {
    test('only', () {
      expect(
        fixed('Padding(padding: const EdgeInsets.only(left: 8, top: 2))'),
        'Padding(padding: const EdgeInsetsDirectional.only(start: 8, top: 2))',
      );
    });

    test('only, designed in RTL', () {
      expect(
        fixed('Container(margin: EdgeInsets.only(left: 8))', rtl: true),
        'Container(margin: EdgeInsetsDirectional.only(end: 8))',
      );
    });

    test('fromLTRB keeps the order in LTR and swaps the sides in RTL', () {
      const String code =
          'Padding(padding: EdgeInsets.fromLTRB(1, 2, a(3), 4))';
      expect(
        fixed(code),
        'Padding(padding: EdgeInsetsDirectional.fromSTEB(1, 2, a(3), 4))',
      );
      expect(
        fixed(code, rtl: true),
        'Padding(padding: EdgeInsetsDirectional.fromSTEB(a(3), 2, 1, 4))',
      );
    });

    test('symmetric values stay', () {
      expectSame('Padding(padding: EdgeInsets.only(left: 8, right: 8))');
      expectSame('Padding(padding: EdgeInsets.only(top: 8))');
      expectSame('Padding(padding: EdgeInsets.fromLTRB(8, 0, 8, 4))');
    });

    test('named constructors, import prefixes and conditions', () {
      expect(
        fixed('ListView.builder(padding: m.EdgeInsets.only(right: 8))'),
        'ListView.builder(padding: m.EdgeInsetsDirectional.only(end: 8))',
      );
      expect(
        fixed(
          'Padding(padding: wide ? EdgeInsets.only(left: 1) '
          ': EdgeInsets.only(left: 2))',
        ),
        'Padding(padding: wide ? EdgeInsetsDirectional.only(start: 1) '
        ': EdgeInsetsDirectional.only(start: 2))',
      );
    });

    test('is reported, not changed, where EdgeInsets may be required', () {
      for (final String code in <String>[
        'final EdgeInsets p = EdgeInsets.only(left: 8);',
        'ReorderableListView(padding: EdgeInsets.only(left: 8))',
        'Padding(padding: EdgeInsets.only(left: 8) + other)',
        'Padding(padding: EdgeInsets.only(left: 8).copyWith(top: 1))',
        'MyBox(padding: EdgeInsets.only(left: 8))',
      ]) {
        final RtlFixResult result = const RtlFixer().fix(code);
        expect(result.source, code);
        expect(result.fixes, isEmpty);
        expect(result.skipped.single.ruleId, 'directional-insets');
      }
    });
  });

  group('shorthand dot syntax, such as .only(left: 8) and .left', () {
    test('insets get the full directional name', () {
      expect(
        fixed('Padding(padding: .only(left: 16), child: c)'),
        'Padding(padding: EdgeInsetsDirectional.only(start: 16), child: c)',
      );
      expect(
        fixed('const Padding(padding: .only(left: 8), child: c)'),
        'const Padding(padding: EdgeInsetsDirectional.only(start: 8), child: c)',
      );
      expect(
        fixed('Padding(padding: .fromLTRB(1, 2, a(3), 4))'),
        'Padding(padding: EdgeInsetsDirectional.fromSTEB(1, 2, a(3), 4))',
      );
      expect(
        fixed('Padding(padding: .fromLTRB(a, 2, b, 4))', rtl: true),
        'Padding(padding: EdgeInsetsDirectional.fromSTEB(b, 2, a, 4))',
      );
    });

    test('text and alignment keep the short form where it compiles', () {
      expect(
        fixed("Text('a', textAlign: .left)"),
        "Text('a', textAlign: .start)",
      );
      expect(
        fixed("Text('a', textAlign: .right)", rtl: true),
        "Text('a', textAlign: .start)",
      );
      expect(
        fixed('Align(alignment: .centerLeft, child: c)'),
        'Align(alignment: AlignmentDirectional.centerStart, child: c)',
      );
    });

    test('symmetric values, centers and member access stay', () {
      expectSame('Padding(padding: .only(left: 8, right: 8))');
      expectSame("Text('a', textAlign: .center)");
      expectSame('Align(alignment: .center)');
      expectSame('final v = value.only(left: 8);');
      expectSame(
        "Text('a', textAlign: .left, textDirection: TextDirection.ltr)",
      );
    });

    test('a variable keeps its shorthand and is reported', () {
      final RtlFixResult result = const RtlFixer().fix(
        'final EdgeInsets p = .only(left: 8);',
      );
      expect(result.source, 'final EdgeInsets p = .only(left: 8);');
      expect(result.skipped.single.code, '.only');
    });

    test('the report shows the shorthand that was found', () {
      final RtlFixResult result = const RtlFixer().fix(
        'Padding(padding: .only(left: 8), child: c)',
      );
      expect(result.fixes.single.before, '.only');
      expect(result.fixes.single.after, 'EdgeInsetsDirectional.only');
    });
  });

  test('directional-alignment', () {
    expect(
      fixed('Align(alignment: Alignment.centerLeft)'),
      'Align(alignment: AlignmentDirectional.centerStart)',
    );
    expect(
      fixed('Stack(alignment: Alignment.bottomRight)', rtl: true),
      'Stack(alignment: AlignmentDirectional.bottomStart)',
    );
    expectSame('Align(alignment: Alignment.center)');
    expectSame('LinearGradient(begin: Alignment.centerLeft)');
  });

  test('directional-borders', () {
    expect(
      fixed(
        'BoxDecoration(borderRadius: BorderRadius.only(topLeft: r), '
        'border: Border(left: s, top: s))',
      ),
      'BoxDecoration(borderRadius: BorderRadiusDirectional.only(topStart: r), '
      'border: BorderDirectional(start: s, top: s))',
    );
    expect(
      fixed('ClipRRect(borderRadius: BorderRadius.horizontal(right: r))'),
      'ClipRRect(borderRadius: BorderRadiusDirectional.horizontal(end: r))',
    );
    // Both take a plain BorderRadius.
    expectSame('InkWell(borderRadius: BorderRadius.only(topLeft: r))');
    expectSame(
      'ClipRRect(borderRadius: BorderRadius.only(topLeft: r, topRight: r))',
    );
  });

  group('directional-positioned', () {
    test('renames the widget and its sides, not those of children', () {
      expect(
        fixed('Positioned(right: 1, top: 2, child: Foo(left: 3))'),
        'PositionedDirectional(end: 1, top: 2, child: Foo(left: 3))',
      );
      expect(
        fixed('AnimatedPositioned(left: 1, duration: d, child: c)'),
        'AnimatedPositionedDirectional(start: 1, duration: d, child: c)',
      );
    });

    test('leaves the rest alone', () {
      expectSame('Positioned(left: 0, right: 0, child: c)');
      expectSame('Positioned.fill(left: 4, child: c)');
      expectSame('final p = Positioned(left: 4, child: c);');
      expectSame('Positioned f() => Positioned(left: 4, child: c);');
    });
  });

  test('text-align', () {
    expect(
      fixed("Text('a', textAlign: TextAlign.left)"),
      "Text('a', textAlign: TextAlign.start)",
    );
    expect(
      fixed("Text('a', textAlign: TextAlign.left)", rtl: true),
      "Text('a', textAlign: TextAlign.end)",
    );
    expectSame(
      "Text('a', textAlign: TextAlign.left, textDirection: TextDirection.ltr)",
    );
  });

  test('mirrored-icons', () {
    expect(
      fixed('Icon(Icons.keyboard_arrow_right_rounded, size: 4)'),
      'Icon(Icons.chevron_right_rounded, size: 4)',
    );
    expect(
      fixed('Icon(Icons.keyboard_arrow_left)', rtl: true),
      'Icon(Icons.chevron_right)',
    );
    expectSame('Icon(Icons.keyboard_arrow_down)');
  });

  test('strings and comments are never changed', () {
    expectSame(r'''
// Padding(padding: EdgeInsets.only(left: 8))
/* outer /* Align(alignment: Alignment.centerLeft) */ still a comment */
final a = 'Align(alignment: Alignment.centerLeft)';
final b = """it's Align(alignment: Alignment.centerLeft)""";
final c = r'\';
final d = 'x ${f('}', {1: "Align(alignment: Alignment.centerLeft)"})} \' y';
''');
  });

  test('ignore comments and widgets with a fixed direction', () {
    expectSame('''
Align(alignment: Alignment.centerLeft); // rtl_radar: ignore
// rtl_radar: ignore
Align(alignment: Alignment.centerLeft);
''');
    expectSame(
      '// rtl_radar: ignore_file\nAlign(alignment: Alignment.centerLeft);',
    );
    expectSame('RtlIgnore(child: Align(alignment: Alignment.centerLeft))');
    expectSame(
      'Directionality(textDirection: d, '
      'child: Align(alignment: Alignment.centerLeft))',
    );
    // A trailing comment does not cover the next line.
    expect(
      fixed('''
a(); // rtl_radar: ignore
Align(alignment: Alignment.topLeft);
'''),
      contains('AlignmentDirectional.topStart'),
    );
  });

  test('reports the rule and position, and can be limited to some rules', () {
    const String code = '''
Align(
  alignment: Alignment.centerLeft,
  child: Text('a', textAlign: TextAlign.right),
)''';
    final RtlFixResult all = const RtlFixer().fix(code);
    expect(all.fixes.map((RtlFix f) => '$f'), <String>[
      '2:14 Alignment.centerLeft -> AlignmentDirectional.centerStart '
          '(directional-alignment)',
      '3:31 TextAlign.right -> TextAlign.end (text-align)',
    ]);
    final RtlFixResult some = const RtlFixer(
      rules: <String>{'text-align'},
    ).fix(code);
    expect(some.fixes.single.ruleId, 'text-align');
    expect(some.source, contains('Alignment.centerLeft'));
  });

  test('a second run finds nothing', () {
    const String code =
        'Padding(padding: EdgeInsets.fromLTRB(1, 2, 3, 4), '
        'child: Positioned(left: 1, child: Icon(Icons.keyboard_arrow_left)))';
    for (final bool rtl in <bool>[false, true]) {
      final RtlFixer fixer = RtlFixer(writtenForRtl: rtl);
      final RtlFixResult first = fixer.fix(code);
      expect(first.fixes, hasLength(3));
      expect(fixer.fix(first.source).fixes, isEmpty);
    }
  });

  test('broken code throws a FormatException', () {
    expect(() => fixed('Padding(padding: ['), throwsFormatException);
    expect(() => fixed("final a = 'open;"), throwsFormatException);
  });
}
