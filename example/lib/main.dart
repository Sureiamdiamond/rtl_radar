// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:rtl_radar/rtl_radar.dart';

import 'demo/phone_frame.dart';
import 'demo/scenes.dart';

/// Drives the radar from code. Only the guided scenes of the web demo need
/// it; a normal app can leave `controller` out.
final RtlRadarController radar = RtlRadarController(
  active: demoScene != 'overview',
);

/// Which version of the shop screen is shown.
final ValueNotifier<bool> showFixed = ValueNotifier<bool>(false);

void main() {
  runApp(const PhoneFrame(child: ShopApp()));
  runDemoScene(radar, showFixed);
}

class ShopApp extends StatelessWidget {
  const ShopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RTL Radar demo',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa'),
      supportedLocales: const <Locale>[Locale('fa'), Locale('en')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF1E6FD9),
        fontFamily: 'Vazirmatn',
        // Android-style page transitions everywhere, so the web demo looks
        // the same in every browser.
        platform: TargetPlatform.android,
      ),
      // In your app, keep the default (enabled only in debug builds).
      // The demo turns it on everywhere so the web build shows it too.
      builder: RtlRadar.builder(enabled: true, controller: radar),
      home: const ShopPage(),
    );
  }
}

class ShopPage extends StatelessWidget {
  const ShopPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('فروشگاه من')),
      body: ValueListenableBuilder<bool>(
        valueListenable: showFixed,
        builder: (BuildContext context, bool fixed, _) => ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 120),
          children: <Widget>[
            SegmentedButton<bool>(
              segments: const <ButtonSegment<bool>>[
                ButtonSegment<bool>(
                  value: false,
                  label: Text('نسخه با باگ'),
                  icon: Icon(Icons.bug_report_outlined),
                ),
                ButtonSegment<bool>(
                  value: true,
                  label: Text('نسخه درست'),
                  icon: Icon(Icons.check_circle_outline),
                ),
              ],
              selected: <bool>{fixed},
              onSelectionChanged: (Set<bool> s) => showFixed.value = s.first,
            ),
            const SizedBox(height: 16),
            if (fixed) const _FixedShop() else const _BuggyShop(),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// The buggy version: every widget here is something RTL Radar reports.
// ---------------------------------------------------------------------------

class _BuggyShop extends StatelessWidget {
  const _BuggyShop();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Card(
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: <Widget>[
              Container(
                height: 96,
                // BUG: Alignment.centerLeft does not follow the direction.
                alignment: Alignment.centerLeft,
                // BUG: left padding stays on the left in RTL.
                padding: const EdgeInsets.only(left: 20),
                decoration: const BoxDecoration(
                  color: Color(0xFFE3F2FD),
                  // BUG: only the left corners are rounded.
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(24),
                    bottomLeft: Radius.circular(24),
                  ),
                ),
                child: const Text(
                  'کیف پول: ۲٬۴۵۰٬۰۰۰ تومان',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              // BUG: Positioned(right:) keeps the badge on the right.
              const Positioned(right: 12, top: 12, child: _Badge('ویژه')),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // BUG: TextAlign.left ignores the text direction.
        const Text('آخرین خرید: دیروز', textAlign: TextAlign.left),
        // BUG: a fixed 12 px nudge moves the text to the wrong side in RTL.
        Transform.translate(
          offset: const Offset(12, 0),
          child: const Text('تخفیف ویژه برای شما'),
        ),
        // BUG: a Directionality written in app code forces LTR here.
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Text('Order #2291'),
        ),
        const Card(
          child: Column(
            children: <Widget>[
              ListTile(
                leading: Icon(Icons.receipt_long),
                title: Text('سفارش‌های من'),
                // BUG: keyboard_arrow_right points the same way in RTL.
                trailing: Icon(Icons.keyboard_arrow_right),
              ),
              ListTile(
                leading: Icon(Icons.support_agent),
                title: Text('پشتیبانی'),
                // BUG: "+98 912 ..." is shown as "4567 123 912 98+".
                subtitle: Text('+98 912 123 4567'),
              ),
              ListTile(
                leading: Icon(Icons.code),
                title: Text('ساخته‌شده با Flutter'),
                // BUG: "C++" and ".NET" lose their symbols to the wrong side.
                subtitle: Text('بک‌اند با C++ و .NET نوشته شده'),
              ),
            ],
          ),
        ),
        // BUG: the "!" jumps to the wrong side of the English word.
        const Text('Welcome back!'),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// The same screen, fixed: RTL Radar reports nothing.
// ---------------------------------------------------------------------------

class _FixedShop extends StatelessWidget {
  const _FixedShop();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Card(
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: <Widget>[
              Container(
                height: 96,
                alignment: AlignmentDirectional.centerStart,
                padding: const EdgeInsetsDirectional.only(start: 20),
                decoration: const BoxDecoration(
                  color: Color(0xFFE3F2FD),
                  borderRadius: BorderRadiusDirectional.only(
                    topStart: Radius.circular(24),
                    bottomStart: Radius.circular(24),
                  ),
                ),
                child: const Text(
                  'کیف پول: ۲٬۴۵۰٬۰۰۰ تومان',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const PositionedDirectional(
                end: 12,
                top: 12,
                child: _Badge('ویژه'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Text('آخرین خرید: دیروز', textAlign: TextAlign.start),
        const Padding(
          padding: EdgeInsetsDirectional.only(start: 12),
          child: Text('تخفیف ویژه برای شما'),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: const <Widget>[
              Chip(label: Text('همه')),
              Chip(label: Text('ارزان')),
              Chip(label: Text('جدید')),
            ],
          ),
        ),
        const Text('Order #2291', textDirection: TextDirection.ltr),
        Card(
          child: Column(
            children: <Widget>[
              const ListTile(
                leading: Icon(Icons.receipt_long),
                title: Text('سفارش‌های من'),
                // chevron_right mirrors automatically.
                trailing: Icon(Icons.chevron_right),
              ),
              ListTile(
                leading: const Icon(Icons.support_agent),
                title: const Text('پشتیبانی'),
                // An LTR isolate keeps the number in order.
                subtitle: Text(BidiFix.ltr('+98 912 123 4567')),
              ),
              ListTile(
                leading: const Icon(Icons.code),
                title: const Text('ساخته‌شده با Flutter'),
                // fix() isolates only the parts that need it.
                subtitle: Text(
                  BidiFix.fix('بک‌اند با C++ و .NET نوشته شده', rtl: true),
                ),
              ),
            ],
          ),
        ),
        const Text('Welcome back!', textDirection: TextDirection.ltr),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE53935),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(label, style: const TextStyle(color: Colors.white)),
    );
  }
}
