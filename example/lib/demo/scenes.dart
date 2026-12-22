import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FlutterView;

import 'package:flutter/widgets.dart';
import 'package:rtl_radar/rtl_radar.dart';

import 'phone_frame.dart';

/// The guided scene to play, from the page URL: `?scene=details`.
/// The recordings in the README are made from these scenes.
final String? demoScene = Uri.base.queryParameters['scene'];

/// Plays [demoScene], if any. Every step drives the radar through its
/// [RtlRadarController] and shows a tap where a user would tap.
Future<void> runDemoScene(
  RtlRadarController radar,
  ValueNotifier<bool> showFixed,
) async {
  final String? scene = demoScene;
  if (scene == null) return;
  final _Script s = _Script(radar, showFixed);
  await WidgetsBinding.instance.endOfFrame;
  // The recorder (tool/record_media.py) trims its video from this line.
  debugPrint('rtl-radar-demo: scene $scene started');
  await s.wait(1500); // fonts and the first scan

  switch (scene) {
    case 'still':
      // Just the radar on the buggy screen, for tool/record_autofix.py.
      radar.isActive = true;
    case 'overview':
      await s.overview();
    case 'details':
      await s.details();
    case 'list':
      await s.list();
    case 'flip':
      await s.flip();
    case 'fix':
      await s.fix();
    case 'tour':
      await s.overview();
      await s.details();
      await s.list();
      await s.flip();
      await s.fix();
  }
  demoCaption.value = null;
}

class _Script {
  _Script(this.radar, this.showFixed);

  final RtlRadarController radar;
  final ValueNotifier<bool> showFixed;

  Size get screen {
    final FlutterView view =
        WidgetsBinding.instance.platformDispatcher.views.first;
    final Size s = view.physicalSize / view.devicePixelRatio;
    return (s.width < 600 || s.height < 640) ? s : phoneSize;
  }

  Future<void> wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

  Future<void> caption(String text) async {
    demoCaption.value = text;
    await wait(900);
  }

  Future<void> tap(Offset at) async {
    demoTap.value = DemoTap(at);
    await wait(220);
  }

  // Positions of the radar's own controls (see the package's radar.dart).
  // Measured from the right edge of the toolbar; the flip button moves
  // when the "Selected | App" switch appears next to it.
  Offset get pill => Offset(66, screen.height - 40);
  Offset toolbarButton(double fromRight) =>
      Offset(screen.width - fromRight, screen.height - 32);
  Offset get flipButton => toolbarButton(124);
  Offset get flippedButton => toolbarButton(221);
  Offset get appSegment => toolbarButton(113);
  Offset get listButton => toolbarButton(65);

  // Positions in the demo app.
  Offset get fixedSegment => Offset(screen.width / 4 + 8, 84);
  Offset get buggySegment => Offset(screen.width * 3 / 4 - 8, 84);

  Offset badgeOf(RtlIssue issue) {
    final Rect r = issue.rect ?? Rect.zero;
    return Offset(math.max(9, r.left), math.max(9, r.top));
  }

  Future<void> selectWhere(bool Function(RtlIssue) test) async {
    final int i = radar.issues.indexWhere(test);
    if (i < 0) return;
    await tap(badgeOf(radar.issues[i]));
    radar.select(i);
    await wait(2300);
  }

  Future<void> overview() async {
    radar.isActive = false;
    showFixed.value = false;
    await caption('Tap the RTL Radar pill to scan the screen');
    await tap(pill);
    radar.isActive = true;
    await wait(700);
    await caption('Every RTL bug gets a numbered badge');
    await wait(1800);
  }

  Future<void> details() async {
    radar.isActive = true;
    await caption('Tap a badge to see the problem and a copyable fix');
    await selectWhere((RtlIssue i) => i.message.contains('+98'));
    await selectWhere((RtlIssue i) => i.message.contains('C++'));
    await selectWhere((RtlIssue i) => i.ruleId == 'directional-insets');
    radar.select(null);
  }

  Future<void> list() async {
    radar.isActive = true;
    await caption('All issues on the screen, in one list');
    await tap(listButton);
    radar.isListOpen = true;
    await wait(1000);
    demoCaption.value = null; // it covers the filter chips
    await wait(1400);
    radar.listFilter = RtlSeverity.error;
    await wait(1500);
    radar.listFilter = null;
    await tap(Offset(screen.width / 2, 44));
    radar.select(0);
    await wait(2000);
    radar.select(null);
  }

  Future<void> flip() async {
    radar.isActive = true;
    radar.flipScope = RtlFlipScope.selected;
    await caption(
      'Flip just the selected widget: if it stays put, it will not mirror',
    );
    if (radar.issues.isNotEmpty) {
      await tap(badgeOf(radar.issues.first));
      radar.select(0);
    }
    await wait(1200);
    await tap(flipButton);
    radar.isFlipped = true;
    await wait(2200);
    await caption('Or flip the whole app');
    await tap(appSegment);
    radar.flipScope = RtlFlipScope.app;
    await wait(1800);
    await tap(flippedButton);
    radar.isFlipped = false;
    await wait(1200);
  }

  Future<void> fix() async {
    radar.isActive = true;
    await caption('Apply the fixes: the count drops to zero');
    await tap(fixedSegment);
    showFixed.value = true;
    await wait(2800);
    await tap(buggySegment);
    showFixed.value = false;
    await wait(1200);
  }
}
