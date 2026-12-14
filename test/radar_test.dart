// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rtl_radar/rtl_radar.dart';

Widget app({bool enabled = true, bool active = true}) {
  return MaterialApp(
    builder: RtlRadar.builder(enabled: enabled, initiallyActive: active),
    home: const Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Padding(
          padding: EdgeInsets.only(left: 40),
          child: Text('سلام', textAlign: TextAlign.left),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('disabled radar adds nothing', (WidgetTester tester) async {
    await tester.pumpWidget(app(enabled: false));
    expect(find.text('RTL Radar'), findsNothing);
    expect(find.text('Flip'), findsNothing);
  });

  testWidgets('inactive radar shows the pill and opens on tap', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(app(active: false));
    expect(find.text('RTL Radar'), findsOneWidget);
    await tester.tap(find.text('RTL Radar'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Flip'), findsOneWidget);
    await tester.pumpWidget(const SizedBox()); // cancels the scan timer
  });

  testWidgets('active radar shows badges and details', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pump(); // post-frame scan
    await tester.pump();

    // One error (insets) and one warning (text align).
    expect(find.text('1'), findsWidgets);
    expect(find.text('2'), findsWidgets);

    await tester.tap(find.text('List'));
    await tester.pump();
    expect(find.textContaining('directional-insets'), findsOneWidget);
    expect(find.textContaining('text-align'), findsOneWidget);

    await tester.tap(find.textContaining('directional-insets'));
    await tester.pump();
    expect(find.text('ERROR'), findsOneWidget);
    expect(find.textContaining('EdgeInsetsDirectional'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('flip toggles the app direction', (WidgetTester tester) async {
    late TextDirection seen;
    await tester.pumpWidget(
      MaterialApp(
        builder: RtlRadar.builder(enabled: true, initiallyActive: true),
        home: Builder(
          builder: (BuildContext context) {
            seen = Directionality.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pump();
    expect(seen, TextDirection.ltr);
    await tester.tap(find.text('Flip'));
    await tester.pump();
    expect(seen, TextDirection.rtl);
    expect(find.text('Flipped'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
