import 'package:flutter/material.dart';

/// Minimalist combined "LR" monogram inside a shield/padlock emblem.
/// Drawn purely with [CustomPainter] so it stays sharp at any resolution
/// and adapts automatically to Light (#1E3A5F) and Dark (#60A5FA) themes.
class LockerLogo extends StatelessWidget {
  final double size;
  final bool showContainer;

  const LockerLogo({
    super.key,
    this.size = 36,
    this.showContainer = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final accentFill = isDark ? const Color(0xFF0B1220) : Colors.white;

    final emblem = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _LRShieldPainter(
          primaryColor: primary,
          foregroundColor: accentFill,
          subtleBorderColor: isDark
              ? primary.withOpacity(0.35)
              : primary.withOpacity(0.22),
        ),
      ),
    );

    if (!showContainer) {
      return emblem;
    }

    return Container(
      width: size + 24,
      height: size + 24,
      decoration: BoxDecoration(
        color: primary.withOpacity(isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: primary.withOpacity(isDark ? 0.35 : 0.18),
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: emblem,
    );
  }
}

class _LRShieldPainter extends CustomPainter {
  final Color primaryColor;
  final Color foregroundColor;
  final Color subtleBorderColor;

  const _LRShieldPainter({
    required this.primaryColor,
    required this.foregroundColor,
    required this.subtleBorderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 100.0;
    final offsetX = (size.width - 100 * s) / 2;
    final offsetY = (size.height - 100 * s) / 2;

    canvas.save();
    canvas.translate(offsetX, offsetY);
    canvas.scale(s, s);

    // 1. Minimalist padlock shackle integrated above the shield crown
    final shacklePaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.2
      ..strokeCap = StrokeCap.round;

    final shacklePath = Path()
      ..moveTo(35, 22)
      ..lineTo(35, 16)
      ..arcToPoint(
        const Offset(65, 16),
        radius: const Radius.circular(15),
        clockwise: true,
      )
      ..lineTo(65, 22);
    canvas.drawPath(shacklePath, shacklePaint);

    // 2. Classic geometric shield body
    final shieldPath = Path()
      ..moveTo(50, 15)
      ..lineTo(83, 25)
      ..cubicTo(85, 55, 76, 77, 50, 93)
      ..cubicTo(24, 77, 15, 55, 17, 25)
      ..close();

    final shieldFillPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(shieldPath, shieldFillPaint);

    // Crisp outer rim highlight
    final shieldOutlinePaint = Paint()
      ..color = subtleBorderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawPath(shieldPath, shieldOutlinePaint);

    // Subtle inner shield hairline for a classic crest feel
    final innerShieldPath = Path()
      ..moveTo(50, 22)
      ..lineTo(76, 30)
      ..cubicTo(77.5, 54, 70, 72, 50, 85.5)
      ..cubicTo(30, 72, 22.5, 54, 24, 30)
      ..close();

    final innerBorderPaint = Paint()
      ..color = foregroundColor.withOpacity(0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    canvas.drawPath(innerShieldPath, innerBorderPaint);

    // 3. Combined "LR" monogram (shared spine geometry)
    final monogramPaint = Paint()
      ..color = foregroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // "L" stroke: left vertical stem descending to horizontal base bar
    final lPath = Path()
      ..moveTo(34, 36)
      ..lineTo(34, 65)
      ..lineTo(48, 65);
    canvas.drawPath(lPath, monogramPaint);

    // "R" stroke interlocked with the right end of L's base bar
    final rPath = Path()
      ..moveTo(48, 65)
      ..lineTo(48, 36)
      ..lineTo(59, 36)
      ..arcToPoint(
        const Offset(59, 50.5),
        radius: const Radius.circular(7.25),
        clockwise: true,
      )
      ..lineTo(48, 50.5);
    canvas.drawPath(rPath, monogramPaint);

    // Diagonal leg of "R"
    final rLegPath = Path()
      ..moveTo(56.5, 50.5)
      ..lineTo(65.5, 65);
    canvas.drawPath(rLegPath, monogramPaint);

    // 4. Minimalist keyhole accent beneath the monogram
    final keyholePaint = Paint()
      ..color = foregroundColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(const Offset(50, 73.5), 2.8, keyholePaint);

    final keyholeStem = Path()
      ..moveTo(48.3, 74.8)
      ..lineTo(51.7, 74.8)
      ..lineTo(52.5, 79.8)
      ..lineTo(47.5, 79.8)
      ..close();
    canvas.drawPath(keyholeStem, keyholePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LRShieldPainter oldDelegate) {
    return oldDelegate.primaryColor != primaryColor ||
        oldDelegate.foregroundColor != foregroundColor ||
        oldDelegate.subtleBorderColor != subtleBorderColor;
  }
}
