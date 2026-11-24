// Renders the app background (phone size) to build/preview_background.png
// so it can be checked by eye:  flutter test tool/preview_background_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:place_finder/widgets/app_background.dart';

void main() {
  test('render background preview', () async {
    const w = 412.0, h = 915.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const rect = Rect.fromLTWH(0, 0, w, h);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFBE9EE), Color(0xFFF8F0F2), Color(0xFFF3E3E8)],
          stops: [0, 0.45, 1],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(rect),
    );
    const BackdropPainter().paint(canvas, const Size(w, h));
    // A sample white card on top, to judge contrast.
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 420, w - 40, 110), const Radius.circular(22)),
        Paint()..color = Colors.white);
    final image = await recorder.endRecording().toImage(w.toInt(), h.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('build/preview_background.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}
