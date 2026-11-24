// Renders the SOS button to build/sos.png:  flutter test tool/preview_sos_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:place_finder/theme.dart';
import 'package:place_finder/widgets/sos_button.dart';

void main() {
  test('render sos', () async {
    const w = 240.0, h = 140.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(const Rect.fromLTWH(0, 0, w, h), Paint()..shader = AppColors.brandGradient.createShader(const Rect.fromLTWH(0, 0, w, h)));
    canvas.save();
    canvas.translate(w / 2 - 48, h / 2 - 48);
    canvas.scale(2);
    SosPainter(const AlwaysStoppedAnimation(0.3)).paint(canvas, const Size(48, 48));
    canvas.restore();
    final image = await recorder.endRecording().toImage(w.toInt(), h.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('build/sos.png')..createSync(recursive: true)..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}
