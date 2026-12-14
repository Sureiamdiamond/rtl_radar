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
    final RtlRadarController controller = RtlRadarController(active: true);
    controller.flipScope = RtlFlipScope.app; // the default flips one widget
    await tester.pumpWidget(
      MaterialApp(
        builder: RtlRadar.builder(enabled: true, controller: controller),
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
    expect(find.text('Selected'), findsOneWidget); // the scope switch
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

  testWidgets('a controller drives the radar', (WidgetTester tester) async {
    final RtlRadarController controller = RtlRadarController();
    await tester.pumpWidget(
      MaterialApp(
        builder: RtlRadar.builder(enabled: true, controller: controller),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Padding(
              padding: EdgeInsets.only(left: 40),
              child: SizedBox(width: 50, height: 50),
            ),
          ),
        ),
      ),
    );
    expect(controller.isActive, isFalse);
    expect(find.text('RTL Radar'), findsOneWidget);

    controller.isActive = true;
    await tester.pump(); // starts the scan
    await tester.pump(); // shows the result
    expect(controller.issues, hasLength(1));
    expect(controller.selectedIndex, -1);

    controller.select(0);
    await tester.pump();
    expect(controller.selectedIssue?.ruleId, 'directional-insets');
    expect(find.text('ERROR'), findsOneWidget);

    controller.isListOpen = true;
    await tester.pump();
    expect(controller.selectedIssue, isNotNull);
    expect(find.text('ERROR'), findsNothing); // the list replaces the card

    controller.isActive = false;
    await tester.pump();
    expect(controller.issues, isEmpty);
    expect(controller.isListOpen, isFalse);
    expect(find.text('RTL Radar'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

  test('flipScope defaults to selected and notifies listeners', () {
    final RtlRadarController controller = RtlRadarController();
    int notified = 0;
    controller.addListener(() => notified++);
    expect(controller.flipScope, RtlFlipScope.selected);

    controller.flipScope = RtlFlipScope.app;
    expect(controller.flipScope, RtlFlipScope.app);
    expect(notified, 1);

    controller.flipScope = RtlFlipScope.app; // no change, no notification
    expect(notified, 1);
    controller.dispose();
  });

  testWidgets('flip previews the selected widget, or flips the whole app', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final RtlRadarController controller = RtlRadarController();
    const ValueKey<String> appKey = ValueKey<String>('app root');
    const ValueKey<String> previewKey = ValueKey<String>(
      'rtl_radar_flip_preview',
    );
    // The app is left-to-right; the Builder shows its own direction.
    await tester.pumpWidget(
      MaterialApp(
        builder: RtlRadar.builder(enabled: true, controller: controller),
        home: Scaffold(
          body: Builder(
            key: appKey,
            builder: (BuildContext context) => const Padding(
              padding: EdgeInsets.only(left: 40),
              child: Text('سلام', textAlign: TextAlign.left),
            ),
          ),
        ),
      ),
    );
    controller.isActive = true;
    await tester.pump();
    await tester.pump();
    controller.select(
      controller.issues.indexWhere(
        (RtlIssue i) => i.ruleId == 'directional-insets',
      ),
    );

    // Selected scope: the app keeps its direction, the widget is previewed.
    controller.isFlipped = true;
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(
      Directionality.of(tester.element(find.byKey(appKey))),
      TextDirection.ltr,
    );
    expect(find.byKey(previewKey), findsOneWidget);
    expect(
      Directionality.of(
        tester.element(
          find.descendant(
            of: find.byKey(previewKey),
            matching: find.text('سلام'),
          ),
        ),
      ),
      TextDirection.rtl,
    );

    // App scope: the whole app flips and the preview goes away.
    controller.flipScope = RtlFlipScope.app;
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(
      Directionality.of(tester.element(find.byKey(appKey))),
      TextDirection.rtl,
    );
    expect(find.byKey(previewKey), findsNothing);

    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
}
