// Pure-Dart bidirectional text analysis. No Flutter imports on purpose, so
// this file can be unit-tested and reused outside of widgets.

/// Simplified Unicode bidi classes used by the analyzer.
enum _C {
  /// Strong left-to-right (Latin, Cyrillic, ...).
  l,

  /// Strong right-to-left (Persian, Arabic, Hebrew, ...).
  r,

  /// European number (0-9 and Persian digits ۰-۹).
  en,

  /// Arabic number (Arabic-Indic digits ٠-٩).
  an,

  /// European separator (+ -).
  es,

  /// European terminator (% $ # ° ٪ ...).
  et,

  /// Common separator (. , : / ، ...).
  cs,

  /// Whitespace.
  ws,

  /// Other neutral (brackets, quotes, symbols, ...).
  on,

  /// Non-spacing mark (diacritics) – takes the class of what precedes it.
  nsm,

  /// Zero-width joiners / non-joiners – ignored.
  bn,

  /// An explicit bidi control (LRM, RLM, LRI, PDI, ...).
  control,
}

final RegExp _letter = RegExp(r'\p{L}|\p{Nd}', unicode: true);
final RegExp _mark = RegExp(r'\p{M}', unicode: true);

_C _classify(int c) {
  // Explicit controls: ALM, LRM, RLM, LRE..RLO, LRI..PDI.
  if (c == 0x061C || c == 0x200E || c == 0x200F) return _C.control;
  if (c >= 0x202A && c <= 0x202E) return _C.control;
  if (c >= 0x2066 && c <= 0x2069) return _C.control;
  if (c == 0x200C || c == 0x200D || c == 0xFEFF) return _C.bn;

  if (c >= 0x30 && c <= 0x39) return _C.en;
  if (c >= 0x06F0 && c <= 0x06F9) return _C.en; // Persian digits are EN.
  if (c >= 0xFF10 && c <= 0xFF19) return _C.en;
  if (c >= 0x0660 && c <= 0x0669) return _C.an;
  if (c == 0x066B || c == 0x066C) return _C.an;

  if (c == 0x2B || c == 0x2D || c == 0x2212) return _C.es; // + - −
  if (c == 0x23 || c == 0x24 || c == 0x25 || c == 0xB0 || c == 0x066A) {
    return _C.et; // # $ % ° ٪
  }
  if (c >= 0x20A0 && c <= 0x20CF) return _C.et; // currency symbols
  if (c == 0x2C || c == 0x2E || c == 0x2F || c == 0x3A || c == 0x060C) {
    return _C.cs; // , . / : ،
  }
  if (c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0D || c == 0xA0) {
    return _C.ws;
  }
  if ((c >= 0x2000 && c <= 0x200A) || c == 0x3000 || c == 0x202F) return _C.ws;

  // Right-to-left blocks.
  if (c >= 0x0590 && c <= 0x08FF) {
    // Hebrew and Arabic combining marks.
    if ((c >= 0x0591 && c <= 0x05BD) ||
        (c >= 0x064B && c <= 0x065F) ||
        c == 0x0670 ||
        (c >= 0x06D6 && c <= 0x06ED)) {
      return _C.nsm;
    }
    return _C.r;
  }
  if (c >= 0xFB1D && c <= 0xFDFF) return _C.r;
  if (c >= 0xFE70 && c <= 0xFEFE) return _C.r;
  if (c >= 0x10800 && c <= 0x10FFF) return _C.r;
  if (c >= 0x1E800 && c <= 0x1EFFF) return _C.r;

  final String s = String.fromCharCode(c);
  if (_mark.hasMatch(s)) return _C.nsm;
  if (_letter.hasMatch(s)) return _C.l;
  return _C.on;
}

/// The kind of problem [BidiAnalyzer] found.
enum BidiIssueKind {
  /// The whole text runs in the opposite direction of its paragraph and starts
  /// or ends with punctuation, a sign or a number, which will be displayed on
  /// the wrong side. Example: `Hello!` inside an RTL layout shows as `!Hello`.
  foreignDirectionEdges,

  /// Text made only of numbers and symbols inside an RTL paragraph, whose
  /// groups will be displayed in reverse order. Example: `+98 912 123 4567`
  /// shows as `4567 123 912 98+`.
  reorderedNumbers,

  /// Punctuation or symbols attached to an embedded word of the other
  /// direction get detached from it. Example: `C++` or `.NET` inside a Persian
  /// sentence shows as `++C` or `NET.`.
  detachedSymbols,
}

/// One bidi problem inside a string.
class BidiIssue {
  /// Creates a bidi issue.
  const BidiIssue({
    required this.kind,
    required this.start,
    required this.end,
    required this.snippet,
  });

  /// What went wrong.
  final BidiIssueKind kind;

  /// UTF-16 offset where the affected range starts (inclusive).
  final int start;

  /// UTF-16 offset where the affected range ends (exclusive).
  final int end;

  /// The affected text.
  final String snippet;

  /// A short, human readable explanation.
  String get message {
    switch (kind) {
      case BidiIssueKind.foreignDirectionEdges:
        return '"$snippet" runs against the paragraph direction; the '
            'punctuation or number at its edge will jump to the wrong side.';
      case BidiIssueKind.reorderedNumbers:
        return '"$snippet" has only numbers and symbols; in a right-to-left '
            'paragraph its groups or signs are displayed in reverse order.';
      case BidiIssueKind.detachedSymbols:
        return 'The symbols in "$snippet" will be detached from the word and '
            'shown on the wrong side of it.';
    }
  }

  @override
  String toString() => 'BidiIssue(${kind.name}, $start-$end, "$snippet")';
}

class _Unit {
  _Unit(this.start, this.end, this.cls);
  final int start; // UTF-16 offsets
  final int end;
  _C cls;
}

/// Finds bidirectional text problems in strings.
///
/// The analysis is a pragmatic subset of the Unicode Bidirectional Algorithm
/// aimed at the bugs that actually show up in apps: misplaced punctuation,
/// reversed phone numbers and detached symbols such as `C++`.
abstract final class BidiAnalyzer {
  /// Analyzes [text] as it would be laid out in a paragraph whose base
  /// direction is right-to-left when [rtl] is true, left-to-right otherwise.
  ///
  /// Returns an empty list when the text is fine, or when it already contains
  /// explicit bidi controls (the author is assumed to have handled it).
  static List<BidiIssue> analyze(String text, {required bool rtl}) {
    if (text.trim().isEmpty) return const <BidiIssue>[];

    final List<_Unit> units = <_Unit>[];
    int offset = 0;
    for (final int rune in text.runes) {
      final int len = rune > 0xFFFF ? 2 : 1;
      _C cls = _classify(rune);
      if (cls == _C.control) return const <BidiIssue>[];
      if (cls == _C.nsm) {
        cls = units.isEmpty ? _C.on : units.last.cls;
      }
      if (cls != _C.bn) units.add(_Unit(offset, offset + len, cls));
      offset += len;
    }

    final _C base = rtl ? _C.r : _C.l;
    final _C opposite = rtl ? _C.l : _C.r;

    // W7: a European number whose previous strong character is L becomes L.
    _C lastStrong = base;
    for (final _Unit u in units) {
      if (u.cls == _C.l || u.cls == _C.r) {
        lastStrong = u.cls;
      } else if (u.cls == _C.en && lastStrong == _C.l) {
        u.cls = _C.l;
      }
    }

    final bool hasBase = units.any((_Unit u) => u.cls == base);
    final bool hasOpposite = units.any((_Unit u) => u.cls == opposite);

    if (!hasBase && hasOpposite) {
      return _foreignEdges(text, units, opposite);
    }
    if (!hasBase && !hasOpposite) {
      return rtl ? _numbers(text, units) : const <BidiIssue>[];
    }
    if (hasBase && hasOpposite) {
      return _detached(text, units, base, opposite);
    }
    return const <BidiIssue>[];
  }

  static List<BidiIssue> _foreignEdges(
    String text,
    List<_Unit> units,
    _C opposite,
  ) {
    final List<_Unit> trimmed = _trim(units);
    if (trimmed.isEmpty) return const <BidiIssue>[];
    final bool badStart = trimmed.first.cls != opposite;
    final bool badEnd = trimmed.last.cls != opposite;
    if (!badStart && !badEnd) return const <BidiIssue>[];
    final int start = trimmed.first.start;
    final int end = trimmed.last.end;
    return <BidiIssue>[
      BidiIssue(
        kind: BidiIssueKind.foreignDirectionEdges,
        start: start,
        end: end,
        snippet: text.substring(start, end),
      ),
    ];
  }

  static List<BidiIssue> _numbers(String text, List<_Unit> units) {
    final List<_Unit> t = _trim(units);
    if (!t.any((_Unit u) => u.cls == _C.en || u.cls == _C.an)) {
      return const <BidiIssue>[];
    }
    // W4: one ES/CS between two EN becomes EN; one CS between two AN, AN.
    for (int i = 1; i < t.length - 1; i++) {
      final _C prev = t[i - 1].cls;
      final _C next = t[i + 1].cls;
      final _C c = t[i].cls;
      if ((c == _C.es || c == _C.cs) && prev == _C.en && next == _C.en) {
        t[i].cls = _C.en;
      } else if (c == _C.cs && prev == _C.an && next == _C.an) {
        t[i].cls = _C.an;
      }
    }
    // W5: a sequence of ET next to EN becomes EN.
    for (int i = 0; i < t.length; i++) {
      if (t[i].cls != _C.et) continue;
      int j = i;
      while (j < t.length && t[j].cls == _C.et) {
        j++;
      }
      final bool touchesEn =
          (i > 0 && t[i - 1].cls == _C.en) ||
          (j < t.length && t[j].cls == _C.en);
      if (touchesEn) {
        for (int k = i; k < j; k++) {
          t[k].cls = _C.en;
        }
      }
      i = j - 1;
    }
    // Anything still neutral next to a number gets the RTL direction and
    // breaks the visual order.
    final bool broken = t.any((_Unit u) => u.cls != _C.en && u.cls != _C.an);
    if (!broken) return const <BidiIssue>[];
    final int start = t.first.start;
    final int end = t.last.end;
    return <BidiIssue>[
      BidiIssue(
        kind: BidiIssueKind.reorderedNumbers,
        start: start,
        end: end,
        snippet: text.substring(start, end),
      ),
    ];
  }

  static const String _openers = '([{<«"\'“‘';
  static const String _closers = ')]}>»"\'”’';
  static const String _sentenceEnd = '.,!?:;،؛؟…';

  static List<BidiIssue> _detached(
    String text,
    List<_Unit> units,
    _C base,
    _C opposite,
  ) {
    final List<BidiIssue> issues = <BidiIssue>[];
    int i = 0;
    while (i < units.length) {
      if (units[i].cls != opposite) {
        i++;
        continue;
      }
      // Extend the run over everything up to the last opposite-strong
      // character before the next base-strong character.
      final int runStart = i;
      int runEnd = i;
      int j = i + 1;
      while (j < units.length && units[j].cls != base) {
        if (units[j].cls == opposite) runEnd = j;
        j++;
      }

      // Neutrals glued directly to the run (no whitespace in between).
      int lead = runStart;
      while (lead > 0 && _isGlue(units[lead - 1].cls)) {
        lead--;
      }
      int trail = runEnd;
      while (trail < units.length - 1 && _isGlue(units[trail + 1].cls)) {
        trail++;
      }

      final String leading = text.substring(
        units[lead].start,
        units[runStart].start,
      );
      final String trailing = text.substring(
        units[runEnd].end,
        units[trail].end,
      );

      final bool bracketed =
          leading.isNotEmpty &&
          trailing.isNotEmpty &&
          _all(leading, _openers) &&
          _all(trailing, _closers + _sentenceEnd);
      final bool leadingBad = leading.isNotEmpty && !_all(leading, _openers);
      final bool trailingBad =
          trailing.isNotEmpty && !_all(trailing, _closers + _sentenceEnd);

      if (!bracketed && (leadingBad || trailingBad)) {
        final int start = units[lead].start;
        final int end = units[trail].end;
        issues.add(
          BidiIssue(
            kind: BidiIssueKind.detachedSymbols,
            start: start,
            end: end,
            snippet: text.substring(start, end),
          ),
        );
      }
      i = j;
    }
    return issues;
  }

  static bool _isGlue(_C c) =>
      c == _C.on || c == _C.es || c == _C.et || c == _C.cs;

  static bool _all(String s, String allowed) {
    for (final int rune in s.runes) {
      if (!allowed.contains(String.fromCharCode(rune))) return false;
    }
    return true;
  }

  static List<_Unit> _trim(List<_Unit> units) {
    int a = 0;
    int b = units.length;
    while (a < b && units[a].cls == _C.ws) {
      a++;
    }
    while (b > a && units[b - 1].cls == _C.ws) {
      b--;
    }
    return units.sublist(a, b);
  }
}

/// Helpers to fix bidi problems with Unicode isolates.
///
/// Flutter's text engine fully supports the Unicode isolate controls, which
/// keep an embedded piece of text together without affecting its
/// surroundings.
abstract final class BidiFix {
  /// LEFT-TO-RIGHT ISOLATE.
  static const String lri = '\u2066';

  /// RIGHT-TO-LEFT ISOLATE.
  static const String rli = '\u2067';

  /// FIRST STRONG ISOLATE.
  static const String fsi = '\u2068';

  /// POP DIRECTIONAL ISOLATE – closes [lri], [rli] or [fsi].
  static const String pdi = '\u2069';

  /// LEFT-TO-RIGHT MARK.
  static const String lrm = '\u200E';

  /// RIGHT-TO-LEFT MARK.
  static const String rlm = '\u200F';

  /// Wraps [text] so it is always laid out left-to-right, e.g. a phone
  /// number, an IBAN or an English product name inside Persian text.
  static String ltr(String text) => '$lri$text$pdi';

  /// Wraps [text] so it is always laid out right-to-left.
  static String rtl(String text) => '$rli$text$pdi';

  /// Wraps [text] so its direction follows its own first strong character.
  /// Handy for user-generated content of unknown language.
  static String auto(String text) => '$fsi$text$pdi';

  /// Returns [text] with every problem [BidiAnalyzer] finds wrapped in an
  /// isolate of the right direction. Returns [text] unchanged when nothing
  /// is wrong.
  static String fix(String text, {required bool rtl}) {
    final List<BidiIssue> issues = BidiAnalyzer.analyze(text, rtl: rtl);
    if (issues.isEmpty) return text;
    final StringBuffer out = StringBuffer();
    int cursor = 0;
    for (final BidiIssue issue in issues) {
      out.write(text.substring(cursor, issue.start));
      final String open = switch (issue.kind) {
        BidiIssueKind.reorderedNumbers => lri,
        _ => rtl ? lri : rli,
      };
      out
        ..write(open)
        ..write(issue.snippet)
        ..write(pdi);
      cursor = issue.end;
    }
    out.write(text.substring(cursor));
    return out.toString();
  }
}
