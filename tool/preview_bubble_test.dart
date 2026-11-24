// Renders the weather cloud bubble to build/bubble.png:  flutter test tool/preview_bubble_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:place_finder/widgets/cloud_bubble.dart';

Future<void> _font(String family, String path) async {
  final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(File(path).readAsBytesSync())));
  await loader.load();
}

void main() {
  testWidgets('render bubble', (tester) async {
    final home = Platform.environment['USERPROFILE']!;
    await tester.runAsync(() async {
      await _font('MaterialIcons', '$home/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
      await _font('Arial', 'C:/Windows/Fonts/arial.ttf');
    });
    final key = GlobalKey();
    tester.view.physicalSize = const Size(640, 520);
    tester.view.devicePixelRatio = 1;
    const info = BubbleInfo(
      icon: Icons.nights_stay_rounded,
      iconColor: Color(0xFF7E57C2),
      title: 'صافٍ غالباً · 14°',
      lines: ['الإحساس الفعلي 15°', '💧 الرطوبة 88%   💨 3 كم/س', '☔ احتمال المطر 0%'],
    );
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Arial'),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Material(type: MaterialType.transparency, child: RepaintBoundary(
          key: key,
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Color(0xFF0F1033), Color(0xFF4A2A6E)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
            ),
            padding: const EdgeInsets.all(20),
            child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CloudBubble(info: info, tailX: 0.7),
              SizedBox(width: 40),
              CloudBubble(info: info, tailUp: true, tailX: 0.3),
            ]),
          ),
        )),
      ),
    ));
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/bubble.png')..createSync(recursive: true)..writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
