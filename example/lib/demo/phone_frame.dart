import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The logical size of the phone screen used by the web demo.
const Size phoneSize = Size(390, 844);

/// A tap the guided demo shows, in phone-screen coordinates.
class DemoTap {
  DemoTap(this.position);

  final Offset position;
}

/// The latest tap shown by the guided demo.
final ValueNotifier<DemoTap?> demoTap = ValueNotifier<DemoTap?>(null);

/// The caption shown at the top of the screen by the guided demo.
final ValueNotifier<String?> demoCaption = ValueNotifier<String?>(null);

/// Shows [child] full screen on phones and inside a phone frame on wide
/// screens, so the web demo always looks like a mobile app.
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    final Widget screen = Stack(
      textDirection: TextDirection.ltr,
      children: <Widget>[
        child,
        const Positioned.fill(child: IgnorePointer(child: _DemoOverlay())),
      ],
    );
    if (media.size.width < 600 || media.size.height < 640) return screen;

    const double bezel = 12;
    final Widget phone = Container(
      width: phoneSize.width + bezel * 2,
      height: phoneSize.height + bezel * 2,
      padding: const EdgeInsets.all(bezel),
      decoration: BoxDecoration(
        color: const Color(0xFF05070D),
        borderRadius: BorderRadius.circular(56),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 40,
            offset: Offset(0, 20),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(44),
        child: MediaQuery(
          data: media.copyWith(
            size: phoneSize,
            padding: EdgeInsets.zero,
            viewPadding: EdgeInsets.zero,
            viewInsets: EdgeInsets.zero,
          ),
          child: SizedBox.fromSize(size: phoneSize, child: screen),
        ),
      ),
    );

    return Directionality(
      textDirection: TextDirection.ltr,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-0.6, -0.4),
            radius: 1.4,
            colors: <Color>[Color(0xFF123A78), Color(0xFF06132E)],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: <Widget>[
              Expanded(child: FittedBox(child: phone)),
              const SizedBox(height: 16),
              const Text(
                'RTL Radar · live demo — tap the numbered badges, '
                'the toolbar buttons and the buggy/fixed switch',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  color: Color(0xCCFFFFFF),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Draws the guided demo's taps and captions above the app.
class _DemoOverlay extends StatefulWidget {
  const _DemoOverlay();

  @override
  State<_DemoOverlay> createState() => _DemoOverlayState();
}

class _DemoOverlayState extends State<_DemoOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  Offset? _at;

  @override
  void initState() {
    super.initState();
    demoTap.addListener(_onTap);
  }

  void _onTap() {
    final DemoTap? tap = demoTap.value;
    if (tap == null) return;
    setState(() => _at = tap.position);
    _pulse.forward(from: 0);
  }

  @override
  void dispose() {
    demoTap.removeListener(_onTap);
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      textDirection: TextDirection.ltr,
      children: <Widget>[
        if (_at != null)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _pulse,
              builder:
                  (BuildContext context, _) =>
                      CustomPaint(painter: _TapPainter(_at!, _pulse.value)),
            ),
          ),
        Positioned(
          left: 16,
          right: 16,
          top: 6,
          child: ValueListenableBuilder<String?>(
            valueListenable: demoCaption,
            builder: (BuildContext context, String? caption, _) {
              return AnimatedOpacity(
                opacity: caption == null ? 0 : 1,
                duration: const Duration(milliseconds: 250),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xE60B1A33),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFF40C4FF)),
                    ),
                    child: Text(
                      caption ?? '',
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFFFFFFFF),
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _TapPainter extends CustomPainter {
  _TapPainter(this.at, this.t);

  final Offset at;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1) return;
    final double fade = 1 - t;
    canvas
      ..drawCircle(
        at,
        12 + 22 * t,
        Paint()..color = Color.fromRGBO(64, 196, 255, 0.35 * fade),
      )
      ..drawCircle(
        at,
        12 + 22 * t,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = Color.fromRGBO(41, 121, 255, fade),
      )
      ..drawCircle(
        at,
        math.max(0, 9 * (1 - t * 1.5)),
        Paint()..color = Color.fromRGBO(255, 255, 255, 0.9 * fade),
      );
  }

  @override
  bool shouldRepaint(_TapPainter old) => old.t != t || old.at != at;
}
