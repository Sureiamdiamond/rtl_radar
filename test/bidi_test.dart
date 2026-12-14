import 'package:flutter_test/flutter_test.dart';
import 'package:rtl_radar/rtl_radar.dart';

List<BidiIssueKind> kinds(String text, {bool rtl = true}) =>
    BidiAnalyzer.analyze(text, rtl: rtl).map((BidiIssue i) => i.kind).toList();

void main() {
  const BidiIssueKind edges = BidiIssueKind.foreignDirectionEdges;
  const BidiIssueKind numbers = BidiIssueKind.reorderedNumbers;
  const BidiIssueKind detached = BidiIssueKind.detachedSymbols;

  group('RTL paragraph', () {
    test('LTR text with punctuation at the edge', () {
      expect(kinds('Hello!'), <BidiIssueKind>[edges]);
      expect(kinds('50% off'), <BidiIssueKind>[edges]);
      expect(kinds('Hello'), isEmpty);
    });

    test('numbers that get reordered', () {
      expect(kinds('+98 912 123 4567'), <BidiIssueKind>[numbers]);
      expect(kinds('۰۹۱۲ ۱۲۳ ۴۵۶۷'), <BidiIssueKind>[numbers]);
      expect(kinds('-5'), <BidiIssueKind>[numbers]);
    });

    test('numbers that are fine', () {
      expect(kinds('1402/05/12'), isEmpty);
      expect(kinds('10:30'), isEmpty);
      expect(kinds('50%'), isEmpty);
      expect(kinds('12'), isEmpty);
    });

    test('symbols detached from an embedded LTR word', () {
      expect(kinds('زبان C++ عالی است'), <BidiIssueKind>[detached]);
      expect(kinds('من با .NET کار می‌کنم'), <BidiIssueKind>[detached]);
      expect(kinds('هشتگ #flutter را ببین'), <BidiIssueKind>[detached]);
    });

    test('mixed text that is fine', () {
      expect(kinds('من عاشق Flutter هستم.'), isEmpty);
      expect(kinds('نسخه (Flutter 3.24) منتشر شد'), isEmpty);
      expect(kinds('ایمیل test@x.com است'), isEmpty);
      expect(kinds('سلام دنیا'), isEmpty);
    });

    test('text that already has isolates is trusted', () {
      expect(kinds(BidiFix.ltr('+98 912')), isEmpty);
    });
  });

  group('LTR paragraph', () {
    test('RTL text with punctuation at the edge', () {
      expect(kinds('سلام!', rtl: false), <BidiIssueKind>[edges]);
      expect(kinds('سلام', rtl: false), isEmpty);
      expect(kinds('Hello سلام world', rtl: false), isEmpty);
    });
  });

  group('BidiFix', () {
    test('fix wraps only the broken part', () {
      expect(
        BidiFix.fix('زبان C++ عالی', rtl: true),
        'زبان ${BidiFix.lri}C++${BidiFix.pdi} عالی',
      );
      expect(BidiFix.fix('سلام دنیا', rtl: true), 'سلام دنیا');
    });

    test('fixed text analyzes clean', () {
      for (final String s in <String>[
        '+98 912 123 4567',
        'زبان C++ عالی',
        'Hello!',
      ]) {
        expect(kinds(BidiFix.fix(s, rtl: true)), isEmpty, reason: s);
      }
    });
  });
}
