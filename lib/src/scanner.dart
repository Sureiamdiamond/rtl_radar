import 'package:flutter/widgets.dart';

import 'baseline.dart';
import 'fixer.dart';
import 'issue.dart';
import 'names.dart';
import 'rules.dart';

/// Excludes its subtree from RTL checks. Use it for widgets that are
/// intentionally direction-specific, like a phone-number field.
class RtlIgnore extends StatelessWidget {
  /// Creates an [RtlIgnore].
  const RtlIgnore({super.key, required this.child});

  /// The subtree to skip.
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Walks an element tree and runs [RtlRule]s on the widgets you created.
class RtlScanner {
  /// Creates a scanner.
  ///
  /// [ignorePaths] are substrings of file paths to skip, e.g. `'/generated/'`.
  /// When [onlyUserCode] is true (the default) and widget creation tracking
  /// is available, widgets created inside Flutter or pub packages are
  /// skipped, so you only see problems you can fix.
  RtlScanner({
    List<RtlRule>? rules,
    this.ignorePaths = const <String>[],
    this.onlyUserCode = true,
  }) : rules = rules ?? RtlRules.all;

  /// The rules to run.
  final List<RtlRule> rules;

  /// File path substrings to skip.
  final List<String> ignorePaths;

  /// Whether to skip widgets created outside your own code.
  final bool onlyUserCode;

  static const List<String> _thirdParty = <String>[
    '/packages/flutter/lib/',
    '/packages/flutter_localizations/',
    '/packages/flutter_test/',
    '/.pub-cache/',
    '/Pub/Cache/',
    r'\Pub\Cache\',
    '/rtl_radar/lib/',
    'org-dartlang-sdk',
  ];

  /// Whether widget creation locations are available in this run.
  static bool get creationTracked =>
      WidgetInspectorService.instance.isWidgetCreationTracked();

  /// Scans the whole app.
  ///
  /// When [baseline] is given, only the issues it does not already know
  /// about are returned (see [RtlBaseline.newIssues]).
  List<RtlIssue> scanApp({RtlBaseline? baseline}) {
    final Element? root = WidgetsBinding.instance.rootElement;
    if (root == null) return const <RtlIssue>[];
    final List<RtlIssue> issues = scan(root);
    return baseline == null ? issues : baseline.newIssues(issues);
  }

  /// Scans [root] and its descendants.
  ///
  /// Issue rects are relative to [relativeTo] when given (it must be an
  /// ancestor of the scanned render objects), global otherwise.
  List<RtlIssue> scan(Element root, {RenderObject? relativeTo}) {
    final bool tracked = creationTracked;
    final List<RtlIssue> issues = <RtlIssue>[];
    // Without tracking, a widget that fills the whole screen or has no size
    // is almost always Flutter's own scaffolding, so geometry rules skip it.
    final Rect? screen = tracked ? null : _rectOf(root, relativeTo);

    // Without creation tracking, geometry rules skip what Flutter's composite
    // widgets build internally (see [isFrameworkComposite]), but still check
    // the widgets the app passed into their slots (`child`, `title`, ...).
    void visit(
      Element element,
      bool insideComposite,
      Widget? parent,
      List<Widget?> slots,
    ) {
      final Widget widget = element.widget;
      if (widget is RtlIgnore) return;
      // Hidden routes and offstage subtrees would draw boxes over the
      // visible screen.
      if (widget is TickerMode && !widget.enabled) return;
      if (widget is Offstage && widget.offstage) return;

      bool inside = insideComposite;
      if (inside && slots.any((Widget? s) => identical(s, widget))) {
        inside = false; // Back in app code.
      }
      bool skipGeometry = !tracked && inside;
      if (!tracked && !skipGeometry && screen != null) {
        final Rect? r = _rectOf(element, relativeTo);
        // Invisible (zero-size) widgets cannot be shown on the overlay
        // either; in release builds they are framework placeholders.
        skipGeometry =
            r == null ||
            (r.width >= screen.width * 0.95 &&
                r.height >= screen.height * 0.95);
      }
      _check(element, widget, tracked, skipGeometry, relativeTo, issues);

      List<Widget?> childSlots = slots;
      if (!tracked && isFrameworkComposite(widget)) {
        inside = true;
        childSlots = <Widget?>[...slots, ...compositeSlots(widget)];
      }
      element.visitChildren((Element child) {
        visit(child, inside, widget, childSlots);
      });
    }

    visit(root, false, null, const <Widget?>[]);
    return issues;
  }

  /// Reads where [widget] was created, the same way DevTools does. Works on
  /// every Flutter version that supports `--track-widget-creation`.
  static RtlSourceLocation? locationOf(Widget widget) {
    try {
      // ignore: invalid_use_of_visible_for_testing_member
      final InspectorSerializationDelegate delegate =
      // ignore: invalid_use_of_visible_for_testing_member
      InspectorSerializationDelegate(service: WidgetInspectorService.instance);
      final Map<String, Object?> props = delegate.additionalNodeProperties(
        widget.toDiagnosticsNode(),
      );
      final Object? raw = props['creationLocation'];
      if (raw is! Map) return null;
      final Object? file = raw['file'];
      final Object? line = raw['line'];
      final Object? column = raw['column'];
      if (file is! String || line is! int || column is! int) return null;
      return RtlSourceLocation(file: file, line: line, column: column);
    } catch (_) {
      return null;
    }
  }

  bool _shouldCheck(RtlSourceLocation? created, bool tracked) {
    if (created == null) {
      // Without tracking we cannot tell user code apart; check everything.
      return !tracked || !onlyUserCode;
    }
    final String file = created.file;
    for (final String pattern in ignorePaths) {
      if (file.contains(pattern)) return false;
    }
    if (!onlyUserCode) return true;
    for (final String pattern in _thirdParty) {
      if (file.contains(pattern)) return false;
    }
    return true;
  }

  void _check(
    Element element,
    Widget widget,
    bool tracked,
    bool skipGeometry,
    RenderObject? relativeTo,
    List<RtlIssue> out,
  ) {
    // Rules are cheap; looking up the source location is not, so only do it
    // for widgets that actually have a problem.
    RtlSourceLocation? location;
    bool located = false;
    bool? wanted;
    final TextDirection direction =
        element
            .getInheritedWidgetOfExactType<Directionality>()
            ?.textDirection ??
        TextDirection.ltr;
    final RtlRuleContext context = RtlRuleContext(
      widget: widget,
      element: element,
      textDirection: direction,
    );
    for (final RtlRule rule in rules) {
      if (skipGeometry && rule.checksGeometry) continue;
      final int before = context.findings.length;
      try {
        rule.check(context);
      } catch (error, stack) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'rtl_radar',
            context: ErrorDescription('while running the "${rule.id}" rule'),
          ),
        );
        continue;
      }
      final List<RtlFinding> findings = context.findings;
      if (findings.length == before) continue;
      if (!located) {
        location = tracked ? locationOf(widget) : null;
        located = true;
        wanted = _shouldCheck(location, tracked);
      }
      if (wanted != true) return;
      final Rect? rect = _rectOf(element, relativeTo);
      for (final RtlFinding f in findings.skip(before)) {
        out.add(
          RtlIssue(
            ruleId: rule.id,
            severity: f.severity,
            message: f.message,
            suggestion: f.suggestion,
            widgetType: widgetName(widget),
            location: location,
            rect: rect,
            element: element,
          ),
        );
      }
    }
  }

  static Rect? _rectOf(Element element, RenderObject? relativeTo) {
    final RenderObject? ro = element.renderObject;
    if (ro == null || !ro.attached) return null;
    try {
      Rect bounds;
      if (ro is RenderBox) {
        if (!ro.hasSize) return null;
        bounds = Offset.zero & ro.size;
      } else {
        bounds = ro.paintBounds;
      }
      if (bounds.isEmpty) return null;
      final Matrix4 transform = ro.getTransformTo(relativeTo);
      return MatrixUtils.transformRect(transform, bounds);
    } catch (_) {
      // Not laid out yet, or not a descendant of [relativeTo].
      return null;
    }
  }
}

/// Formats issues as a readable console report.
String formatRtlReport(List<RtlIssue> issues) {
  if (issues.isEmpty) return 'rtl_radar: no RTL issues found ✓';
  final StringBuffer b = StringBuffer();
  final int errors =
      issues.where((RtlIssue i) => i.severity == RtlSeverity.error).length;
  final int warnings =
      issues.where((RtlIssue i) => i.severity == RtlSeverity.warning).length;
  final int infos = issues.length - errors - warnings;
  b.writeln(
    'rtl_radar: ${issues.length} RTL issue(s) — '
    '$errors error(s), $warnings warning(s), $infos info',
  );
  final List<RtlIssue> sorted = List<RtlIssue>.of(issues)
    ..sort((RtlIssue a, RtlIssue b) {
      final int s = a.severity.index.compareTo(b.severity.index);
      if (s != 0) return s;
      return (a.location?.toString() ?? '').compareTo(
        b.location?.toString() ?? '',
      );
    });
  for (final RtlIssue issue in sorted) {
    b.writeln();
    b.writeln(issue.toString());
  }
  if (issues.any((RtlIssue i) => RtlFixer.fixableRules.contains(i.ruleId))) {
    b.writeln();
    b.writeln(
      'Many of these can be fixed for you. Preview the changes with: '
      'dart run rtl_radar:fix',
    );
  }
  return b.toString();
}
