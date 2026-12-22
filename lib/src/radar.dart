import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
// Kept for compatibility with Flutter versions before material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'baseline.dart';
import 'issue.dart';
import 'rules.dart';
import 'scanner.dart';

const Color _errorColor = Color(0xFFE53935);
const Color _warningColor = Color(0xFFFFA000);
const Color _infoColor = Color(0xFF1E88E5);
const Color _panelColor = Color(0xF20B1A33);
const Color _accent = Color(0xFF1E88E5);

Color _colorOf(RtlSeverity s) => switch (s) {
  RtlSeverity.error => _errorColor,
  RtlSeverity.warning => _warningColor,
  RtlSeverity.info => _infoColor,
};

/// The indices in [issues] that pass [filter] (all of them when it is null),
/// in order. Numbers in the overlay always refer to the full list.
List<int> _shownIndices(List<RtlIssue> issues, RtlSeverity? filter) => <int>[
  for (int i = 0; i < issues.length; i++)
    if (filter == null || issues[i].severity == filter) i,
];

/// What "Flip" turns around. See [RtlRadarController.flipScope].
enum RtlFlipScope {
  /// Only the selected issue's widget is previewed in the other direction,
  /// drawn over the app. The rest of the app keeps its own direction.
  selected,

  /// The whole app is shown in the other direction.
  app,
}

/// Drives an [RtlRadar] from code and exposes what it found.
///
/// Useful for integration tests, screenshots and guided demos:
///
/// ```dart
/// final radar = RtlRadarController();
/// MaterialApp(builder: RtlRadar.builder(controller: radar), ...);
///
/// radar.isActive = true;      // same as tapping the pill
/// radar.select(0);            // open the first issue's details
/// radar.isFlipped = true;     // preview the other text direction
/// radar.flipScope = RtlFlipScope.app; // flip the whole app, not just the
///                                     // selected widget (the default)
/// print(radar.issues.length); // what is on screen right now
/// ```
class RtlRadarController extends ChangeNotifier {
  /// Creates a controller. The radar starts on when [active] is true.
  RtlRadarController({bool active = false}) : _active = active;

  bool _active;
  bool _listOpen = false;
  bool _flipped = false;
  RtlFlipScope _flipScope = RtlFlipScope.selected;
  RtlSeverity? _listFilter;
  String? _selected; // RtlIssue.identity
  List<RtlIssue> _issues = const <RtlIssue>[];

  /// Whether the radar is scanning and showing its overlay.
  bool get isActive => _active;
  set isActive(bool value) {
    if (value == _active) return;
    _active = value;
    if (!value) {
      _issues = const <RtlIssue>[];
      _selected = null;
      _listOpen = false;
      _flipped = false;
    }
    notifyListeners();
  }

  /// The issues on screen, as of the last scan. Empty while inactive.
  List<RtlIssue> get issues => _issues;

  /// Whether the list of all issues is open.
  bool get isListOpen => _listOpen;
  set isListOpen(bool value) {
    if (value == _listOpen) return;
    _listOpen = value;
    notifyListeners();
  }

  /// Whether the radar shows the opposite text direction. See [flipScope] for
  /// what is flipped.
  bool get isFlipped => _flipped;
  set isFlipped(bool value) {
    if (value == _flipped) return;
    _flipped = value;
    // Flipping the whole app moves every widget, so the selection goes stale.
    // A preview of the selected widget keeps it.
    if (_flipScope == RtlFlipScope.app) _selected = null;
    notifyListeners();
  }

  /// What [isFlipped] turns around: only the selected issue's widget
  /// ([RtlFlipScope.selected], the default) or the whole app
  /// ([RtlFlipScope.app]).
  RtlFlipScope get flipScope => _flipScope;
  set flipScope(RtlFlipScope value) {
    if (value == _flipScope) return;
    _flipScope = value;
    notifyListeners();
  }

  /// The severity the issue list is filtered to, or null for all issues.
  ///
  /// The filter changes only the list and the previous/next navigation in
  /// [selectNext] and [selectPrevious]; the badges on the screen always show
  /// every issue.
  RtlSeverity? get listFilter => _listFilter;
  set listFilter(RtlSeverity? value) {
    if (value == _listFilter) return;
    _listFilter = value;
    notifyListeners();
  }

  /// The index in [issues] of the issue whose details are shown, or -1.
  int get selectedIndex =>
      _selected == null
          ? -1
          : _issues.indexWhere((RtlIssue i) => i.identity == _selected);

  /// The issue whose details are shown, if any.
  RtlIssue? get selectedIssue {
    final int i = selectedIndex;
    return i < 0 ? null : _issues[i];
  }

  /// Shows the details of `issues[index]`, or hides them when [index] is
  /// null or out of range. Closes the list.
  void select(int? index) {
    _selected =
        (index == null || index < 0 || index >= _issues.length)
            ? null
            : _issues[index].identity;
    _listOpen = false;
    notifyListeners();
  }

  /// Selects the next issue, wrapping around.
  void selectNext() => _step(1);

  /// Selects the previous issue, wrapping around.
  void selectPrevious() => _step(-1);

  void _step(int delta) {
    // Walks only the issues the list shows (all of them without a filter).
    final List<int> shown = _shownIndices(_issues, _listFilter);
    if (shown.isEmpty) return;
    final int current = shown.indexOf(selectedIndex);
    final int n = shown.length;
    select(current < 0 ? shown.first : shown[((current + delta) % n + n) % n]);
  }

  /// Prints the full report of [issues] to the console.
  void printReport() => debugPrint(formatRtlReport(_issues));

  /// The issues on screen as a JSON document. See [formatRtlReportJson].
  String exportJson() => formatRtlReportJson(_issues);

  /// The issues on screen as a Markdown report, for example for a pull
  /// request comment. See [formatRtlReportMarkdown].
  String exportMarkdown() => formatRtlReportMarkdown(_issues);

  void _updateIssues(List<RtlIssue> issues) {
    _issues = issues;
    if (_selected != null &&
        !issues.any((RtlIssue i) => i.identity == _selected)) {
      _selected = null;
    }
    notifyListeners();
  }
}

/// A debug overlay that highlights RTL problems in your app and tells you the
/// file and line to fix.
///
/// The easiest setup is through `MaterialApp.builder`, which also enables the
/// "flip direction" button:
///
/// ```dart
/// MaterialApp(
///   builder: RtlRadar.builder(),
///   home: const HomePage(),
/// )
/// ```
///
/// In release builds (or when [enabled] is false) it returns [child] as is.
class RtlRadar extends StatefulWidget {
  /// Creates an [RtlRadar] around [child].
  const RtlRadar({
    super.key,
    required this.child,
    this.enabled = kDebugMode,
    this.rules,
    this.ignorePaths = const <String>[],
    this.initiallyActive = false,
    this.showInfo = false,
    this.scanInterval = const Duration(milliseconds: 700),
    this.controller,
    this.animate = true,
  });

  /// Returns a builder for `MaterialApp.builder` / `CupertinoApp.builder`.
  static TransitionBuilder builder({
    bool enabled = kDebugMode,
    List<RtlRule>? rules,
    List<String> ignorePaths = const <String>[],
    bool initiallyActive = false,
    bool showInfo = false,
    RtlRadarController? controller,

    /// Whether the selected issue pulses. See [RtlRadar.animate].
    bool animate = true,
  }) {
    return (BuildContext context, Widget? child) => RtlRadar(
      enabled: enabled,
      rules: rules,
      ignorePaths: ignorePaths,
      initiallyActive: initiallyActive,
      showInfo: showInfo,
      controller: controller,
      animate: animate,
      child: child ?? const SizedBox.shrink(),
    );
  }

  /// The app.
  final Widget child;

  /// When false the radar does nothing. Defaults to [kDebugMode].
  final bool enabled;

  /// The rules to run; defaults to [RtlRules.all].
  final List<RtlRule>? rules;

  /// File path substrings whose widgets are never checked.
  final List<String> ignorePaths;

  /// Whether the radar starts switched on.
  final bool initiallyActive;

  /// Whether to show [RtlSeverity.info] issues too.
  final bool showInfo;

  /// How often the screen is rescanned while the radar is on.
  final Duration scanInterval;

  /// Drives the radar from code (switch it on, select an issue, open the
  /// list, flip the direction) and exposes the issues it found. Optional.
  final RtlRadarController? controller;

  /// Whether the selected issue pulses on the screen. The pulse runs only
  /// while an issue is selected, and it is off when the platform asks for
  /// reduced motion. Pass false to keep the overlay still, for example in
  /// tests that call `pumpAndSettle`. Defaults to true.
  final bool animate;

  @override
  State<RtlRadar> createState() => _RtlRadarState();
}

/// Turns the 0..1 value of the pulse into a smooth 0..1 glow.
double _breath(double t) => (1 - math.cos(2 * math.pi * t)) / 2;

class _RtlRadarState extends State<RtlRadar>
    with SingleTickerProviderStateMixin {
  final GlobalKey _contentKey = GlobalKey(debugLabel: 'rtl_radar content');
  final GlobalKey _stackKey = GlobalKey(debugLabel: 'rtl_radar stack');

  /// Drives the soft pulse of the selected issue, one cycle per 1.4 s.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  bool _reduceMotion = false;

  late RtlScanner _scanner;
  RtlRadarController? _ownController;
  Timer? _timer;
  String _signature = '';
  bool _lastAppFlipped = false;
  Offset _fab = const Offset(12, 24); // from bottom-left

  RtlRadarController get _c =>
      widget.controller ?? (_ownController ??= RtlRadarController());

  /// Whether the whole app is shown flipped. Only this moves the widgets, so
  /// only this needs a rescan.
  static bool _isAppFlipped(RtlRadarController c) =>
      c.isFlipped && c.flipScope == RtlFlipScope.app;

  @override
  void initState() {
    super.initState();
    _scanner = _makeScanner();
    if (widget.enabled && widget.initiallyActive) _c._active = true;
    _c.addListener(_onController);
    _lastAppFlipped = _isAppFlipped(_c);
    _syncTimer();
  }

  RtlScanner _makeScanner() =>
      RtlScanner(rules: widget.rules, ignorePaths: widget.ignorePaths);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _syncPulseSoon();
  }

  @override
  void didUpdateWidget(RtlRadar old) {
    super.didUpdateWidget(old);
    final RtlRadarController oldController =
        old.controller ?? (_ownController ??= RtlRadarController());
    if (oldController != _c) {
      oldController.removeListener(_onController);
      _c.addListener(_onController);
      _signature = '';
    }
    if (old.rules != widget.rules ||
        !listEquals(old.ignorePaths, widget.ignorePaths)) {
      _scanner = _makeScanner();
    }
    if (old.scanInterval != widget.scanInterval) {
      _timer?.cancel();
      _timer = null;
    }
    if (old.animate != widget.animate) _syncPulseSoon();
    _syncTimer();
  }

  @override
  void reassemble() {
    super.reassemble();
    _scanSoon();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulse.dispose();
    _c.removeListener(_onController);
    _ownController?.dispose();
    super.dispose();
  }

  void _onController() {
    if (!mounted) return;
    final bool appFlipped = _isAppFlipped(_c);
    if (appFlipped != _lastAppFlipped) {
      _lastAppFlipped = appFlipped;
      _scanSoon();
    }
    _syncTimer();
    _syncPulse();
    setState(() {});
  }

  /// Runs the pulse exactly while an issue is selected, the radar is on and
  /// motion is allowed. Otherwise the pulse stops and rests at zero.
  void _syncPulse() {
    final bool want =
        widget.enabled &&
        widget.animate &&
        !_reduceMotion &&
        _c.isActive &&
        _c.selectedIndex >= 0;
    if (want) {
      if (!_pulse.isAnimating) _pulse.repeat();
    } else if (_pulse.isAnimating || _pulse.value != 0) {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  /// [_syncPulse] after this frame, for changes that happen while building.
  void _syncPulseSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncPulse();
    });
  }

  /// Runs the scan timer exactly while the radar is enabled and active.
  void _syncTimer() {
    final bool want = widget.enabled && _c.isActive;
    if (want && _timer == null) {
      _timer = Timer.periodic(widget.scanInterval, (_) => _scan());
      _scanSoon();
    } else if (!want && _timer != null) {
      _timer!.cancel();
      _timer = null;
      _signature = '';
    }
  }

  void _scanSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _scan());
  }

  void _scan() {
    if (!mounted || !widget.enabled || !_c.isActive) return;
    final BuildContext? content = _contentKey.currentContext;
    final RenderObject? stack = _stackKey.currentContext?.findRenderObject();
    if (content is! Element || stack == null) return;
    List<RtlIssue> issues = _scanner.scan(content, relativeTo: stack);
    if (!widget.showInfo) {
      issues =
          issues.where((RtlIssue i) => i.severity != RtlSeverity.info).toList();
    }
    final String signature = issues
        .map((RtlIssue i) => '${i.identity}@${i.rect}')
        .join('\n');
    if (signature == _signature) return;
    _signature = signature;
    _c._updateIssues(issues);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;

    final RtlRadarController c = _c;
    final MediaQueryData? media = MediaQuery.maybeOf(context);
    final EdgeInsets safe = media?.padding ?? EdgeInsets.zero;
    final TextDirection ambient =
        Directionality.maybeOf(context) ?? TextDirection.ltr;
    final List<RtlIssue> issues = c.issues;
    final bool appFlipped = _isAppFlipped(c);
    // Selected scope: the app stays as it is and the selected widget is
    // previewed flipped on top of it.
    final bool previewFlipped = c.isActive && c.isFlipped && !appFlipped;

    Widget content = KeyedSubtree(key: _contentKey, child: widget.child);
    if (appFlipped) {
      content = Directionality(
        // Radar-owned: keyed so the hardcoded-directionality rule skips it.
        key: const ValueKey<String>('rtl_radar_app_direction'),
        textDirection:
            ambient == TextDirection.rtl
                ? TextDirection.ltr
                : TextDirection.rtl,
        child: content,
      );
    }

    // Stack children below the radar's own chrome: the app, then the preview.
    final List<Widget> layers = <Widget>[content];
    final List<Widget> chrome = <Widget>[];
    if (c.isActive) {
      final int selected = c.selectedIndex;
      // The details count only the issues that the list shows.
      final List<int> shown = _shownIndices(issues, c.listFilter);
      final int shownPosition = shown.indexOf(selected);
      chrome
        ..add(
          Positioned.fill(
            child: IgnorePointer(
              // Rebuilt on every pulse tick, which is cheap: only the painter
              // is rebuilt, not the app.
              child: AnimatedBuilder(
                animation: _pulse,
                builder:
                    (BuildContext context, Widget? child) => CustomPaint(
                      painter: _IssuePainter(
                        issues,
                        selected,
                        _breath(_pulse.value),
                      ),
                    ),
              ),
            ),
          ),
        )
        ..addAll(_badges(issues, selected))
        ..add(
          Positioned(
            left: 8,
            right: 8,
            bottom: 8 + safe.bottom,
            child: _Toolbar(
              issues: issues,
              flipped: c.isFlipped,
              flipScope: c.flipScope,
              listOpen: c.isListOpen,
              onFlip: () => c.isFlipped = !c.isFlipped,
              onScope: (RtlFlipScope s) => c.flipScope = s,
              onList: () => c.isListOpen = !c.isListOpen,
              onClose: () => c.isActive = false,
            ),
          ),
        );
      if (previewFlipped) {
        final RtlIssue? picked = c.selectedIssue;
        if (picked == null) {
          chrome.add(
            Positioned(
              left: 8,
              right: 8,
              bottom: 8 + safe.bottom + _Toolbar.height + 8,
              child: const Center(
                child: _Hint('Select an issue to preview it flipped'),
              ),
            ),
          );
        } else if (_canPreview(picked)) {
          layers.add(_flipPreview(picked));
        } else {
          chrome.add(
            Positioned(
              left: 8,
              right: 8,
              top: 8 + safe.top,
              child: const Center(
                child: _Hint("Can't preview this widget. Use Flip: App"),
              ),
            ),
          );
        }
      }
      if (selected >= 0 && !c.isListOpen) {
        chrome.add(
          Positioned(
            left: 8,
            right: 8,
            bottom: 8 + safe.bottom + _Toolbar.height + 8,
            child: _DetailCard(
              issue: issues[selected],
              index: shownPosition < 0 ? selected : shownPosition,
              total: shownPosition < 0 ? issues.length : shown.length,
              onPrevious: c.selectPrevious,
              onNext: c.selectNext,
              onClose: () => c.select(null),
            ),
          ),
        );
      }
      if (c.isListOpen) {
        chrome.add(
          Positioned(
            left: 8,
            right: 8,
            top: 8 + safe.top,
            bottom: 8 + safe.bottom + _Toolbar.height + 8,
            child: _IssueList(
              issues: issues,
              filter: c.listFilter,
              showInfo: widget.showInfo,
              onFilter: (RtlSeverity? f) => c.listFilter = f,
              onSelect: c.select,
            ),
          ),
        );
      }
    } else {
      chrome.add(
        Positioned(
          left: _fab.dx,
          bottom: _fab.dy + safe.bottom,
          child: GestureDetector(
            onTap: () => c.isActive = true,
            onPanUpdate:
                (DragUpdateDetails d) => setState(() {
                  _fab = Offset(
                    (_fab.dx + d.delta.dx).clamp(0.0, double.infinity),
                    (_fab.dy - d.delta.dy).clamp(0.0, double.infinity),
                  );
                }),
            child: const _Pill(),
          ),
        ),
      );
    }

    return Stack(
      key: _stackKey,
      textDirection: TextDirection.ltr,
      fit: StackFit.passthrough,
      children: <Widget>[
        ...layers,
        // The radar UI is always laid out left-to-right in English, whatever
        // the app's direction is. The preview is not wrapped: it must look
        // like the app.
        for (final Widget w in chrome) _Chrome(child: w),
      ],
    );
  }

  /// Whether [issue]'s widget can be copied into a preview: it must still be
  /// on screen and a copy must not clash with a GlobalKey.
  static bool _canPreview(RtlIssue issue) {
    final Element? element = issue.element;
    return element != null &&
        element.mounted &&
        issue.rect != null &&
        element.widget.key is! GlobalKey;
  }

  /// The widget of [issue], built again flipped in the app's own look and laid
  /// over its rect. Requires [_canPreview].
  Widget _flipPreview(RtlIssue issue) {
    final Element element = issue.element!;
    final Directionality? direction =
        element.findAncestorWidgetOfExactType<Directionality>();
    final TextDirection appDirection =
        direction?.textDirection ?? TextDirection.ltr;
    // The theme and text style come from the widget's own place in the app,
    // so the copy looks the same. find...OfExactType does not make the app
    // depend on them.
    final Theme? theme = element.findAncestorWidgetOfExactType<Theme>();
    final DefaultTextStyle? text =
        element.findAncestorWidgetOfExactType<DefaultTextStyle>();
    final IconTheme? icons = element.findAncestorWidgetOfExactType<IconTheme>();

    Widget child = Directionality(
      key: const ValueKey<String>('rtl_radar_flip_preview_direction'),
      textDirection:
          appDirection == TextDirection.rtl
              ? TextDirection.ltr
              : TextDirection.rtl,
      child: element.widget,
    );
    child = Material(type: MaterialType.transparency, child: child);
    if (text != null) {
      child = DefaultTextStyle(
        style: text.style,
        textAlign: text.textAlign,
        softWrap: text.softWrap,
        overflow: text.overflow,
        maxLines: text.maxLines,
        textWidthBasis: text.textWidthBasis,
        textHeightBehavior: text.textHeightBehavior,
        child: child,
      );
    }
    if (icons != null) child = IconTheme(data: icons.data, child: child);
    if (theme != null) child = Theme(data: theme.data, child: child);

    return Positioned.fromRect(
      key: const ValueKey<String>('rtl_radar_flip_preview'),
      rect: issue.rect!,
      child: IgnorePointer(
        child: ClipRect(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: theme?.data.scaffoldBackgroundColor ?? Colors.white,
              border: Border.all(color: _accent, width: 1.5),
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  List<Widget> _badges(List<RtlIssue> issues, int selected) {
    const double size = 18;
    final Map<Offset, int> stacked = <Offset, int>{};
    final List<Widget> badges = <Widget>[];
    for (int i = 0; i < issues.length; i++) {
      final Rect? rect = issues[i].rect;
      if (rect == null) continue;
      final int n = stacked[rect.topLeft] ?? 0;
      stacked[rect.topLeft] = n + 1;
      badges.add(
        Positioned(
          left: (rect.left - size / 2 + n * (size - 4)).clamp(
            0.0,
            double.infinity,
          ),
          top: (rect.top - size / 2).clamp(0.0, double.infinity),
          child: GestureDetector(
            onTap: () => _c.select(i),
            // Only the selected badge pulses; the others are static.
            child:
                i == selected
                    ? AnimatedBuilder(
                      animation: _pulse,
                      builder:
                          (BuildContext context, Widget? child) => _badgeBox(
                            issues[i],
                            i,
                            selected: true,
                            glow: _breath(_pulse.value),
                          ),
                    )
                    : _badgeBox(issues[i], i, selected: false, glow: 0),
          ),
        ),
      );
    }
    return badges;
  }

  /// One numbered badge. A selected badge gets a glow of strength [glow]
  /// (0 to 1); the others are drawn without one.
  Widget _badgeBox(
    RtlIssue issue,
    int index, {
    required bool selected,
    required double glow,
  }) {
    final Color color = _colorOf(issue.severity);
    return Container(
      width: _badgeSize,
      height: _badgeSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: selected ? 2.5 : 1.2),
        boxShadow:
            selected
                ? <BoxShadow>[
                  BoxShadow(
                    color: color.withValues(alpha: 0.3 + 0.4 * glow),
                    blurRadius: 4 + 8 * glow,
                    spreadRadius: 1 + 3 * glow,
                  ),
                ]
                : null,
      ),
      child: Text(
        '${index + 1}',
        style: const TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// Side length of a numbered badge on the screen, in logical pixels.
const double _badgeSize = 18;

/// Wraps a piece of radar UI so it renders the same everywhere: LTR, with a
/// plain text style, even above `MaterialApp`.
class _Chrome extends StatelessWidget {
  const _Chrome({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // A Positioned must stay a direct child of the Stack, so wrap its child.
    final Widget w = child;
    Widget wrap(Widget inner) => Directionality(
      // Radar-owned: keyed so the hardcoded-directionality rule skips it.
      key: const ValueKey<String>('rtl_radar_chrome'),
      textDirection: TextDirection.ltr,
      child: DefaultTextStyle(
        style: const TextStyle(
          fontSize: 13,
          color: Colors.white,
          decoration: TextDecoration.none,
          fontWeight: FontWeight.normal,
          height: 1.3,
        ),
        child: IconTheme(
          data: const IconThemeData(color: Colors.white, size: 18),
          child: inner,
        ),
      ),
    );
    if (w is Positioned) {
      return Positioned(
        left: w.left,
        top: w.top,
        right: w.right,
        bottom: w.bottom,
        width: w.width,
        height: w.height,
        child: wrap(w.child),
      );
    }
    return wrap(w);
  }
}

class _IssuePainter extends CustomPainter {
  /// Paints the outlines. [glow] (0 to 1) is the breathing strength of the
  /// selected outline; the overlay passes a new value on every pulse tick.
  const _IssuePainter(this.issues, this.selected, this.glow);

  final List<RtlIssue> issues;
  final int selected;
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < issues.length; i++) {
      final Rect? rect = issues[i].rect;
      if (rect == null) continue;
      final Color color = _colorOf(issues[i].severity);
      final bool isSelected = i == selected;
      if (isSelected) {
        // A soft halo around the selected outline that breathes with [glow].
        canvas.drawRect(
          rect.inflate(2 + 3 * glow),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = color.withValues(alpha: 0.15 + 0.35 * glow),
        );
      }
      canvas
        ..drawRect(
          rect,
          Paint()
            ..color = color.withValues(
              alpha: isSelected ? 0.22 + 0.08 * glow : 0.10,
            ),
        )
        ..drawRect(
          rect.deflate(0.75),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = isSelected ? 3 : 1.5
            ..color = color,
        );
    }
  }

  @override
  bool shouldRepaint(_IssuePainter old) =>
      old.issues != issues || old.selected != selected || old.glow != glow;
}

class _Pill extends StatelessWidget {
  const _Pill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _panelColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const <BoxShadow>[
          BoxShadow(blurRadius: 8, color: Color(0x55000000)),
        ],
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.radar, size: 16),
          SizedBox(width: 6),
          Text('RTL Radar', style: TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.issues,
    required this.flipped,
    required this.flipScope,
    required this.listOpen,
    required this.onFlip,
    required this.onScope,
    required this.onList,
    required this.onClose,
  });

  static const double height = 48;

  final List<RtlIssue> issues;
  final bool flipped;
  final RtlFlipScope flipScope;
  final bool listOpen;
  final VoidCallback onFlip;
  final ValueChanged<RtlFlipScope> onScope;
  final VoidCallback onList;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    int count(RtlSeverity s) =>
        issues.where((RtlIssue i) => i.severity == s).length;
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: _panelColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const <BoxShadow>[
          BoxShadow(blurRadius: 10, color: Color(0x55000000)),
        ],
      ),
      // One FittedBox for the whole row: on a narrow screen (360 dp) the
      // row shrinks a little instead of overflowing.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.radar, size: 16),
            const SizedBox(width: 8),
            if (issues.isEmpty)
              const Text(
                'No RTL issues',
                style: TextStyle(color: Color(0xFF81C784)),
              )
            else ...<Widget>[
              _Count(count(RtlSeverity.error), _errorColor),
              _Count(count(RtlSeverity.warning), _warningColor),
              _Count(count(RtlSeverity.info), _infoColor),
            ],
            _ToolButton(
              icon: Icons.swap_horiz,
              label: flipped ? 'Flipped' : 'Flip',
              active: flipped,
              onTap: onFlip,
            ),
            if (flipped) _ScopeSwitch(scope: flipScope, onChanged: onScope),
            _ToolButton(
              icon: Icons.list,
              label: 'List',
              active: listOpen,
              onTap: onList,
            ),
            _ToolButton(icon: Icons.close, label: '', onTap: onClose),
          ],
        ),
      ),
    );
  }
}

/// The "Selected | App" choice shown next to Flip while flipping.
class _ScopeSwitch extends StatelessWidget {
  const _ScopeSwitch({required this.scope, required this.onChanged});

  final RtlFlipScope scope;
  final ValueChanged<RtlFlipScope> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 4),
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: const Color(0x1FFFFFFF),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _Segment(
            label: 'Selected',
            selected: scope == RtlFlipScope.selected,
            onTap: () => onChanged(RtlFlipScope.selected),
          ),
          _Segment(
            label: 'App',
            selected: scope == RtlFlipScope.app,
            onTap: () => onChanged(RtlFlipScope.app),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: selected ? const Color(0x55FFFFFF) : null,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

/// A short line of radar text above the toolbar or at the top of the screen.
class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _panelColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text, style: const TextStyle(fontSize: 13)),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.count, this.color);

  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (count == 0) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$count',
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(left: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: active ? const Color(0x33FFFFFF) : null,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 16),
            if (label.isNotEmpty) ...<Widget>[
              const SizedBox(width: 4),
              Text(label, style: const TextStyle(fontSize: 13)),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.issue,
    required this.index,
    required this.total,
    required this.onPrevious,
    required this.onNext,
    required this.onClose,
  });

  final RtlIssue issue;
  final int index;
  final int total;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final Color color = _colorOf(issue.severity);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: _panelColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  issue.severity.name.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${issue.ruleId} · ${issue.widgetType}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${index + 1}/$total',
                style: const TextStyle(color: Colors.white70),
              ),
              _ToolButton(
                icon: Icons.chevron_left,
                label: '',
                onTap: onPrevious,
              ),
              _ToolButton(icon: Icons.chevron_right, label: '', onTap: onNext),
              _ToolButton(icon: Icons.close, label: '', onTap: onClose),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            issue.message,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13),
          ),
          if (issue.suggestion != null) ...<Widget>[
            const SizedBox(height: 6),
            _CopyBox(text: issue.suggestion!, monospace: true),
          ],
          if (issue.location != null) ...<Widget>[
            const SizedBox(height: 6),
            _CopyBox(
              text: issue.location!.short,
              copyText: issue.location!.toString(),
            ),
          ],
        ],
      ),
    );
  }
}

/// A copyable line of code or a location. Tapping copies [copyText] (or
/// [text]).
class _CopyBox extends StatelessWidget {
  const _CopyBox({required this.text, this.copyText, this.monospace = false});

  final String text;
  final String? copyText;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Clipboard.setData(ClipboardData(text: copyText ?? text));
        debugPrint('rtl_radar: copied "${copyText ?? text}"');
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0x1FFFFFFF),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontFamily: monospace ? 'monospace' : null,
                  fontSize: 13.5,
                  color: const Color(0xFF9CDCFE),
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.copy, size: 14, color: Colors.white60),
          ],
        ),
      ),
    );
  }
}

/// The list of all issues, with filter chips on top. Rows show the same
/// numbers as the badges on the screen.
class _IssueList extends StatelessWidget {
  const _IssueList({
    required this.issues,
    required this.filter,
    required this.showInfo,
    required this.onFilter,
    required this.onSelect,
  });

  final List<RtlIssue> issues;
  final RtlSeverity? filter;
  final bool showInfo;
  final ValueChanged<RtlSeverity?> onFilter;
  final ValueChanged<int> onSelect;

  int _count(RtlSeverity s) =>
      issues.where((RtlIssue i) => i.severity == s).length;

  @override
  Widget build(BuildContext context) {
    final List<int> shown = _shownIndices(issues, filter);
    return Container(
      decoration: BoxDecoration(
        color: _panelColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Scrolls sideways on a narrow screen instead of overflowing.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _FilterChip(
                  label: 'All',
                  count: issues.length,
                  selected: filter == null,
                  onTap: () => onFilter(null),
                ),
                _FilterChip(
                  label: 'Errors',
                  count: _count(RtlSeverity.error),
                  color: _errorColor,
                  selected: filter == RtlSeverity.error,
                  onTap: () => onFilter(RtlSeverity.error),
                ),
                _FilterChip(
                  label: 'Warnings',
                  count: _count(RtlSeverity.warning),
                  color: _warningColor,
                  selected: filter == RtlSeverity.warning,
                  onTap: () => onFilter(RtlSeverity.warning),
                ),
                if (showInfo)
                  _FilterChip(
                    label: 'Info',
                    count: _count(RtlSeverity.info),
                    color: _infoColor,
                    selected: filter == RtlSeverity.info,
                    onTap: () => onFilter(RtlSeverity.info),
                  ),
              ],
            ),
          ),
          Expanded(
            child:
                shown.isEmpty
                    ? Center(
                      child: Text(
                        issues.isEmpty
                            ? 'Nothing to fix on this screen 🎉'
                            : 'No issues with this filter',
                      ),
                    )
                    : ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: shown.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 1),
                      itemBuilder: (BuildContext context, int row) {
                        final int i = shown[row];
                        final RtlIssue issue = issues[i];
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onSelect(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Container(
                                  width: 20,
                                  height: 20,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: _colorOf(issue.severity),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${i + 1}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        '${issue.ruleId} · ${issue.widgetType}',
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        issue.message,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Colors.white70,
                                        ),
                                      ),
                                      if (issue.location != null)
                                        Text(
                                          issue.location!.short,
                                          style: const TextStyle(
                                            color: Color(0xFF9CDCFE),
                                            fontSize: 13,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
          ),
        ],
      ),
    );
  }
}

/// One filter choice above the issue list: a label and how many issues it
/// stands for.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.color,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? (color ?? _accent) : const Color(0x1FFFFFFF),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              '$count',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
