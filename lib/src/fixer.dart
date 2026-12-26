/// One change made by [RtlFixer].
class RtlFix {
  /// Creates a fix record.
  const RtlFix({
    required this.ruleId,
    required this.line,
    required this.column,
    required this.before,
    required this.after,
  });

  /// The id of the radar rule this fix belongs to, e.g. `directional-insets`.
  final String ruleId;

  /// 1-based line of the changed code.
  final int line;

  /// 1-based column of the changed code.
  final int column;

  /// The name that was replaced, e.g. `EdgeInsets.only`.
  final String before;

  /// The new name, e.g. `EdgeInsetsDirectional.only`.
  final String after;

  @override
  String toString() => '$line:$column $before -> $after ($ruleId)';
}

/// Code that looks like an RTL problem but was left alone, because changing it
/// could break the build.
class RtlSkippedFix {
  /// Creates a record of skipped code.
  const RtlSkippedFix({
    required this.ruleId,
    required this.line,
    required this.column,
    required this.code,
  });

  /// The id of the radar rule, e.g. `directional-insets`.
  final String ruleId;

  /// 1-based line of the code.
  final int line;

  /// 1-based column of the code.
  final int column;

  /// The name that was found, e.g. `EdgeInsets.only`.
  final String code;

  @override
  String toString() => '$line:$column $code ($ruleId)';
}

/// What [RtlFixer.fix] returns for one file.
class RtlFixResult {
  /// Creates a result.
  const RtlFixResult({
    required this.source,
    required this.fixes,
    required this.skipped,
  });

  /// The new source code. Equal to the input when [fixes] is empty.
  final String source;

  /// Every change, in source order.
  final List<RtlFix> fixes;

  /// Suspicious code that needs a manual look, in source order.
  final List<RtlSkippedFix> skipped;
}

/// Rewrites left/right Flutter code to its start/end version.
///
/// It only changes code when the result is known to compile: the value must be
/// passed straight to a Flutter widget parameter that accepts the directional
/// type. `Container(padding: EdgeInsets.only(left: 8))` is changed, but
/// `final EdgeInsets p = EdgeInsets.only(left: 8)` is reported in
/// [RtlFixResult.skipped] instead.
///
/// It reads the code without type information, so review the changes and run
/// `flutter analyze` afterwards. A class of your own that has the same name as
/// a Flutter widget is treated as the Flutter one.
class RtlFixer {
  /// Creates a fixer.
  ///
  /// Set [writtenForRtl] when the screens were designed in a right-to-left
  /// language, so that `right` is the start side. By default `left` is.
  /// [rules] limits the fixes to some of [fixableRules].
  const RtlFixer({this.writtenForRtl = false, this.rules = fixableRules});

  /// The rules that can be fixed automatically.
  static const Set<String> fixableRules = <String>{
    'directional-insets',
    'directional-alignment',
    'directional-borders',
    'directional-positioned',
    'text-align',
    'mirrored-icons',
  };

  /// Whether `right` is the start side in the original code.
  final bool writtenForRtl;

  /// The rules to fix.
  final Set<String> rules;

  /// Fixes [source], the text of a Dart file.
  ///
  /// Throws a [FormatException] when the brackets or strings of [source] do
  /// not match up.
  RtlFixResult fix(String source) => _Run(this, source).run();
}

// ---------------------------------------------------------------------------
// Which parameters accept the directional type
// ---------------------------------------------------------------------------

const Set<String> _padding = <String>{'padding'};
const Set<String> _contentPadding = <String>{'contentPadding'};
const Set<String> _paddingAndMargin = <String>{'padding', 'margin'};
const Set<String> _chipPadding = <String>{'padding', 'labelPadding'};

/// Parameters typed `EdgeInsetsGeometry`. Parameters typed `EdgeInsets`, such
/// as `ReorderableListView.padding` or `Dialog.insetPadding`, are left out.
const Map<String, Set<String>> _insetsParams = <String, Set<String>>{
  'Padding': _padding,
  'SliverPadding': _padding,
  'AnimatedPadding': _padding,
  'Container': _paddingAndMargin,
  'AnimatedContainer': _paddingAndMargin,
  'Ink': _padding,
  'ListView': _padding,
  'GridView': _padding,
  'SingleChildScrollView': _padding,
  'Card': <String>{'margin'},
  'ListTile': _contentPadding,
  'CheckboxListTile': _contentPadding,
  'SwitchListTile': _contentPadding,
  'RadioListTile': _contentPadding,
  'ExpansionTile': <String>{'tilePadding', 'childrenPadding'},
  'InputDecoration': _contentPadding,
  'AlertDialog': <String>{'titlePadding', 'contentPadding', 'actionsPadding'},
  'SimpleDialog': <String>{'titlePadding', 'contentPadding'},
  'SnackBar': _paddingAndMargin,
  'DrawerHeader': _paddingAndMargin,
  'IconButton': _padding,
  'TabBar': _chipPadding,
  'Chip': _chipPadding,
  'InputChip': _chipPadding,
  'ActionChip': _chipPadding,
  'FilterChip': _chipPadding,
  'ChoiceChip': _chipPadding,
  'ElevatedButton.styleFrom': _padding,
  'FilledButton.styleFrom': _padding,
  'OutlinedButton.styleFrom': _padding,
  'TextButton.styleFrom': _padding,
};

const Set<String> _alignment = <String>{'alignment'};

/// Parameters typed `AlignmentGeometry`.
const Map<String, Set<String>> _alignmentParams = <String, Set<String>>{
  'Align': _alignment,
  'AnimatedAlign': _alignment,
  'Container': _alignment,
  'AnimatedContainer': _alignment,
  'Stack': _alignment,
  'IndexedStack': _alignment,
  'FittedBox': _alignment,
  'FractionallySizedBox': _alignment,
};

const Set<String> _borderRadius = <String>{'borderRadius'};

/// Parameters typed `BorderRadiusGeometry`. `InkWell` and
/// `OutlineInputBorder` want a plain `BorderRadius`, so they are left out.
const Map<String, Set<String>> _radiusParams = <String, Set<String>>{
  'BoxDecoration': _borderRadius,
  'ClipRRect': _borderRadius,
  'Material': _borderRadius,
  'RoundedRectangleBorder': _borderRadius,
  'ContinuousRectangleBorder': _borderRadius,
  'BeveledRectangleBorder': _borderRadius,
};

const Map<String, Set<String>> _borderParams = <String, Set<String>>{
  'BoxDecoration': <String>{'border'},
};

const Set<String> _textAlign = <String>{'textAlign'};

const Map<String, Set<String>> _textAlignParams = <String, Set<String>>{
  'Text': _textAlign,
  'RichText': _textAlign,
  'SelectableText': _textAlign,
  'TextField': _textAlign,
  'TextFormField': _textAlign,
};

/// The name of each side after the fix, for code written for LTR and for RTL.
const Map<String, (String, String)> _sides = <String, (String, String)>{
  'left': ('start', 'end'),
  'right': ('end', 'start'),
  'topLeft': ('topStart', 'topEnd'),
  'topRight': ('topEnd', 'topStart'),
  'bottomLeft': ('bottomStart', 'bottomEnd'),
  'bottomRight': ('bottomEnd', 'bottomStart'),
  'centerLeft': ('centerStart', 'centerEnd'),
  'centerRight': ('centerEnd', 'centerStart'),
};

final RegExp _keyboardArrow = RegExp(
  r'^keyboard_arrow_(left|right)(_rounded|_outlined|_sharp)?$',
);

// ---------------------------------------------------------------------------
// Tokens
// ---------------------------------------------------------------------------

enum _Kind { name, symbol, literal }

class _Token {
  _Token(this.kind, this.start, this.end, this.text);

  final _Kind kind;
  final int start;
  final int end;
  final String text;

  /// Index of the bracket this token is directly inside, or -1.
  int parent = -1;

  /// For a bracket, the index of its other half.
  int match = -1;

  bool isSymbol(String s) => kind == _Kind.symbol && text == s;
  bool isName(String s) => kind == _Kind.name && text == s;
}

bool _isDigit(int c) => c >= 0x30 && c <= 0x39;

bool _isNameStart(int c) =>
    (c >= 0x41 && c <= 0x5A) ||
    (c >= 0x61 && c <= 0x7A) ||
    c == 0x5F ||
    c == 0x24;

/// Splits Dart source into names, symbols and literals. Comments are dropped,
/// and a string is one token, including any code interpolated in it.
class _Lexer {
  _Lexer(this.source);

  static const List<String> _long = <String>[
    '...?',
    '??=',
    '...',
    '??',
    '?.',
    '..',
    '=>',
    '==',
    '!=',
  ];

  final String source;

  /// Lines (0-based offsets into the text) holding an ignore comment.
  final List<int> ignoreOffsets = <int>[];

  bool ignoreFile = false;

  List<_Token> tokens() {
    final List<_Token> result = <_Token>[];
    int i = 0;
    while (i < source.length) {
      final int c = source.codeUnitAt(i);
      if (c <= 0x20 || c == 0xFEFF) {
        i++;
      } else if (source.startsWith('//', i) || source.startsWith('/*', i)) {
        final int end = _skipComment(i);
        final String comment = source.substring(i, end);
        if (comment.contains('rtl_radar: ignore_file')) {
          ignoreFile = true;
        } else if (comment.contains('rtl_radar: ignore')) {
          ignoreOffsets.add(i);
        }
        i = end;
      } else if (_stringStart(i)) {
        final int end = _skipString(i);
        result.add(_Token(_Kind.literal, i, end, source.substring(i, end)));
        i = end;
      } else if (_isNameStart(c)) {
        int end = i + 1;
        while (end < source.length &&
            (_isNameStart(source.codeUnitAt(end)) ||
                _isDigit(source.codeUnitAt(end)))) {
          end++;
        }
        result.add(_Token(_Kind.name, i, end, source.substring(i, end)));
        i = end;
      } else if (_isDigit(c)) {
        int end = i + 1;
        while (end < source.length) {
          final int d = source.codeUnitAt(end);
          final bool decimalPoint =
              d == 0x2E &&
              end + 1 < source.length &&
              _isDigit(source.codeUnitAt(end + 1));
          if (!_isDigit(d) && !_isNameStart(d) && !decimalPoint) break;
          end++;
        }
        result.add(_Token(_Kind.literal, i, end, source.substring(i, end)));
        i = end;
      } else {
        final String symbol = _long.firstWhere(
          (String s) => source.startsWith(s, i),
          orElse: () => source[i],
        );
        result.add(_Token(_Kind.symbol, i, i + symbol.length, symbol));
        i += symbol.length;
      }
    }
    return result;
  }

  int _skipComment(int i) {
    if (source.startsWith('//', i)) {
      final int end = source.indexOf('\n', i);
      return end == -1 ? source.length : end;
    }
    // Block comments nest in Dart.
    int depth = 0;
    while (i < source.length) {
      if (source.startsWith('/*', i)) {
        depth++;
        i += 2;
      } else if (source.startsWith('*/', i)) {
        depth--;
        i += 2;
        if (depth == 0) return i;
      } else {
        i++;
      }
    }
    throw FormatException('Unterminated comment', source, i);
  }

  bool _isQuote(int i) =>
      i < source.length && (source[i] == "'" || source[i] == '"');

  bool _stringStart(int i) =>
      _isQuote(i) || (source[i] == 'r' && _isQuote(i + 1));

  int _skipString(int i) {
    final int start = i;
    final bool raw = source[i] == 'r';
    if (raw) i++;
    final String triple = source[i] * 3;
    final String quote = source.startsWith(triple, i) ? triple : source[i];
    i += quote.length;
    while (i < source.length) {
      if (source.startsWith(quote, i)) return i + quote.length;
      if (!raw && source[i] == r'\') {
        i += 2;
      } else if (!raw && source.startsWith(r'${', i)) {
        i = _skipInterpolation(i + 2);
      } else {
        i++;
      }
    }
    throw FormatException('Unterminated string', source, start);
  }

  int _skipInterpolation(int i) {
    int depth = 1;
    while (i < source.length) {
      if (_stringStart(i)) {
        i = _skipString(i);
        continue;
      }
      if (source.startsWith('/*', i) || source.startsWith('//', i)) {
        i = _skipComment(i);
        continue;
      }
      if (source[i] == '{') depth++;
      if (source[i] == '}') depth--;
      i++;
      if (depth == 0) return i;
    }
    throw FormatException('Unterminated interpolation', source, i);
  }
}

// ---------------------------------------------------------------------------
// The fixer
// ---------------------------------------------------------------------------

typedef _Edit = ({int start, int end, String text});

/// One argument of a call: tokens from [first] to [last], both included.
typedef _Arg = ({String? label, int labelIndex, int first, int last});

class _Run {
  _Run(this.options, this.source);

  final RtlFixer options;
  final String source;

  late final List<_Token> t;
  late final List<int> lineStarts;
  final Set<int> ignoredLines = <int>{};
  final List<_Edit> edits = <_Edit>[];
  final List<RtlFix> fixes = <RtlFix>[];
  final List<RtlSkippedFix> skipped = <RtlSkippedFix>[];

  RtlFixResult run() {
    final _Lexer lexer = _Lexer(source);
    t = lexer.tokens();
    if (lexer.ignoreFile) return _result(source);
    lineStarts = <int>[0];
    for (int i = source.indexOf('\n'); i != -1; i = source.indexOf('\n', i)) {
      lineStarts.add(++i);
    }
    for (final int offset in lexer.ignoreOffsets) {
      final int line = _line(offset);
      ignoredLines.add(line);
      // A comment on a line of its own covers the next line.
      final String before = source.substring(lineStarts[line - 1], offset);
      if (before.trim().isEmpty) ignoredLines.add(line + 1);
    }
    _matchBrackets();
    for (int i = 0; i < t.length; i++) {
      if (t[i].kind != _Kind.name && !_isShorthand(i)) continue;
      if (_isIgnored(i)) continue;
      if (t[i].kind != _Kind.name) {
        _shorthandCall(i);
        continue;
      }
      switch (t[i].text) {
        case 'EdgeInsets':
          _insets(i);
        case 'Alignment':
          _align(i);
        case 'BorderRadius':
          _radius(i);
        case 'Border':
          _border(i);
        case 'Positioned' || 'AnimatedPositioned':
          _positioned(i);
        case 'TextAlign':
          _text(i);
        case 'Icons':
          _icon(i);
      }
    }
    return _result(_apply());
  }

  RtlFixResult _result(String text) =>
      RtlFixResult(source: text, fixes: fixes, skipped: skipped);

  String _apply() {
    edits.sort((_Edit a, _Edit b) => a.start.compareTo(b.start));
    final StringBuffer out = StringBuffer();
    int at = 0;
    for (final _Edit e in edits) {
      out
        ..write(source.substring(at, e.start))
        ..write(e.text);
      at = e.end;
    }
    out.write(source.substring(at));
    return out.toString();
  }

  // Structure -----------------------------------------------------------------

  void _matchBrackets() {
    const Map<String, String> pairs = <String, String>{
      ')': '(',
      ']': '[',
      '}': '{',
    };
    final List<int> open = <int>[];
    for (int i = 0; i < t.length; i++) {
      final _Token token = t[i];
      if (token.kind == _Kind.symbol && pairs.containsKey(token.text)) {
        if (open.isEmpty || t[open.last].text != pairs[token.text]) {
          throw FormatException(
            'Unexpected ${token.text}',
            source,
            token.start,
          );
        }
        final int start = open.removeLast();
        token.match = start;
        t[start].match = i;
      }
      token.parent = open.isEmpty ? -1 : open.last;
      if (token.kind == _Kind.symbol && pairs.containsValue(token.text)) {
        open.add(i);
      }
    }
    if (open.isNotEmpty) {
      throw FormatException(
        'Unclosed ${t[open.last].text}',
        source,
        t[open.last].start,
      );
    }
  }

  bool _symbolAt(int i, String s) => i >= 0 && i < t.length && t[i].isSymbol(s);

  bool _nameAt(int i) => i >= 0 && i < t.length && t[i].kind == _Kind.name;

  /// Whether token [i] is the dot of a shorthand such as `.only(left: 8)` or
  /// `.left`, whose type comes from the parameter it is passed to. A dot after
  /// a name, a `)` or a string is a member access, and is left alone.
  bool _isShorthand(int i) {
    if (!_symbolAt(i, '.') || !_nameAt(i + 1)) return false;
    if (i == 0) return true;
    final _Token before = t[i - 1];
    if (before.kind == _Kind.name) {
      return before.text == 'const' || before.text == 'return';
    }
    return before.kind == _Kind.symbol &&
        const <String>{
          ':',
          '(',
          ',',
          '?',
          '??',
          '=>',
          '=',
          '[',
        }.contains(before.text);
  }

  /// The member name of a call or constant headed by token [head]: the name
  /// after `EdgeInsets.`, or the name after a shorthand dot. Returns -1 when
  /// there is none.
  int _member(int head) {
    if (t[head].kind == _Kind.name) {
      return _symbolAt(head + 1, '.') && _nameAt(head + 2) ? head + 2 : -1;
    }
    return _isShorthand(head) ? head + 1 : -1;
  }

  /// Replaces the type name of the expression headed by [head]. A shorthand
  /// dot is replaced with the full name and its dot.
  void _head(int head, String name) =>
      _replace(head, t[head].kind == _Kind.name ? name : '$name.');

  /// The name shown in a fix report: `EdgeInsets.only`, or `.only` for a
  /// shorthand.
  String _shown(int head, String type, String member) =>
      t[head].kind == _Kind.name ? '$type.$member' : '.$member';

  /// Fixes a shorthand that is not a plain name: `.only(left: 8)`, `.left`.
  void _shorthandCall(int i) {
    final String member = t[i + 1].text;
    if (member == 'only' || member == 'fromLTRB') {
      _insets(i);
    } else if (member == 'left' || member == 'right') {
      _text(i);
    } else if (_sides.containsKey(member)) {
      _align(i);
    }
  }

  /// What is called at the opening parenthesis [open]: `Padding`,
  /// `ListView.builder`, or null. An import prefix is dropped.
  String? _callee(int open) {
    if (!_symbolAt(open, '(') || !_nameAt(open - 1)) return null;
    final String last = t[open - 1].text;
    if (_isClassName(last)) return last;
    if (_symbolAt(open - 2, '.') && _nameAt(open - 3)) {
      final String type = t[open - 3].text;
      if (_isClassName(type)) return '$type.$last';
    }
    return null;
  }

  static bool _isClassName(String s) =>
      s.codeUnitAt(0) >= 0x41 && s.codeUnitAt(0) <= 0x5A;

  List<_Arg> _args(int open) {
    final List<_Arg> result = <_Arg>[];
    final int close = t[open].match;
    int first = open + 1;
    for (int i = open + 1; i <= close; i++) {
      final bool ends =
          i == close || (t[i].isSymbol(',') && t[i].parent == open);
      if (!ends) continue;
      if (i > first) {
        final bool labelled = _nameAt(first) && _symbolAt(first + 1, ':');
        result.add((
          label: labelled ? t[first].text : null,
          labelIndex: first,
          first: labelled ? first + 2 : first,
          last: i - 1,
        ));
      }
      first = i + 1;
    }
    return result;
  }

  String? _argText(List<_Arg> args, String label) {
    for (final _Arg a in args) {
      if (a.label == label) return _textOf(a);
    }
    return null;
  }

  String _textOf(_Arg a) =>
      a.last < a.first ? '' : source.substring(t[a.first].start, t[a.last].end);

  /// Whether the expression from token [first] to [last] is passed straight to
  /// a parameter listed in [params], possibly through `a ? b : c` or `??`.
  bool _isPassedTo(int first, int last, Map<String, Set<String>> params) {
    final (String, String)? target = _target(first, last);
    if (target == null) return false;
    final (String callee, String label) = target;
    final Set<String>? labels =
        params[callee] ??
        (callee.endsWith('.styleFrom') ? null : params[callee.split('.')[0]]);
    return labels != null && labels.contains(label);
  }

  /// The callee and parameter that receive the expression, or null.
  (String, String)? _target(int first, int last) {
    first = _expressionStart(first);
    if (!_symbolAt(last + 1, ',') &&
        !_symbolAt(last + 1, ')') &&
        !_symbolAt(last + 1, ':')) {
      return null;
    }
    final int open = t[first].parent;
    if (open == -1) return null;
    final String? callee = _callee(open);
    if (callee == null) return null;
    int start = first;
    while (start - 1 > open &&
        !(t[start - 1].isSymbol(',') && t[start - 1].parent == open)) {
      start--;
    }
    final bool labelled = _nameAt(start) && _symbolAt(start + 1, ':');
    final int valueStart = labelled ? start + 2 : start;
    if (first != valueStart &&
        !_symbolAt(first - 1, '?') &&
        !_symbolAt(first - 1, ':') &&
        !_symbolAt(first - 1, '??')) {
      return null;
    }
    return (callee, labelled ? t[start].text : '');
  }

  /// Moves back over an import prefix and `const`.
  int _expressionStart(int i) {
    if (_symbolAt(i - 1, '.') && _nameAt(i - 2)) i -= 2;
    if (_nameAt(i - 1) &&
        (t[i - 1].text == 'const' || t[i - 1].text == 'new')) {
      i--;
    }
    return i;
  }

  bool _isIgnored(int i) {
    if (ignoredLines.contains(_line(t[i].start))) return true;
    // A fixed Directionality or an RtlIgnore around the code means that the
    // physical side is intended.
    for (int p = t[i].parent; p != -1; p = t[p].parent) {
      final String? callee = _callee(p);
      if (callee == 'RtlIgnore' || callee == 'Directionality') return true;
    }
    return false;
  }

  // Edits ---------------------------------------------------------------------

  /// The line of [offset], 1-based.
  int _line(int offset) {
    int low = 0;
    int high = lineStarts.length - 1;
    while (low < high) {
      final int middle = (low + high + 1) ~/ 2;
      if (lineStarts[middle] <= offset) {
        low = middle;
      } else {
        high = middle - 1;
      }
    }
    return low + 1;
  }

  String _side(String physical) {
    final (String ltr, String rtl) = _sides[physical]!;
    return options.writtenForRtl ? rtl : ltr;
  }

  void _replace(int token, String text) {
    edits.add((start: t[token].start, end: t[token].end, text: text));
  }

  void _addFix(String rule, int token, String before, String after) {
    final int line = _line(t[token].start);
    fixes.add(
      RtlFix(
        ruleId: rule,
        line: line,
        column: t[token].start - lineStarts[line - 1] + 1,
        before: before,
        after: after,
      ),
    );
  }

  void _skip(String rule, int token, String code) {
    final int line = _line(t[token].start);
    skipped.add(
      RtlSkippedFix(
        ruleId: rule,
        line: line,
        column: t[token].start - lineStarts[line - 1] + 1,
        code: code,
      ),
    );
  }

  void _renameSides(List<_Arg> args) {
    for (final _Arg a in args) {
      if (_sides.containsKey(a.label)) {
        _replace(a.labelIndex, _side(a.label!));
      }
    }
  }

  // Rules ---------------------------------------------------------------------

  void _insets(int i) {
    const String rule = 'directional-insets';
    if (!options.rules.contains(rule)) return;
    final int m = _member(i);
    if (m == -1 || !_symbolAt(m + 1, '(')) return;
    final String member = t[m].text;
    final List<_Arg> args = _args(m + 1);
    if (member == 'only') {
      if (_argText(args, 'left') == _argText(args, 'right')) return;
    } else if (member == 'fromLTRB') {
      if (args.length != 4 || _textOf(args[0]) == _textOf(args[2])) return;
    } else {
      return;
    }
    final String shown = _shown(i, 'EdgeInsets', member);
    if (!_isPassedTo(i, t[m + 1].match, _insetsParams)) {
      _skip(rule, i, shown);
      return;
    }
    // The shorthand `.only(start: 8)` does not compile, so the full name is
    // always written.
    _head(i, 'EdgeInsetsDirectional');
    if (member == 'only') {
      _renameSides(args);
      _addFix(rule, i, shown, 'EdgeInsetsDirectional.only');
      return;
    }
    _replace(m, 'fromSTEB');
    if (options.writtenForRtl) {
      final _Arg left = args[0];
      final _Arg right = args[2];
      edits
        ..add((
          start: t[left.first].start,
          end: t[left.last].end,
          text: _textOf(right),
        ))
        ..add((
          start: t[right.first].start,
          end: t[right.last].end,
          text: _textOf(left),
        ));
    }
    _addFix(rule, i, shown, 'EdgeInsetsDirectional.fromSTEB');
  }

  void _align(int i) {
    const String rule = 'directional-alignment';
    if (!options.rules.contains(rule)) return;
    final int m = _member(i);
    if (m == -1) return;
    final String member = t[m].text;
    if (!_sides.containsKey(member)) return;
    if (!_isPassedTo(i, m, _alignmentParams)) return;
    _head(i, 'AlignmentDirectional');
    _replace(m, _side(member));
    _addFix(
      rule,
      i,
      _shown(i, 'Alignment', member),
      'AlignmentDirectional.${_side(member)}',
    );
  }

  void _radius(int i) {
    const String rule = 'directional-borders';
    if (!options.rules.contains(rule)) return;
    if (!_symbolAt(i + 1, '.') || !_nameAt(i + 2) || !_symbolAt(i + 3, '(')) {
      return;
    }
    final String member = t[i + 2].text;
    final List<_Arg> args = _args(i + 3);
    if (member == 'only') {
      if (_argText(args, 'topLeft') == _argText(args, 'topRight') &&
          _argText(args, 'bottomLeft') == _argText(args, 'bottomRight')) {
        return;
      }
    } else if (member == 'horizontal') {
      if (_argText(args, 'left') == _argText(args, 'right')) return;
    } else {
      return;
    }
    if (!_isPassedTo(i, t[i + 3].match, _radiusParams)) {
      _skip(rule, i, 'BorderRadius.$member');
      return;
    }
    _replace(i, 'BorderRadiusDirectional');
    _renameSides(args);
    _addFix(rule, i, 'BorderRadius.$member', 'BorderRadiusDirectional.$member');
  }

  void _border(int i) {
    const String rule = 'directional-borders';
    if (!options.rules.contains(rule) || !_symbolAt(i + 1, '(')) return;
    final List<_Arg> args = _args(i + 1);
    if (_argText(args, 'left') == _argText(args, 'right')) return;
    if (!_isPassedTo(i, t[i + 1].match, _borderParams)) return;
    _replace(i, 'BorderDirectional');
    _renameSides(args);
    _addFix(rule, i, 'Border', 'BorderDirectional');
  }

  void _positioned(int i) {
    const String rule = 'directional-positioned';
    if (!options.rules.contains(rule) || !_symbolAt(i + 1, '(')) return;
    // `child` is required, so without it this is a pattern or a declaration.
    final List<_Arg> args = _args(i + 1);
    if (_argText(args, 'child') == null) return;
    if (_argText(args, 'left') == _argText(args, 'right')) return;
    final String name = t[i].text;
    if (_mustStay(_expressionStart(i), name)) {
      _skip(rule, i, name);
      return;
    }
    _replace(i, '${name}Directional');
    _renameSides(args);
    _addFix(rule, i, name, '${name}Directional');
  }

  /// Whether the widget [name] starting at token [first] is stored in a
  /// variable, or returned in a file that also uses [name] as a type.
  bool _mustStay(int first, String name) {
    if (_symbolAt(first - 1, '=')) return true;
    final bool returned =
        _symbolAt(first - 1, '=>') ||
        (_nameAt(first - 1) && t[first - 1].text == 'return');
    if (!returned) return false;
    for (int i = 0; i < t.length; i++) {
      if (!t[i].isName(name)) continue;
      final bool declared =
          _nameAt(i - 1) &&
          (t[i - 1].text == 'factory' || t[i - 1].text == 'class');
      if (declared || _nameAt(i + 1) || _symbolAt(i + 1, '?')) return true;
      if (_symbolAt(i + 1, '>')) return true;
    }
    return false;
  }

  void _text(int i) {
    const String rule = 'text-align';
    if (!options.rules.contains(rule)) return;
    final int m = _member(i);
    if (m == -1) return;
    final String member = t[m].text;
    if (member != 'left' && member != 'right') return;
    if (!_isPassedTo(i, m, _textAlignParams)) return;
    // With its own direction, the text already has a fixed start side.
    final int open = t[_expressionStart(i)].parent;
    if (_argText(_args(open), 'textDirection') != null) return;
    _replace(m, _side(member));
    _addFix(
      rule,
      i,
      _shown(i, 'TextAlign', member),
      _shown(i, 'TextAlign', _side(member)),
    );
  }

  void _icon(int i) {
    const String rule = 'mirrored-icons';
    if (!options.rules.contains(rule)) return;
    if (!_symbolAt(i + 1, '.') || !_nameAt(i + 2)) return;
    final RegExpMatch? m = _keyboardArrow.firstMatch(t[i + 2].text);
    if (m == null || _target(i, i + 2) != ('Icon', '')) return;
    // chevron_right points to the end side: right in LTR, left in RTL.
    final bool pointsToEnd = (m[1] == 'right') != options.writtenForRtl;
    final String icon =
        'chevron_${pointsToEnd ? 'right' : 'left'}${m[2] ?? ''}';
    _replace(i + 2, icon);
    _addFix(rule, i, 'Icons.${t[i + 2].text}', 'Icons.$icon');
  }
}
