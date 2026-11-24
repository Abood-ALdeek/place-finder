// Renders category icon badges to build/badges.png:  flutter test tool/preview_badges_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:place_finder/data/categories.dart';
import 'package:place_finder/widgets/ui.dart';

Future<void> _font(String family, String path) async {
  final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(File(path).readAsBytesSync())));
  await loader.load();
}

void main() {
  testWidgets('render badges', (tester) async {
    final home = Platform.environment['USERPROFILE']!;
    await tester.runAsync(() async {
      await _font('MaterialIcons', '$home/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
      final fa = '$home/AppData/Local/Pub/Cache/hosted/pub.dev/font_awesome_flutter-11.0.0/lib/fonts';
      for (final f in Directory(fa).listSync().whereType<File>()) {
        final name = f.uri.pathSegments.last;
        if (name.contains('Solid')) await _font('packages/font_awesome_flutter/FontAwesomeSolid', f.path);
        if (name.contains('Regular')) await _font('packages/font_awesome_flutter/FontAwesomeRegular', f.path);
        if (name.contains('Brands')) await _font('packages/font_awesome_flutter/FontAwesomeBrands', f.path);
      }
    });
    final key = GlobalKey();
    final ids = ['pharmacy', 'restaurant', 'barber', 'hospital', 'fuel', 'cafe', 'mall', 'bank', 'mosque', 'ev_charging', 'park', 'hotel'];
    tester.view.physicalSize = const Size(900, 420);
    tester.view.devicePixelRatio = 2;
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: RepaintBoundary(
        key: key,
        child: Container(
          color: const Color(0xFFF8F0F2),
          padding: const EdgeInsets.all(14),
          child: Wrap(spacing: 14, runSpacing: 14, children: [
            for (final id in ids) IconBadge(category: categoryById(id)),
          ]),
        ),
      ),
    ));
    Future<void> shot(String name) async {
      await tester.runAsync(() async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('build/$name.png')..createSync(recursive: true)..writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    await shot('badges');
    for (final ms in [900, 1300, 1700, 2100, 2500]) {
      await tester.pump(const Duration(milliseconds: 400));
      await shot('badges_$ms');
    }
    await tester.pumpWidget(const SizedBox());
  });
}
