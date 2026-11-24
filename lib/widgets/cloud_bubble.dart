import 'package:material_ui/material_ui.dart';

/// What a cloud bubble says.
class BubbleInfo {
  const BubbleInfo({required this.icon, required this.iconColor, required this.title, required this.lines});

  final IconData icon;
  final Color iconColor;
  final String title;
  final List<String> lines;
}

/// A white cloud with the weather written inside, plus two little puffs
/// pointing to where the user tapped ([tailUp]: puffs above the cloud).
class CloudBubble extends StatelessWidget {
  const CloudBubble({super.key, required this.info, this.tailUp = false, this.tailX = 0.5, this.onTap});

  final BubbleInfo info;
  final bool tailUp;

  /// Where the puffs sit along the cloud, 0 (left) .. 1 (right).
  final double tailX;
  final VoidCallback? onTap;

  static const width = 260.0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: CustomPaint(
          painter: CloudShapePainter(tailUp: tailUp, tailX: tailX),
          child: Padding(
            padding: EdgeInsets.fromLTRB(26, tailUp ? 70 : 48, 26, tailUp ? 22 : 46),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(info.icon, color: info.iconColor, size: 26),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        info.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: Color(0xFF26324A)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                for (final line in info.lines)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      line,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: Color(0xFF4A5672),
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
  const CloudShapePainter({this.tailUp = false, this.tailX = 0.5});

  final bool tailUp;
  final double tailX;

  Path cloudPath(Size size) {
    final w = size.width;
    // Room for the puffs on the tail side.
    final top = tailUp ? 24.0 : 0.0;
    final bottom = size.height - (tailUp ? 0 : 24);
    final body = Rect.fromLTRB(4, top + 34, w - 4, bottom);
    var path = Path()..addRRect(RRect.fromRectAndRadius(body, const Radius.circular(32)));
    // A true union, so the outline has no lines inside the cloud.
    void add(Offset c, double r) =>
        path = Path.combine(PathOperation.union, path, Path()..addOval(Rect.fromCircle(center: c, radius: r)));
    // Bumps along the top make it a cloud.
    for (final (x, r) in [(0.22, 30.0), (0.47, 42.0), (0.74, 32.0)]) {
      add(Offset(w * x, top + 44), r);
    }
    // Small bumps on the sides and bottom for a fluffy outline.
    add(Offset(14, body.center.dy + 6), 18);
    add(Offset(w - 14, body.center.dy), 20);
    for (final x in [0.3, 0.62]) {
      add(Offset(w * x, body.bottom - 6), 20);
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cloud = cloudPath(size);
    final x = (size.width * tailX).clamp(30.0, size.width - 30);
    final puffs = Path();
    if (tailUp) {
      puffs.addOval(Rect.fromCircle(center: Offset(x, 26), radius: 8));
      puffs.addOval(Rect.fromCircle(center: Offset(x, 8), radius: 5));
    } else {
      puffs.addOval(Rect.fromCircle(center: Offset(x, size.height - 20), radius: 8));
      puffs.addOval(Rect.fromCircle(center: Offset(x, size.height - 5), radius: 5));
    }
    final all = Path.combine(PathOperation.union, cloud, puffs);
    canvas.drawShadow(all, const Color(0xFF1A2440), 10, false);
    canvas.drawPath(
      all,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xFFEAF2FC)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      all,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFFBFD3EE),
    );
  }

  @override
  bool shouldRepaint(CloudShapePainter old) => old.tailUp != tailUp || old.tailX != tailX;
}
