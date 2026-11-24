// Renders the live weather skies to build/sky_*.png:  flutter test tool/preview_sky_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:place_finder/screens/weather_screen.dart';
import 'package:place_finder/services/weather_service.dart';
import 'package:place_finder/widgets/live_sky.dart';

void main() {
  test('render skies', () async {
    const w = 412.0, h = 915.0;
    for (final (name, sky, day) in [('clear_day', Sky.clear, true), ('partly_day', Sky.partly, true), ('rain', Sky.rain, true), ('night', Sky.clear, false), ('storm', Sky.storm, false)]) {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const rect = Rect.fromLTWH(0, 0, w, h);
      canvas.drawRect(rect, Paint()..shader = LinearGradient(colors: skyColors(sky, day), begin: Alignment.topCenter, end: Alignment.bottomCenter).createShader(rect));
      SkyPainter(const AlwaysStoppedAnimation(0.003), sky: sky, day: day).paint(canvas, const Size(w, h));
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16, 380, w - 32, 150), const Radius.circular(24)), Paint()..color = Colors.white.withValues(alpha: 0.93));
      final image = await recorder.endRecording().toImage(w.toInt(), h.toInt());
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/sky_$name.png')..createSync(recursive: true)..writeAsBytesSync(bytes!.buffer.asUint8List());
    }
  });
}
