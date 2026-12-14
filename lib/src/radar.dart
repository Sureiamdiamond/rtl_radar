import 'dart:async';

import 'package:flutter/foundation.dart';
// Kept for compatibility with Flutter versions before material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'issue.dart';
import 'rules.dart';
import 'scanner.dart';

const Color _errorColor = Color(0xFFE53935);
const Color _warningColor = Color(0xFFFFA000);
const Color _infoColor = Color(0xFF1E88E5);
const Color _panelColor = Color(0xF20B1A33);

Color _colorOf(RtlSeverity s) => switch (s) {
  RtlSeverity.error => _errorColor,
  RtlSeverity.warning => _warningColor,
  RtlSeverity.info => _infoColor,
};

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
/// print(radar.issues.length); // what is on screen right now
/// ```
class RtlRadarController extends ChangeNotifier {
  /// Creates a controller. The radar starts on when [active] is true.
  RtlRadarController({bool active = false}) : _active = active;

  bool _active;
  bool _listOpen = false;
  bool _flipped = false;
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

  /// Whether the app is shown in the opposite text direction.
  bool get isFlipped => _flipped;
  set isFlipped(bool value) {
    if (value == _flipped) return;
    _flipped = value;
    _selected = null;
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
    if (_issues.isEmpty) return;
    final int current = selectedIndex;
    final int n = _issues.length;
    select(current < 0 ? 0 : ((current + delta) % n + n) % n);
  }

  /// Prints the full report of [issues] to the console.
  void printReport() => debugPrint(formatRtlReport(_issues));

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
  });

  /// Returns a builder for `MaterialApp.builder` / `CupertinoApp.builder`.
  static TransitionBuilder builder({
    bool enabled = kDebugMode,
    List<RtlRule>? rules,
    List<String> ignorePaths = const <String>[],
    bool initiallyActive = false,
    bool showInfo = false,
    RtlRadarController? controller,
  }) {
    return (BuildContext context, Widget? child) => RtlRadar(
      enabled: enabled,
      rules: rules,
      ignorePaths: ignorePaths,
      initiallyActive: initiallyActive,
      showInfo: showInfo,
      controller: controller,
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

  @override
  State<RtlRadar> createState() => _RtlRadarState();
}

class _RtlRadarState extends State<RtlRadar> {
  final GlobalKey _contentKey = GlobalKey(debugLabel: 'rtl_radar content');
  final GlobalKey _stackKey = GlobalKey(debugLabel: 'rtl_radar stack');

  late RtlScanner _scanner;
  RtlRadarController? _ownController;
  Timer? _timer;
  String _signature = '';
  bool _lastFlipped = false;
  Offset _fab = const Offset(12, 24); // from bottom-left

  RtlRadarController get _c =>
      widget.controller ?? (_ownController ??= RtlRadarController());

  @override
  void initState() {
    super.initState();
    _scanner = _makeScanner();
    if (widget.enabled && widget.initiallyActive) _c._active = true;
    _c.addListener(_onController);
    _lastFlipped = _c.isFlipped;
    _syncTimer();
  }

  RtlScanner _makeScanner() =>
      RtlScanner(rules: widget.rules, ignorePaths: widget.ignorePaths);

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
    _c.removeListener(_onController);
    _ownController?.dispose();
    super.dispose();
  }

  void _onController() {
    if (!mounted) return;
    if (_c.isFlipped != _lastFlipped) {
      _lastFlipped = _c.isFlipped;
      _scanSoon();
    }
    _syncTimer();
    setState(() {});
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

    Widget content = KeyedSubtree(key: _contentKey, child: widget.child);
    if (c.isFlipped) {
      content = Directionality(
        textDirection:
            ambient == TextDirection.rtl
                ? TextDirection.ltr
                : TextDirection.rtl,
        child: content,
      );
    }

    final List<Widget> chrome = <Widget>[];
    if (c.isActive) {
      final int selected = c.selectedIndex;
      chrome
        ..add(
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _IssuePainter(issues, selected)),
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
              listOpen: c.isListOpen,
              onFlip: () => c.isFlipped = !c.isFlipped,
              onList: () => c.isListOpen = !c.isListOpen,
              onPrint: c.printReport,
              onClose: () => c.isActive = false,
            ),
          ),
        );
      if (selected >= 0 && !c.isListOpen) {
        chrome.add(
          Positioned(
            left: 8,
            right: 8,
            bottom: 8 + safe.bottom + _Toolbar.height + 8,
            child: _DetailCard(
              issue: issues[selected],
              index: selected,
              total: issues.length,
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
            child: _IssueList(issues: issues, onSelect: c.select),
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
        content,
        // The radar UI is always laid out left-to-right in English, whatever
        // the app's direction is.
        for (final Widget w in chrome) _Chrome(child: w),
      ],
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
            child: Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _colorOf(issues[i].severity),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white,
                  width: i == selected ? 2.5 : 1.2,
                ),
              ),
              child: Text(
                '${i + 1}',
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      );
    }
    return badges;
  }
}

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
      textDirection: TextDirection.ltr,
      child: DefaultTextStyle(
        style: const TextStyle(
          fontSize: 12,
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
  _IssuePainter(this.issues, this.selected);

  final List<RtlIssue> issues;
  final int selected;

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < issues.length; i++) {
      final Rect? rect = issues[i].rect;
      if (rect == null) continue;
      final Color color = _colorOf(issues[i].severity);
      final bool isSelected = i == selected;
      canvas
        ..drawRect(
          rect,
          Paint()..color = color.withValues(alpha: isSelected ? 0.28 : 0.10),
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
      old.issues != issues || old.selected != selected;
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
    required this.listOpen,
    required this.onFlip,
    required this.onList,
    required this.onPrint,
    required this.onClose,
  });

  static const double height = 48;

  final List<RtlIssue> issues;
  final bool flipped;
  final bool listOpen;
  final VoidCallback onFlip;
  final VoidCallback onList;
  final VoidCallback onPrint;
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
      child: Row(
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
          const Spacer(),
          _ToolButton(
            icon: Icons.swap_horiz,
            label: flipped ? 'Flipped' : 'Flip',
            active: flipped,
            onTap: onFlip,
          ),
          _ToolButton(
            icon: Icons.list,
            label: 'List',
            active: listOpen,
            onTap: onList,
          ),
          _ToolButton(icon: Icons.terminal, label: 'Log', onTap: onPrint),
          _ToolButton(icon: Icons.close, label: '', onTap: onClose),
        ],
      ),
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
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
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
              Text(label, style: const TextStyle(fontSize: 11)),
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
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${issue.ruleId} · ${issue.widgetType}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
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
          const SizedBox(height: 6),
          Text(issue.message),
          if (issue.suggestion != null) ...<Widget>[
            const SizedBox(height: 8),
            _CopyBox(label: 'Fix', text: issue.suggestion!, monospace: true),
          ],
          if (issue.location != null) ...<Widget>[
            const SizedBox(height: 6),
            _CopyBox(
              label: 'At',
              text: issue.location!.short,
              copyText: issue.location!.toString(),
            ),
          ],
        ],
      ),
    );
  }
}

class _CopyBox extends StatelessWidget {
  const _CopyBox({
    required this.label,
    required this.text,
    this.copyText,
    this.monospace = false,
  });

  final String label;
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
            Text(
              '$label  ',
              style: const TextStyle(color: Colors.white60, fontSize: 11),
            ),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontFamily: monospace ? 'monospace' : null,
                  fontSize: 11.5,
                  color: const Color(0xFF9CDCFE),
                ),
              ),
            ),
            const Icon(Icons.copy, size: 14, color: Colors.white60),
          ],
        ),
      ),
    );
  }
}

class _IssueList extends StatelessWidget {
  const _IssueList({required this.issues, required this.onSelect});

  final List<RtlIssue> issues;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _panelColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child:
          issues.isEmpty
              ? const Center(child: Text('Nothing to fix on this screen 🎉'))
              : ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 6),
                itemCount: issues.length,
                separatorBuilder: (_, _) => const SizedBox(height: 1),
                itemBuilder: (BuildContext context, int i) {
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
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  '${issue.ruleId} · ${issue.widgetType}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  issue.message,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white70),
                                ),
                                if (issue.location != null)
                                  Text(
                                    issue.location!.short,
                                    style: const TextStyle(
                                      color: Color(0xFF9CDCFE),
                                      fontSize: 11,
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
    );
  }
}
