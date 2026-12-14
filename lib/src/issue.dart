import 'package:flutter/widgets.dart';

/// How bad an [RtlIssue] is.
enum RtlSeverity {
  /// The layout is definitely not mirrored in the other direction.
  error,

  /// Very likely a bug, but there are legitimate uses.
  warning,

  /// Worth a look; often intentional.
  info,
}

/// Where a widget was created in source code.
@immutable
class RtlSourceLocation {
  /// Creates a source location.
  const RtlSourceLocation({
    required this.file,
    required this.line,
    required this.column,
  });

  /// Full path or URI of the file, as reported by the Dart compiler.
  final String file;

  /// 1-based line.
  final int line;

  /// 1-based column.
  final int column;

  /// The path starting at the package's `lib/` or `test/` folder when
  /// possible, for compact display.
  String get shortFile {
    final String path =
        file.startsWith('file://') ? Uri.parse(file).toFilePath() : file;
    for (final String marker in const <String>['/lib/', '/test/', r'\lib\']) {
      final int i = path.lastIndexOf(marker);
      if (i >= 0) return path.substring(i + 1);
    }
    return path;
  }

  /// Compact `lib/foo.dart:12:5` form.
  String get short => '$shortFile:$line:$column';

  /// Full `path:line:column` form; IDE consoles make this clickable.
  @override
  String toString() {
    final String path =
        file.startsWith('file://') ? Uri.parse(file).toFilePath() : file;
    return '$path:$line:$column';
  }

  @override
  bool operator ==(Object other) =>
      other is RtlSourceLocation &&
      other.file == file &&
      other.line == line &&
      other.column == column;

  @override
  int get hashCode => Object.hash(file, line, column);
}

/// One RTL problem found in the widget tree.
@immutable
class RtlIssue {
  /// Creates an issue.
  const RtlIssue({
    required this.ruleId,
    required this.severity,
    required this.message,
    required this.widgetType,
    this.suggestion,
    this.location,
    this.rect,
    this.element,
  });

  /// The id of the rule that reported it, e.g. `directional-insets`.
  final String ruleId;

  /// How bad it is.
  final RtlSeverity severity;

  /// What is wrong.
  final String message;

  /// How to fix it, as code when possible.
  final String? suggestion;

  /// The runtime type name of the offending widget.
  final String widgetType;

  /// Where the widget was created, when creation tracking is available
  /// (it is by default in debug builds started from the IDE or `flutter run`
  /// and in `flutter test`).
  final RtlSourceLocation? location;

  /// The widget's bounds, relative to the render box passed to the scanner
  /// (or global coordinates when none was passed). Null when it has no size.
  final Rect? rect;

  /// The element the issue was found on. Only valid until the next frame.
  final Element? element;

  /// A key that stays the same for the same problem across scans.
  String get identity =>
      '$ruleId|${location ?? widgetType}|${rect?.topLeft}|$message';

  @override
  String toString() {
    final String where =
        location == null ? widgetType : '$widgetType at $location';
    final StringBuffer b = StringBuffer(
      '[${severity.name}] $ruleId: $where\n  $message',
    );
    if (suggestion != null) b.write('\n  fix: $suggestion');
    return b.toString();
  }
}
