import 'dart:collection';
import 'dart:convert';

import 'issue.dart';

/// A set of known issues that a project has agreed to live with for now.
///
/// Use it in CI or in a test to fail only on problems that are new compared
/// to the baseline. Keys do not contain line or column numbers, so a
/// baseline survives edits to the file around an issue. Identical known
/// issues are counted: a baseline that knows two copies of an issue allows
/// two copies, and a third one is reported as new.
///
/// ```dart
/// final baseline = RtlBaseline.fromJson(
///   File('rtl_baseline.json').readAsStringSync(),
/// );
/// // Only the issues that the baseline does not know about:
/// final List<RtlIssue> fresh = RtlScanner().scanApp(baseline: baseline);
/// ```
class RtlBaseline {
  RtlBaseline._(Map<String, int> counts)
    : _counts = Map<String, int>.unmodifiable(
        SplayTreeMap<String, int>.of(counts),
      );

  /// Creates a baseline that knows every issue in [issues].
  factory RtlBaseline.fromIssues(Iterable<RtlIssue> issues) {
    final Map<String, int> counts = <String, int>{};
    for (final RtlIssue issue in issues) {
      final String key = keyOf(issue);
      counts[key] = (counts[key] ?? 0) + 1;
    }
    return RtlBaseline._(counts);
  }

  /// Reads a baseline written by [toJson].
  ///
  /// Throws a [FormatException] when [json] is not a baseline of a version
  /// this library understands.
  factory RtlBaseline.fromJson(String json) {
    final Object? decoded = jsonDecode(json);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('An RTL baseline is a JSON object.');
    }
    final Object? version = decoded['version'];
    if (version != 1) {
      throw FormatException('Unsupported RTL baseline version: $version.');
    }
    final Object? raw = decoded['issues'];
    if (raw is! Map<String, Object?>) {
      throw const FormatException(
        'The "issues" of an RTL baseline must be an object.',
      );
    }
    final Map<String, int> counts = <String, int>{};
    for (final MapEntry<String, Object?> entry in raw.entries) {
      final Object? count = entry.value;
      if (count is! int || count < 1) {
        throw FormatException(
          'The count for "${entry.key}" must be a positive integer.',
        );
      }
      counts[entry.key] = count;
    }
    return RtlBaseline._(counts);
  }

  final Map<String, int> _counts;

  /// The key of [issue] in a baseline: `ruleId|file|message`, where the file
  /// is the path as shown in the report (empty when the location is unknown).
  static String keyOf(RtlIssue issue) =>
      '${issue.ruleId}|${issue.location?.shortFile ?? ''}|${issue.message}';

  /// How many known issues each key stands for, sorted by key.
  Map<String, int> get counts => _counts;

  /// The total number of known issues.
  int get length =>
      _counts.values.fold<int>(0, (int sum, int count) => sum + count);

  /// Whether the baseline knows no issues at all.
  bool get isEmpty => _counts.isEmpty;

  /// Whether the baseline still has a known slot for [issue]. Note that this
  /// does not consume anything; use [newIssues] for a whole list.
  bool covers(RtlIssue issue) => (_counts[keyOf(issue)] ?? 0) > 0;

  /// The issues in [issues] that go beyond this baseline, in their order.
  ///
  /// Counts are respected: each known slot absorbs one matching issue.
  List<RtlIssue> newIssues(Iterable<RtlIssue> issues) {
    final Map<String, int> left = <String, int>{};
    final List<RtlIssue> fresh = <RtlIssue>[];
    for (final RtlIssue issue in issues) {
      final String key = keyOf(issue);
      final int remaining = left.putIfAbsent(key, () => _counts[key] ?? 0);
      if (remaining > 0) {
        left[key] = remaining - 1;
      } else {
        fresh.add(issue);
      }
    }
    return fresh;
  }

  /// The baseline as pretty-printed JSON with sorted keys:
  /// `{"version": 1, "issues": {"<key>": <count>}}`.
  String toJson() => const JsonEncoder.withIndent(
    '  ',
  ).convert(<String, Object?>{'version': 1, 'issues': _counts});
}

/// Formats [issues] as JSON for tools and dashboards.
///
/// The document is `{"version": 1, "count": n, "issues": [...]}`. Each item
/// has `ruleId`, `severity`, `message`, `suggestion`, `file` (relative as
/// shown), `line`, `column` and `widget`. Missing values are `null`.
String formatRtlReportJson(Iterable<RtlIssue> issues) {
  final List<RtlIssue> list = issues.toList(growable: false);
  return const JsonEncoder.withIndent('  ').convert(<String, Object?>{
    'version': 1,
    'count': list.length,
    'issues': <Map<String, Object?>>[
      for (final RtlIssue issue in list)
        <String, Object?>{
          'ruleId': issue.ruleId,
          'severity': issue.severity.name,
          'message': issue.message,
          'suggestion': issue.suggestion,
          'file': issue.location?.shortFile,
          'line': issue.location?.line,
          'column': issue.location?.column,
          'widget': issue.widgetType,
        },
    ],
  });
}

/// Formats [issues] as Markdown, ready to paste into a pull request comment.
///
/// Starts with a summary line and then one table row per issue.
String formatRtlReportMarkdown(Iterable<RtlIssue> issues) {
  final List<RtlIssue> list = issues.toList(growable: false);
  final StringBuffer b = StringBuffer('## RTL Radar report\n\n');
  if (list.isEmpty) {
    b.write('No RTL issues found.\n');
    return b.toString();
  }
  final int errors = list
      .where((RtlIssue i) => i.severity == RtlSeverity.error)
      .length;
  final int warnings = list
      .where((RtlIssue i) => i.severity == RtlSeverity.warning)
      .length;
  final int infos = list.length - errors - warnings;
  b
    ..write(
      '${list.length} issue(s): $errors error(s), $warnings warning(s), '
      '$infos info.\n\n',
    )
    ..write('| Severity | Rule | Location | Widget | Message | Fix |\n')
    ..write('|---|---|---|---|---|---|\n');
  for (final RtlIssue issue in list) {
    final String location = issue.location?.short ?? '-';
    final String fix = issue.suggestion == null
        ? '-'
        : '`${_cell(issue.suggestion!)}`';
    b.write(
      '| ${issue.severity.name} | `${issue.ruleId}` | `${_cell(location)}` | '
      '${_cell(issue.widgetType)} | ${_cell(issue.message)} | $fix |\n',
    );
  }
  return b.toString();
}

/// Makes [text] safe inside a Markdown table cell.
String _cell(String text) =>
    text.replaceAll('|', r'\|').replaceAll(RegExp(r'\s*\n\s*'), ' ');
