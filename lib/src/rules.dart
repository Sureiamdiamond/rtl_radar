// Kept for compatibility with Flutter versions before material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'bidi.dart';
import 'issue.dart';
import 'names.dart';

/// What a rule sees for one widget.
class RtlRuleContext {
  /// Creates a context. Normally only the scanner does this.
  RtlRuleContext({
    required this.widget,
    required this.element,
    required this.textDirection,
  });

  /// The widget being checked.
  final Widget widget;

  /// Its element.
  final Element element;

  /// The ambient text direction where the widget lives.
  final TextDirection textDirection;

  /// True when the ambient direction is right-to-left.
  bool get isRtl => textDirection == TextDirection.rtl;

  final List<RtlFinding> _findings = <RtlFinding>[];

  /// What has been reported so far.
  List<RtlFinding> get findings => List<RtlFinding>.unmodifiable(_findings);

  /// Reports a problem on [widget].
  void report(RtlSeverity severity, String message, {String? suggestion}) {
    _findings.add(RtlFinding(severity, message, suggestion));
  }
}

/// A problem reported by a rule, before the scanner adds position info.
@immutable
class RtlFinding {
  /// Creates a finding.
  const RtlFinding(this.severity, this.message, this.suggestion);

  /// How bad it is.
  final RtlSeverity severity;

  /// What is wrong.
  final String message;

  /// How to fix it.
  final String? suggestion;
}

/// A check that runs on every user-created widget.
///
/// Write your own by extending this class and passing it to
/// `RtlRadar(rules: [...RtlRules.all, MyRule()])`.
abstract class RtlRule {
  /// Const constructor for subclasses.
  const RtlRule();

  /// A short, kebab-case id such as `directional-insets`.
  String get id;

  /// Whether the rule checks physical geometry (insets, alignment, borders,
  /// positions). Without widget creation tracking, such rules skip what
  /// Flutter's own composite widgets build, because those widgets pass
  /// already-resolved physical values to their children.
  bool get checksGeometry => false;

  /// Inspects `context.widget` and calls `context.report` for problems.
  void check(RtlRuleContext context);
}

/// The built-in rules.
abstract final class RtlRules {
  /// `EdgeInsets` with different left and right values.
  static const RtlRule directionalInsets = DirectionalInsetsRule();

  /// `Alignment` that is not horizontally centered.
  static const RtlRule directionalAlignment = DirectionalAlignmentRule();

  /// `BorderRadius` and `Border` with different left and right sides.
  static const RtlRule directionalBorders = DirectionalBordersRule();

  /// `Positioned` with `left` or `right`.
  static const RtlRule directionalPositioned = DirectionalPositionedRule();

  /// `TextAlign.left` and `TextAlign.right`.
  static const RtlRule textAlign = TextAlignRule();

  /// Arrow icons that do not mirror in RTL.
  static const RtlRule mirroredIcons = MirroredIconsRule();

  /// Mixed-direction text that will be displayed in the wrong order.
  static const RtlRule bidiText = BidiTextRule();

  /// `textDirection` hard-coded on `Row`, `Column`, `Wrap` or `Stack`.
  static const RtlRule hardcodedDirection = HardcodedDirectionRule();

  /// A `Transform` or `FractionalTranslation` that moves its child sideways.
  static const RtlRule transformOffset = TransformOffsetRule();

  /// A `Directionality` widget written in app code.
  static const RtlRule hardcodedDirectionality = HardcodedDirectionalityRule();

  /// Every built-in rule, in the order they run. The first eight were
  /// available before 0.2.0 and keep their order.
  ///
  /// | Rule id | Severity | What it finds |
  /// |---|---|---|
  /// | `directional-insets` | error | `EdgeInsets` with different left and right |
  /// | `directional-alignment` | error | `Alignment` that is not centered horizontally |
  /// | `directional-borders` | error | `BorderRadius` or `Border` that differ left and right |
  /// | `directional-positioned` | error | `Positioned` with `left` or `right` |
  /// | `text-align` | warning | `TextAlign.left` or `TextAlign.right` |
  /// | `mirrored-icons` | warning | arrow icons that do not mirror |
  /// | `bidi-text` | warning | mixed-direction text shown in the wrong order |
  /// | `hardcoded-direction` | info | `textDirection` on `Row`, `Column`, `Wrap` or `Stack` |
  /// | `transform-offset` | warning | `Transform` or `FractionalTranslation` moving sideways |
  /// | `hardcoded-directionality` | info | `Directionality` written in app code |
  static const List<RtlRule> all = <RtlRule>[
    directionalInsets,
    directionalAlignment,
    directionalBorders,
    directionalPositioned,
    textAlign,
    mirroredIcons,
    bidiText,
    hardcodedDirection,
    transformOffset,
    hardcodedDirectionality,
  ];
}

String _n(double v) {
  if (v == v.roundToDouble()) return v.toInt().toString();
  return v.toString();
}

/// Builds `Name.only(a: 1, b: 2)` from the non-zero entries.
String _only(String type, Map<String, String?> fields) {
  final String args = fields.entries
      .where((MapEntry<String, String?> e) => e.value != null)
      .map((MapEntry<String, String?> e) => '${e.key}: ${e.value}')
      .join(', ');
  return '$type.only($args)';
}

/// True for the [RichText] that a [Text] or [SelectableText] builds
/// internally, so the same text is not reported twice.
bool _isInnerRichText(RtlRuleContext context) =>
    context.widget is RichText &&
    (context.element.findAncestorWidgetOfExactType<Text>() != null ||
        context.element.findAncestorWidgetOfExactType<SelectableText>() !=
            null);

// ---------------------------------------------------------------------------
// Insets
// ---------------------------------------------------------------------------

/// Flags `EdgeInsets` whose left and right differ. They stay on the same
/// physical side when the layout flips, so the spacing is wrong in one of
/// the two directions.
class DirectionalInsetsRule extends RtlRule {
  /// Creates the rule.
  const DirectionalInsetsRule();

  @override
  bool get checksGeometry => true;

  @override
  String get id => 'directional-insets';

  @override
  void check(RtlRuleContext context) {
    final Widget w = context.widget;
    final List<(String, EdgeInsetsGeometry?)> insets =
        <(String, EdgeInsetsGeometry?)>[
          if (w is Padding) ('padding', w.padding),
          if (w is SliverPadding) ('padding', w.padding),
          if (w is AnimatedPadding) ('padding', w.padding),
          if (w is Container) ('padding', w.padding),
          if (w is Container) ('margin', w.margin),
          if (w is AnimatedContainer) ('padding', w.padding),
          if (w is AnimatedContainer) ('margin', w.margin),
          if (w is BoxScrollView) ('padding', w.padding),
          if (w is SingleChildScrollView) ('padding', w.padding),
          if (w is Card) ('margin', w.margin),
          if (w is ListTile) ('contentPadding', w.contentPadding),
        ];
    for (final (String field, EdgeInsetsGeometry? value) in insets) {
      if (value is EdgeInsets && value.left != value.right) {
        context.report(
          RtlSeverity.error,
          '${widgetName(w)}.$field uses EdgeInsets with left ${_n(value.left)} '
          'and right ${_n(value.right)}; it will not mirror.',
          suggestion: _directional(value, context.isRtl),
        );
      }
    }
  }

  static String _directional(EdgeInsets e, bool rtl) {
    // Assume the code was written while looking at the current direction.
    final double start = rtl ? e.right : e.left;
    final double end = rtl ? e.left : e.right;
    String? f(double v) => v == 0 ? null : _n(v);
    return _only('EdgeInsetsDirectional', <String, String?>{
      'start': f(start),
      'top': f(e.top),
      'end': f(end),
      'bottom': f(e.bottom),
    });
  }
}

// ---------------------------------------------------------------------------
// Alignment
// ---------------------------------------------------------------------------

/// Flags `Alignment` values that are not horizontally centered.
class DirectionalAlignmentRule extends RtlRule {
  /// Creates the rule.
  const DirectionalAlignmentRule();

  @override
  bool get checksGeometry => true;

  @override
  String get id => 'directional-alignment';

  static const Map<String, String> _names = <String, String>{
    '-1,-1': 'topStart',
    '0,-1': 'topCenter',
    '1,-1': 'topEnd',
    '-1,0': 'centerStart',
    '0,0': 'center',
    '1,0': 'centerEnd',
    '-1,1': 'bottomStart',
    '0,1': 'bottomCenter',
    '1,1': 'bottomEnd',
  };

  @override
  void check(RtlRuleContext context) {
    final Widget w = context.widget;
    final AlignmentGeometry? value = switch (w) {
      Align(:final AlignmentGeometry? alignment) => alignment,
      AnimatedAlign(:final AlignmentGeometry? alignment) => alignment,
      Container(:final AlignmentGeometry? alignment) => alignment,
      AnimatedContainer(:final AlignmentGeometry? alignment) => alignment,
      Stack(:final AlignmentGeometry? alignment) => alignment,
      FittedBox(:final AlignmentGeometry? alignment) => alignment,
      _ => null,
    };
    if (value is Alignment && value.x != 0) {
      final double x = context.isRtl ? -value.x : value.x;
      final String key = '${_n(x)},${_n(value.y)}';
      final String suggestion =
          _names.containsKey(key)
              ? 'AlignmentDirectional.${_names[key]}'
              : 'AlignmentDirectional(${_n(x)}, ${_n(value.y)})';
      context.report(
        RtlSeverity.error,
        '${widgetName(w)}.alignment uses $value, which stays on the same '
        'physical side when the layout flips.',
        suggestion: suggestion,
      );
    }
  }
}

// ---------------------------------------------------------------------------
// Borders
// ---------------------------------------------------------------------------

/// Flags `BorderRadius` and `Border` with different left and right sides.
class DirectionalBordersRule extends RtlRule {
  /// Creates the rule.
  const DirectionalBordersRule();

  @override
  bool get checksGeometry => true;

  @override
  String get id => 'directional-borders';

  @override
  void check(RtlRuleContext context) {
    final Widget w = context.widget;
    final List<Decoration?> decorations = <Decoration?>[
      if (w is Container) w.decoration,
      if (w is Container) w.foregroundDecoration,
      if (w is AnimatedContainer) w.decoration,
      if (w is DecoratedBox) w.decoration,
    ];
    final List<BorderRadiusGeometry?> radii = <BorderRadiusGeometry?>[
      if (w is ClipRRect) w.borderRadius,
      if (w is Material) w.borderRadius,
    ];
    final List<ShapeBorder?> shapes = <ShapeBorder?>[
      if (w is Material) w.shape,
      if (w is Card) w.shape,
    ];
    for (final Decoration? d in decorations) {
      if (d is BoxDecoration) {
        radii.add(d.borderRadius);
        _checkBorder(context, d.border);
      }
    }
    for (final ShapeBorder? s in shapes) {
      if (s is RoundedRectangleBorder) radii.add(s.borderRadius);
    }
    for (final BorderRadiusGeometry? r in radii) {
      if (r is BorderRadius &&
          (r.topLeft != r.topRight || r.bottomLeft != r.bottomRight)) {
        context.report(
          RtlSeverity.error,
          '${widgetName(w)} has a BorderRadius whose left and right corners '
          'differ; the rounded corners will not mirror.',
          suggestion: _radius(r, context.isRtl),
        );
      }
    }
  }

  void _checkBorder(RtlRuleContext context, BoxBorder? border) {
    if (border is Border && border.left != border.right) {
      final BorderSide start = context.isRtl ? border.right : border.left;
      final BorderSide end = context.isRtl ? border.left : border.right;
      String? side(BorderSide s) =>
          s == BorderSide.none ? null : 'BorderSide(width: ${_n(s.width)})';
      final String args = <String>[
        if (border.top != BorderSide.none) 'top: ...',
        if (side(start) != null) 'start: ${side(start)}',
        if (side(end) != null) 'end: ${side(end)}',
        if (border.bottom != BorderSide.none) 'bottom: ...',
      ].join(', ');
      context.report(
        RtlSeverity.error,
        '${widgetName(context.widget)} has a Border with different left and '
        'right sides; it will not mirror.',
        suggestion: 'BorderDirectional($args)',
      );
    }
  }

  static String _radius(BorderRadius r, bool rtl) {
    String? f(Radius v) {
      if (v == Radius.zero) return null;
      if (v.x == v.y) return 'Radius.circular(${_n(v.x)})';
      return 'Radius.elliptical(${_n(v.x)}, ${_n(v.y)})';
    }

    return _only('BorderRadiusDirectional', <String, String?>{
      'topStart': f(rtl ? r.topRight : r.topLeft),
      'topEnd': f(rtl ? r.topLeft : r.topRight),
      'bottomStart': f(rtl ? r.bottomRight : r.bottomLeft),
      'bottomEnd': f(rtl ? r.bottomLeft : r.bottomRight),
    });
  }
}

// ---------------------------------------------------------------------------
// Positioned
// ---------------------------------------------------------------------------

/// Flags `Positioned` and `AnimatedPositioned` that use `left` or `right`.
class DirectionalPositionedRule extends RtlRule {
  /// Creates the rule.
  const DirectionalPositionedRule();

  @override
  bool get checksGeometry => true;

  @override
  String get id => 'directional-positioned';

  @override
  void check(RtlRuleContext context) {
    final Widget w = context.widget;
    double? left;
    double? right;
    double? top;
    double? bottom;
    String replacement;
    if (w is Positioned) {
      (left, right, top, bottom) = (w.left, w.right, w.top, w.bottom);
      replacement = 'PositionedDirectional';
    } else if (w is AnimatedPositioned) {
      (left, right, top, bottom) = (w.left, w.right, w.top, w.bottom);
      replacement = 'AnimatedPositionedDirectional';
    } else {
      return;
    }
    if (left == right) return; // Symmetric, e.g. Positioned.fill.
    final double? start = context.isRtl ? right : left;
    final double? end = context.isRtl ? left : right;
    final String args = <String>[
      if (start != null) 'start: ${_n(start)}',
      if (top != null) 'top: ${_n(top)}',
      if (end != null) 'end: ${_n(end)}',
      if (bottom != null) 'bottom: ${_n(bottom)}',
    ].join(', ');
    context.report(
      RtlSeverity.error,
      '${widgetName(w)} is placed with '
      '${left != null ? 'left' : 'right'}, so it stays on the same physical '
      'side when the layout flips.',
      suggestion: '$replacement($args, child: ...)',
    );
  }
}

// ---------------------------------------------------------------------------
// TextAlign
// ---------------------------------------------------------------------------

/// Flags `TextAlign.left` and `TextAlign.right` on text widgets whose text
/// direction is not fixed explicitly.
class TextAlignRule extends RtlRule {
  /// Creates the rule.
  const TextAlignRule();

  @override
  String get id => 'text-align';

  @override
  void check(RtlRuleContext context) {
    final Widget w = context.widget;
    if (_isInnerRichText(context)) return;
    TextAlign? align;
    TextDirection? explicitDirection;
    if (w is Text) {
      align = w.textAlign;
      explicitDirection = w.textDirection;
    } else if (w is RichText) {
      align = w.textAlign;
      explicitDirection = w.textDirection;
    } else if (w is SelectableText) {
      align = w.textAlign;
      explicitDirection = w.textDirection;
    } else if (w is TextField) {
      align = w.textAlign;
      explicitDirection = w.textDirection;
    } else {
      return;
    }
    if (explicitDirection != null) return; // e.g. an LTR code snippet.
    if (align != TextAlign.left && align != TextAlign.right) return;
    final bool isLeft = align == TextAlign.left;
    final String fixed = (isLeft != context.isRtl) ? 'start' : 'end';
    context.report(
      RtlSeverity.warning,
      '${widgetName(w)} uses $align, which does not follow the text '
      'direction.',
      suggestion: 'textAlign: TextAlign.$fixed',
    );
  }
}

// ---------------------------------------------------------------------------
// Icons
// ---------------------------------------------------------------------------

/// Flags Material arrow icons that point somewhere but do not mirror in RTL.
///
/// Most Material arrows (`arrow_back`, `chevron_left`, ...) already set
/// `matchTextDirection`; these popular ones do not.
class MirroredIconsRule extends RtlRule {
  /// Creates the rule.
  const MirroredIconsRule();

  @override
  String get id => 'mirrored-icons';

  static final Map<IconData, String> _icons = <IconData, String>{
    for (final (List<IconData> icons, String replacement)
        in <(List<IconData>, String)>[
          (
            <IconData>[
              Icons.keyboard_arrow_left,
              Icons.keyboard_arrow_left_rounded,
              Icons.keyboard_arrow_left_outlined,
              Icons.keyboard_arrow_left_sharp,
            ],
            'Icons.chevron_left (it mirrors automatically)',
          ),
          (
            <IconData>[
              Icons.keyboard_arrow_right,
              Icons.keyboard_arrow_right_rounded,
              Icons.keyboard_arrow_right_outlined,
              Icons.keyboard_arrow_right_sharp,
            ],
            'Icons.chevron_right (it mirrors automatically)',
          ),
          (
            <IconData>[
              Icons.keyboard_double_arrow_left,
              Icons.keyboard_double_arrow_left_rounded,
              Icons.keyboard_double_arrow_left_outlined,
              Icons.keyboard_double_arrow_left_sharp,
              Icons.keyboard_double_arrow_right,
              Icons.keyboard_double_arrow_right_rounded,
              Icons.keyboard_double_arrow_right_outlined,
              Icons.keyboard_double_arrow_right_sharp,
              Icons.arrow_circle_left,
              Icons.arrow_circle_left_rounded,
              Icons.arrow_circle_left_outlined,
              Icons.arrow_circle_left_sharp,
              Icons.arrow_circle_right,
              Icons.arrow_circle_right_rounded,
              Icons.arrow_circle_right_outlined,
              Icons.arrow_circle_right_sharp,
              Icons.exit_to_app,
              Icons.exit_to_app_rounded,
              Icons.exit_to_app_outlined,
              Icons.exit_to_app_sharp,
              Icons.login,
              Icons.login_rounded,
              Icons.login_outlined,
              Icons.login_sharp,
              Icons.logout,
              Icons.logout_rounded,
              Icons.logout_outlined,
              Icons.logout_sharp,
            ],
            'Transform.flip(flipX: Directionality.of(context) == '
                'TextDirection.rtl, child: Icon(...))',
          ),
        ])
      for (final IconData icon in icons) icon: replacement,
  };

  @override
  void check(RtlRuleContext context) {
    final Widget w = context.widget;
    if (w is! Icon) return;
    final IconData? icon = w.icon;
    if (icon == null || icon.matchTextDirection) return;
    final String? replacement = _icons[icon];
    if (replacement == null) return;
    context.report(
      RtlSeverity.warning,
      'This arrow icon points the same way in LTR and RTL.',
      suggestion: replacement,
    );
  }
}

// ---------------------------------------------------------------------------
// Bidi text
// ---------------------------------------------------------------------------

/// Flags strings that will be displayed in the wrong visual order because
/// they mix text directions (see [BidiAnalyzer]).
class BidiTextRule extends RtlRule {
  /// Creates the rule.
  const BidiTextRule();

  @override
  String get id => 'bidi-text';

  @override
  void check(RtlRuleContext context) {
    final Widget w = context.widget;
    if (_isInnerRichText(context)) return;
    String? text;
    TextDirection? explicit;
    if (w is Text) {
      text = w.data ?? w.textSpan?.toPlainText(includeSemanticsLabels: false);
      explicit = w.textDirection;
    } else if (w is RichText) {
      text = w.text.toPlainText(includeSemanticsLabels: false);
      explicit = w.textDirection;
    } else if (w is SelectableText) {
      text = w.data ?? w.textSpan?.toPlainText(includeSemanticsLabels: false);
      explicit = w.textDirection;
    }
    if (text == null || text.isEmpty) return;
    final bool rtl = (explicit ?? context.textDirection) == TextDirection.rtl;
    for (final BidiIssue issue in BidiAnalyzer.analyze(text, rtl: rtl)) {
      final String suggestion = switch (issue.kind) {
        BidiIssueKind.foreignDirectionEdges =>
          "textDirection: TextDirection.${rtl ? 'ltr' : 'rtl'}  "
              "or  BidiFix.${rtl ? 'ltr' : 'rtl'}('${issue.snippet}')",
        BidiIssueKind.reorderedNumbers =>
          "BidiFix.ltr('${issue.snippet}')  or  "
              'textDirection: TextDirection.ltr',
        BidiIssueKind.detachedSymbols =>
          "BidiFix.fix(text, rtl: $rtl)  or wrap it: "
              "BidiFix.${rtl ? 'ltr' : 'rtl'}('${issue.snippet}')",
      };
      context.report(
        RtlSeverity.warning,
        issue.message,
        suggestion: suggestion,
      );
    }
  }
}

// ---------------------------------------------------------------------------
// Hard-coded direction
// ---------------------------------------------------------------------------

/// Points out `textDirection` hard-coded on layout widgets. Often intentional
/// (a phone-number row), so it is only reported as info.
class HardcodedDirectionRule extends RtlRule {
  /// Creates the rule.
  const HardcodedDirectionRule();

  @override
  String get id => 'hardcoded-direction';

  @override
  void check(RtlRuleContext context) {
    final Widget w = context.widget;
    TextDirection? value;
    if (w is Flex) {
      value = w.textDirection;
    } else if (w is Wrap) {
      value = w.textDirection;
    } else if (w is Stack) {
      value = w.textDirection;
    }
    if (value == null) return;
    context.report(
      RtlSeverity.info,
      '${widgetName(w)} forces $value regardless of the app language.',
      suggestion:
          'Remove textDirection to inherit it, or wrap the widget in '
          'RtlIgnore if this is intentional.',
    );
  }
}

// ---------------------------------------------------------------------------
// Transform offset
// ---------------------------------------------------------------------------

/// Flags `Transform` and `FractionalTranslation` that move their child
/// sideways. A positive x offset keeps pointing the same physical way when
/// the layout flips, so the widget lands on the wrong side in one of the two
/// directions. Rotation and scale without an x offset are not reported.
class TransformOffsetRule extends RtlRule {
  /// Creates the rule.
  const TransformOffsetRule();

  @override
  bool get checksGeometry => true;

  @override
  String get id => 'transform-offset';

  @override
  void check(RtlRuleContext context) {
    final Widget w = context.widget;
    if (w is Transform) {
      // Matrix4 keeps the x and y translation in entries 12 and 13.
      final double dx = w.transform.storage[12];
      if (dx == 0) return;
      context.report(
        RtlSeverity.warning,
        '${widgetName(w)} moves its child ${_n(dx)} px sideways. The offset '
        'keeps its physical direction when the layout flips.',
        suggestion:
            'Transform.translate(offset: '
            '${_flipped(dx, w.transform.storage[13])}, child: ...)',
      );
    } else if (w is FractionalTranslation) {
      final double dx = w.translation.dx;
      if (dx == 0) return;
      context.report(
        RtlSeverity.warning,
        '${widgetName(w)} moves its child by ${_n(dx)} of its width sideways. '
        'The offset keeps its physical direction when the layout flips.',
        suggestion:
            'FractionalTranslation(translation: '
            '${_flipped(dx, w.translation.dy)}, child: ...)',
      );
    }
  }

  /// An `Offset` that negates [dx] when the ambient direction is RTL.
  static String _flipped(double dx, double dy) =>
      'Offset(${_n(dx)} * (Directionality.of(context) == TextDirection.rtl '
      '? -1 : 1), ${_n(dy)})';
}

// ---------------------------------------------------------------------------
// Hard-coded Directionality
// ---------------------------------------------------------------------------

/// Flags `Directionality` widgets written in app code. They force one
/// direction on everything inside them, whatever the app language is.
/// Reported as info, because a deliberate direction (a code sample, a phone
/// number) is often intended. The radar's own `Directionality` widgets are
/// never reported.
class HardcodedDirectionalityRule extends RtlRule {
  /// Creates the rule.
  const HardcodedDirectionalityRule();

  @override
  String get id => 'hardcoded-directionality';

  @override
  void check(RtlRuleContext context) {
    final Widget w = context.widget;
    if (w is! Directionality || _isRadarOwned(w)) return;
    context.report(
      RtlSeverity.info,
      'Directionality forces ${w.textDirection} on everything inside it, '
      'whatever the app language is.',
      suggestion:
          'Remove this Directionality to inherit the app direction, or wrap '
          'the part that must stay ${w.textDirection.name} in RtlIgnore if '
          'this is intentional.',
    );
  }
}

/// True for widgets that RTL Radar builds for its own overlay. They are
/// tagged with keys that start with `rtl_radar`.
bool _isRadarOwned(Widget w) {
  final Key? key = w.key;
  return key is ValueKey<String> && key.value.startsWith('rtl_radar');
}
