import 'package:material_ui/material_ui.dart';

/// What a cloud bubble says.
class BubbleInfo {
  const BubbleInfo({required this.icon, required this.iconColor, required this.title, required this.lines});

  final IconData icon;
  final Color iconColor;
  final String title;
  final List<String> lines;
}

/// A fluffy, glowing cloud with the weather written inside, and three little
/// puffs trailing to where the user tapped ([tailUp]: puffs above the cloud).
class CloudBubble extends StatelessWidget {
  const CloudBubble({super.key, required this.info, this.tailUp = false, this.tailX = 0.5, this.onTap});

  final BubbleInfo info;
  final bool tailUp;

  /// Where the puffs sit along the cloud, 0 (left) .. 1 (right).
  final double tailX;
  final VoidCallback? onTap;

  static const width = 272.0;

  @override
  Widget build(BuildContext context) {
    final pad = CloudShapePainter.insets(tailUp);
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: CustomPaint(
          painter: CloudShapePainter(tailUp: tailUp, tailX: tailX, accent: info.iconColor),
          child: Padding(
            padding: EdgeInsets.fromLTRB(pad.left + 14, pad.top + 4, pad.right + 14, pad.bottom + 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon in a soft coloured disc.
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [info.iconColor.withValues(alpha: 0.22), info.iconColor.withValues(alpha: 0.06)],
                    ),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [BoxShadow(color: info.iconColor.withValues(alpha: 0.25), blurRadius: 10)],
                  ),
                  child: Icon(info.icon, color: info.iconColor, size: 26),
                ),
                const SizedBox(height: 6),
                Text(
                  info.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16.5,
                    color: Color(0xFF223052),
                    height: 1.25,
                  ),
                ),
                // A little dotted divider.
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < 5; i++)
                        Container(
                          width: i == 2 ? 7 : 4,
                          height: i == 2 ? 7 : 4,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: info.iconColor.withValues(alpha: i == 2 ? 0.7 : 0.3),
                          ),
                        ),
                    ],
                  ),
                ),
                for (final line in info.lines)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      line,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: Color(0xFF475676),
                        height: 1.35,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CloudShapePainter extends CustomPainter {
  const CloudShapePainter({this.tailUp = false, this.tailX = 0.5, this.accent = const Color(0xFF64B5F6)});

  final bool tailUp;
  final double tailX;
  final Color accent;

  static const _tail = 34.0;

  /// Space between the widget edge and the cloud body (bumps and puffs live here).
  static EdgeInsets insets(bool tailUp) =>
      EdgeInsets.fromLTRB(22, 40 + (tailUp ? _tail : 0), 22, 22 + (tailUp ? 0 : _tail));

  Rect _body(Size size) => insets(tailUp).deflateRect(Offset.zero & size);

  /// The scalloped outline: a rounded body with big bumps on top, smaller
  /// ones round the sides and bottom, joined into one smooth shape.
  Path cloudPath(Size size) {
    final b = _body(size);
    var path = Path()..addRRect(RRect.fromRectAndRadius(b, const Radius.circular(30)));
    void add(double x, double y, double r) => path = Path.combine(
      PathOperation.union,
      path,
      Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r)),
    );

    // Top: big round bumps, tallest in the middle, standing well above the body.
    const top = [(0.12, 26.0, 0.10), (0.34, 36.0, -0.05), (0.60, 44.0, -0.15), (0.85, 30.0, 0.05)];
    for (final (f, r, lift) in top) {
      add(b.left + b.width * f, b.top + r * lift, r);
    }
    // One soft bulge on each side, and two gentle ones underneath.
    add(b.left + 6, b.center.dy + 4, 28);
    add(b.right - 6, b.center.dy - 2, 26);
    add(b.left + b.width * 0.32, b.bottom - 8, 24);
    add(b.left + b.width * 0.68, b.bottom - 6, 22);
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cloud = cloudPath(size);
    final b = _body(size);
    final x = (size.width * tailX).clamp(36.0, size.width - 36);

    // Three puffs, getting smaller towards the tapped spot.
    final puffs = <(Offset, double)>[
      if (tailUp) ...[
        (Offset(x, b.top - 22), 9.0),
        (Offset(x - 6, b.top - 40 + 8), 6.0),
        (Offset(x - 10, 4 + 3), 3.5),
      ] else ...[
        (Offset(x, b.bottom + 22), 9.0),
        (Offset(x + 6, b.bottom + 40 - 8), 6.0),
        (Offset(x + 10, size.height - 7), 3.5),
      ],
    ];

    // Soft coloured glow around everything.
    final glow = Paint()
      ..color = Color.lerp(const Color(0xFF9CC9FF), accent, 0.25)!.withValues(alpha: 0.55)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);
    canvas.drawPath(cloud, glow);
    canvas.drawShadow(cloud, const Color(0xFF14203A), 8, false);

    const fill = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Colors.white, Color(0xFFF1F7FF), Color(0xFFDCEAFB)],
      stops: [0, 0.55, 1],
    );
    final fillPaint = Paint()..shader = fill.createShader(Offset.zero & size);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Colors.white, Color(0xFFB7D0F2), Color(0xFF8FB3E6)],
      ).createShader(Offset.zero & size);

    for (final (c, r) in puffs) {
      canvas.drawCircle(c, r, fillPaint);
      canvas.drawCircle(c, r, edge);
    }

    canvas.drawPath(cloud, fillPaint);

    // Inside light: a glossy shine near the top and a gentle blue shade low down.
    canvas.save();
    canvas.clipPath(cloud);
    canvas.drawOval(
      Rect.fromLTWH(b.left + b.width * 0.08, b.top - 26, b.width * 0.6, 46),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, b.bottom - 30, size.width, 60),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [accent.withValues(alpha: 0), accent.withValues(alpha: 0.10)],
        ).createShader(Rect.fromLTWH(0, b.bottom - 30, size.width, 60)),
    );
    canvas.restore();

    canvas.drawPath(cloud, edge);

    // Sparkles on the top edge.
    _sparkle(canvas, Offset(b.right - 18, b.top - 30), 7, const Color(0xFFFFD54F));
    _sparkle(canvas, Offset(b.right + 4, b.top - 6), 4.5, Colors.white);
    _sparkle(canvas, Offset(b.left + 10, b.top - 18), 4, const Color(0xFFFFF59D));
  }

  /// A four-pointed twinkle.
  void _sparkle(Canvas canvas, Offset c, double r, Color color) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(
      p,
      Paint()
        ..color = color.withValues(alpha: 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(CloudShapePainter old) => old.tailUp != tailUp || old.tailX != tailX || old.accent != accent;
}
