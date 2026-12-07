// Stage art for the walkthrough video: a caption background per section,
// the phone bezel, and the intro / outro cards (Place Finder colours).
//
//   flutter test tool/video_stage_test.dart   (after tool/video_test.dart)
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:place_finder/widgets/app_logo.dart';

final _key = GlobalKey();
const _w = 1080.0, _h = 1920.0;
const _screen = Rect.fromLTWH(160, 360, 760, 1520);
const _gradient = LinearGradient(
  colors: [Color(0xFF2E0713), Color(0xFF5E0F25), Color(0xFF800020), Color(0xFFA8324A)],
  stops: [0, 0.35, 0.75, 1],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);
const _gold = Color(0xFFE8C77A);
const _title = TextStyle(fontFamily: 'Cairo', color: Colors.white, fontWeight: FontWeight.w900);
const _sub = TextStyle(fontFamily: 'Cairo', color: Color(0xDDFFFFFF), fontWeight: FontWeight.w600);

Future<void> _fonts() async {
  final home = Platform.environment['USERPROFILE']!;
  final cairo = FontLoader('Cairo');
  for (final w in [400, 600, 700, 800, 900]) {
    cairo.addFont(Future.value(ByteData.sublistView(File('$home/Desktop/badel-app/assets/fonts/Cairo-$w.ttf').readAsBytesSync())));
  }
  await cairo.load();
}

Future<void> _render(WidgetTester tester, Widget child, String path) async {
  tester.view.physicalSize = const Size(_w, _h);
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(RepaintBoundary(
    key: _key,
    child: Directionality(textDirection: TextDirection.rtl, child: SizedBox(width: _w, height: _h, child: child)),
  ));
  await tester.pump();
  await tester.runAsync(() async {
    final boundary = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Widget _stage({required Widget child}) => DecoratedBox(
  decoration: const BoxDecoration(gradient: _gradient),
  child: Stack(
    children: [
      Positioned(right: -120, top: -80, child: _circle(420, 0.06)),
      Positioned(left: -140, bottom: -120, child: _circle(520, 0.05)),
      Positioned.fill(child: child),
    ],
  ),
);

Widget _circle(double d, double a) =>
    Container(width: d, height: d, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: a)));

class _Bezel extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final inner = RRect.fromRectAndRadius(_screen, const Radius.circular(58));
    final outer = RRect.fromRectAndRadius(_screen.inflate(16), const Radius.circular(74));
    // Drop shadow outside the phone only: the screen stays clear, so the app
    // underneath keeps its real colours.
    canvas.save();
    canvas.clipPath(Path()
      ..addRect(Offset.zero & size)
      ..addRRect(inner)
      ..fillType = PathFillType.evenOdd);
    canvas.drawRRect(outer.shift(const Offset(0, 24)),
        Paint()..color = Colors.black.withValues(alpha: 0.4)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40));
    canvas.restore();
    canvas.drawDRRect(outer, inner, Paint()..color = const Color(0xFF1C0A10));
    canvas.drawPath(
      Path()
        ..addRect(_screen)
        ..addRRect(inner)
        ..fillType = PathFillType.evenOdd,
      Paint()..color = const Color(0xFF1C0A10),
    );
  }

  @override
  bool shouldRepaint(_Bezel old) => false;
}

void main() {
  setUpAll(_fonts);

  testWidgets('stage art', (tester) async {
    final sections = (jsonDecode(File('build/video/sections.json').readAsStringSync()) as List).cast<Map>();
    for (var i = 0; i < sections.length; i++) {
      final s = sections[i];
      await _render(
        tester,
        _stage(
          child: Column(
            children: [
              const SizedBox(height: 70),
              Text(s['ar'] as String, textAlign: TextAlign.center, style: _title.copyWith(fontSize: 60, height: 1.25)),
              const SizedBox(height: 4),
              Text(s['en'] as String, textAlign: TextAlign.center, textDirection: TextDirection.ltr, style: _sub.copyWith(fontSize: 36)),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var j = 0; j < sections.length; j++)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      width: j == i ? 44 : 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: j == i ? _gold : Colors.white.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        'build/video/${s['name']}.bg.png',
      );
    }
    await _render(tester, CustomPaint(painter: _Bezel()), 'build/video/bezel.png');
    await _render(
      tester,
      _stage(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const AppLogo(size: 300),
            const SizedBox(height: 50),
            Text('دليل الأماكن', style: _title.copyWith(fontSize: 100)),
            Text('Place Finder', textDirection: TextDirection.ltr, style: _title.copyWith(fontSize: 60, color: _gold)),
            const SizedBox(height: 16),
            Text('كل ما تحتاجه، بالقرب منك', style: _sub.copyWith(fontSize: 46)),
            Text('Everything you need, close by', textDirection: TextDirection.ltr, style: _sub.copyWith(fontSize: 38)),
          ],
        ),
      ),
      'build/video/intro.png',
    );
    await _render(
      tester,
      _stage(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const AppLogo(size: 200),
            const SizedBox(height: 40),
            Text('Place Finder · دليل الأماكن', style: _title.copyWith(fontSize: 64)),
            const SizedBox(height: 26),
            for (final line in const [
              'Flutter · Dart',
              'Geoapify + TomTom places · OpenStreetMap',
              'Live routes · Weather · Fuel prices · Prayer times',
              'Arabic & English',
            ])
              Text(line, textDirection: TextDirection.ltr, style: _sub.copyWith(fontSize: 38, height: 1.6)),
            const SizedBox(height: 40),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 16),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(40)),
              child: Text('github.com/Abood-ALdeek/place-finder', textDirection: TextDirection.ltr, style: _title.copyWith(fontSize: 38)),
            ),
          ],
        ),
      ),
      'build/video/outro.png',
    );
  });
}
