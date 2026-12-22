// ignore_for_file: deprecated_member_use
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rtl_radar/rtl_radar.dart';

Widget app({bool enabled = true, bool active = true}) {
  return MaterialApp(
    // animate: false keeps pumpAndSettle usable while an issue is selected.
    builder: RtlRadar.builder(
      enabled: enabled,
      initiallyActive: active,
      animate: false,
    ),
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

/// An app with two issues: a directional inset (error) and a text align
/// (warning). Driven by [controller], which starts the radar.
Widget sampleApp(RtlRadarController controller, {bool animate = true}) {
  return MaterialApp(
    builder: RtlRadar.builder(
      enabled: true,
      controller: controller,
      animate: animate,
    ),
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
        builder: RtlRadar.builder(
          enabled: true,
          controller: controller,
          animate: false,
        ),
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
        builder: RtlRadar.builder(
          enabled: true,
          controller: controller,
          animate: false,
        ),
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
        builder: RtlRadar.builder(
          enabled: true,
          controller: controller,
          animate: false,
        ),
        home: Scaffold(
          body: Builder(
            key: appKey,
            builder:
                (BuildContext context) => const Padding(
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

  testWidgets('the list filter narrows the list and the navigation', (
    WidgetTester tester,
  ) async {
    final RtlRadarController controller = RtlRadarController();
    await tester.pumpWidget(sampleApp(controller, animate: false));
    controller.isActive = true;
    await tester.pump();
    await tester.pump();
    expect(controller.issues, hasLength(2)); // one error, one warning

    controller.isListOpen = true;
    await tester.pump();
    expect(find.text('Info'), findsNothing); // info is off by default
    expect(find.textContaining('directional-insets'), findsOneWidget);

    controller.listFilter = RtlSeverity.warning;
    await tester.pump();
    expect(find.textContaining('directional-insets'), findsNothing);
    expect(find.textContaining('text-align'), findsOneWidget);

    // The chips set the same filter.
    await tester.tap(find.text('Errors'));
    await tester.pump();
    expect(controller.listFilter, RtlSeverity.error);
    expect(find.textContaining('text-align'), findsNothing);

    // Previous and next only walk the issues the filter shows.
    controller.selectNext();
    expect(controller.selectedIssue?.ruleId, 'directional-insets');
    controller.selectNext();
    expect(controller.selectedIssue?.ruleId, 'directional-insets');

    controller.listFilter = null;
    controller.isListOpen = true; // selecting closed the list
    await tester.pump();
    expect(find.textContaining('text-align'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

  testWidgets('the Info chip appears when info issues are shown', (
    WidgetTester tester,
  ) async {
    final RtlRadarController controller = RtlRadarController();
    await tester.pumpWidget(
      MaterialApp(
        builder: RtlRadar.builder(
          enabled: true,
          controller: controller,
          showInfo: true,
          animate: false,
        ),
        // A Directionality written in app code is an info issue.
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: SizedBox()),
        ),
      ),
    );
    controller.isActive = true;
    await tester.pump();
    await tester.pump();
    controller.isListOpen = true;
    await tester.pump();
    expect(find.text('Info'), findsOneWidget);
    expect(find.textContaining('hardcoded-directionality'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

  testWidgets('exportJson and exportMarkdown describe the issues on screen', (
    WidgetTester tester,
  ) async {
    final RtlRadarController controller = RtlRadarController();
    await tester.pumpWidget(sampleApp(controller, animate: false));
    controller.isActive = true;
    await tester.pump();
    await tester.pump();

    final Map<String, Object?> doc =
        jsonDecode(controller.exportJson()) as Map<String, Object?>;
    expect(doc['count'], controller.issues.length);
    final List<Object?> items = doc['issues'] as List<Object?>;
    expect(
      items.map((Object? e) => (e as Map<String, Object?>)['ruleId']),
      containsAll(<String>['directional-insets', 'text-align']),
    );
    final String markdown = controller.exportMarkdown();
    expect(markdown, contains('`directional-insets`'));
    expect(markdown, contains('`text-align`'));

    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

  testWidgets('the selected issue pulses only while it is selected', (
    WidgetTester tester,
  ) async {
    final RtlRadarController controller = RtlRadarController();
    await tester.pumpWidget(sampleApp(controller));
    controller.isActive = true;
    await tester.pump();
    await tester.pump();
    // Nothing is selected, so the radar has settled and nothing animates.
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);

    controller.select(0);
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue);

    controller.select(null);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);

    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

  testWidgets('reduced motion keeps the selected issue still', (
    WidgetTester tester,
  ) async {
    final RtlRadarController controller = RtlRadarController();
    await tester.pumpWidget(
      MaterialApp(
        builder:
            (BuildContext context, Widget? child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: RtlRadar(
                enabled: true,
                controller: controller,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Padding(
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
    controller.select(0);
    // Would time out if the pulse kept running.
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);

    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
}
