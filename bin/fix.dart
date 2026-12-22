import 'dart:convert';
import 'dart:io';

import 'package:rtl_radar/fixer.dart';

const String _usage = '''
Rewrites left/right Flutter code to its start/end version.

Usage: dart run rtl_radar:fix [options] [files or folders]

Without a path it checks lib. Nothing is written until you pass --apply.

  --apply                 Write the changes to the files.
  --rtl                   The screens were designed in a right-to-left
                          language, so right is the start side.
  --rules=<id,id>         Only fix these rules. All of them by default:
                          directional-insets, directional-alignment,
                          directional-borders, directional-positioned,
                          text-align, mirrored-icons.
  --set-exit-if-changed   Exit with code 1 when there is something to fix.
  --[no-]color            Force colors on or off.
  -h, --help              Show this help.

Keep a line as it is with a comment: // rtl_radar: ignore
Skip a whole file with: // rtl_radar: ignore_file
''';

const List<String> _generated = <String>[
  '.g.dart',
  '.freezed.dart',
  '.gr.dart',
  '.config.dart',
  '.mocks.dart',
];

bool _color = false;

String _paint(String code, String text) =>
    _color ? '\x1B[${code}m$text\x1B[0m' : text;

String _count(int n, String word) => '$n $word${n == 1 ? '' : 's'}';

String _fixes(int n) => n == 1 ? '1 fix' : '$n fixes';

Never _fail(String message) {
  stderr.writeln('$message\n\n$_usage');
  exit(64);
}

void main(List<String> arguments) {
  bool apply = false;
  bool rtl = false;
  bool exitIfChanged = false;
  Set<String> rules = RtlFixer.fixableRules;
  final List<String> paths = <String>[];
  _color = stdout.hasTerminal && stdout.supportsAnsiEscapes;

  for (final String a in arguments) {
    if (a == '--apply') {
      apply = true;
    } else if (a == '--rtl') {
      rtl = true;
    } else if (a == '--set-exit-if-changed') {
      exitIfChanged = true;
    } else if (a == '--color' || a == '--no-color') {
      _color = a == '--color';
    } else if (a == '-h' || a == '--help') {
      stdout.write(_usage);
      return;
    } else if (a.startsWith('--rules=')) {
      rules = a.substring('--rules='.length).split(',').toSet();
      final Set<String> unknown = rules.difference(RtlFixer.fixableRules);
      if (unknown.isNotEmpty) _fail('Cannot fix: ${unknown.join(', ')}');
    } else if (a.startsWith('-')) {
      _fail('Unknown option $a');
    } else {
      paths.add(a);
    }
  }
  if (paths.isEmpty) paths.add('lib');

  final RtlFixer fixer = RtlFixer(writtenForRtl: rtl, rules: rules);
  final List<File> files = _dartFiles(paths);
  final List<String> manual = <String>[];
  int fixes = 0;
  int changedFiles = 0;

  for (final File file in files) {
    final String path = _display(file.path);
    final String source;
    final RtlFixResult result;
    try {
      source = file.readAsStringSync();
      result = fixer.fix(source);
    } on FormatException catch (e) {
      stderr.writeln('Skipped $path: ${e.message}');
      continue;
    } on FileSystemException catch (e) {
      stderr.writeln('Skipped $path: ${e.message}');
      continue;
    }
    for (final RtlSkippedFix s in result.skipped) {
      manual.add('  $path:${s.line}:${s.column}  ${s.code}');
    }
    if (result.fixes.isEmpty) continue;
    fixes += result.fixes.length;
    changedFiles++;
    stdout.writeln('${_paint('1', path)}  ${_fixes(result.fixes.length)}');
    _printDiff(source, result.source);
    if (apply) file.writeAsStringSync(result.source);
  }

  if (manual.isNotEmpty) {
    stdout
      ..writeln(_paint('1', 'Check these by hand'))
      ..writeln('  The code around them may need the left/right type.')
      ..writeln(manual.join('\n'))
      ..writeln();
  }
  final String total = '${_fixes(fixes)} in ${_count(changedFiles, 'file')}';
  if (fixes == 0) {
    stdout.writeln('Nothing to fix in ${_count(files.length, 'file')}.');
  } else if (apply) {
    stdout
      ..writeln(_paint('32', 'Applied $total.'))
      ..writeln('Next: dart format . && flutter analyze');
  } else {
    stdout
      ..writeln(_paint('36', '$total. Nothing was written.'))
      ..writeln('Run again with --apply to write the changes.');
  }
  if (exitIfChanged && fixes > 0) exitCode = 1;
}

/// The fixes never add or remove lines, so a line-by-line diff is enough.
void _printDiff(String before, String after) {
  final List<String> a = const LineSplitter().convert(before);
  final List<String> b = const LineSplitter().convert(after);
  for (int i = 0; i < a.length; i++) {
    if (a[i] == b[i]) continue;
    final String number = '${i + 1}'.padLeft(5);
    stdout
      ..writeln(_paint('31', '$number - ${a[i].trim()}'))
      ..writeln(_paint('32', '$number + ${b[i].trim()}'));
  }
  stdout.writeln();
}

List<File> _dartFiles(List<String> paths) {
  final Map<String, File> files = <String, File>{};
  for (final String path in paths) {
    switch (FileSystemEntity.typeSync(path)) {
      case FileSystemEntityType.file:
        files[path] = File(path);
      case FileSystemEntityType.directory:
        _collect(Directory(path), files);
      default:
        stderr.writeln('$path does not exist.');
        exit(66);
    }
  }
  final List<String> sorted = files.keys.toList()..sort();
  return <File>[for (final String path in sorted) files[path]!];
}

void _collect(Directory directory, Map<String, File> files) {
  for (final FileSystemEntity entity in directory.listSync(
    followLinks: false,
  )) {
    final String name = entity.uri.pathSegments.lastWhere(
      (String s) => s.isNotEmpty,
    );
    if (entity is Directory) {
      if (name != 'build' && !name.startsWith('.')) _collect(entity, files);
    } else if (entity is File &&
        name.endsWith('.dart') &&
        !_generated.any(name.endsWith)) {
      files[entity.path] = entity;
    }
  }
}

String _display(String path) {
  final String p = path.replaceAll(r'\', '/');
  return p.startsWith('./') ? p.substring(2) : p;
}
