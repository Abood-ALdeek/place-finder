// Renders the barber-pole icon on its category tile to build/preview_barber.png
// so it can be checked by eye:  flutter test tool/preview_barber_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:place_finder/data/categories.dart';
import 'package:place_finder/widgets/category_icon.dart';

void main() {
  test('render barber pole preview', () async {
    const size = 240.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final tile = RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, size, size), const Radius.circular(70));
    canvas.drawRRect(tile, Paint()..shader = categoryById('barber')!.gradient.createShader(tile.outerRect));
    canvas.translate(size * 0.25, size * 0.25);
    BarberPolePainter().paint(canvas, const Size.square(size * 0.5));
    final image = await recorder.endRecording().toImage(size.toInt(), size.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('build/preview_barber.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}
