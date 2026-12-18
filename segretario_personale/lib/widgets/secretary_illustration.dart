import 'package:flutter/material.dart';

import '../theme.dart';

/// Illustrazione geometrica del "segretario digitale", disegnata via codice.
class SecretaryIllustration extends StatelessWidget {
  final double size;
  const SecretaryIllustration({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.85, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutBack,
      builder: (context, v, child) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.scale(scale: v, child: child),
      ),
      child: CustomPaint(size: Size.square(size), painter: _SecretaryPainter()),
    );
  }
}

class _SecretaryPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;

    // Alone luminoso di sfondo.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [AppColors.accent.withAlpha(90), Colors.transparent],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    // Anelli concentrici sottili.
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withAlpha(28);
    canvas.drawCircle(c, r * 0.82, ring);
    canvas.drawCircle(c, r * 0.62, ring);

    // Disco interno.
    final disc = Rect.fromCircle(center: c, radius: r * 0.62);
    canvas.drawCircle(c, r * 0.62, Paint()..color = AppColors.surface);

    // Busto (ritagliato nel disco).
    canvas.save();
    canvas.clipPath(Path()..addOval(disc));
    final body = RRect.fromRectAndCorners(
      Rect.fromCenter(center: Offset(c.dx, c.dy + r * 0.44), width: r * 0.86, height: r * 0.6),
      topLeft: Radius.circular(r * 0.42),
      topRight: Radius.circular(r * 0.42),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.accent, Color(0xFF004FA3)],
        ).createShader(body.outerRect),
    );
    // Colletto/cravatta stilizzata.
    final tie = Path()
      ..moveTo(c.dx, c.dy + r * 0.2)
      ..lineTo(c.dx - r * 0.06, c.dy + r * 0.3)
      ..lineTo(c.dx, c.dy + r * 0.55)
      ..lineTo(c.dx + r * 0.06, c.dy + r * 0.3)
      ..close();
    canvas.drawPath(tie, Paint()..color = Colors.white);
    canvas.restore();

    // Testa.
    final headC = Offset(c.dx, c.dy - r * 0.1);
    canvas.drawCircle(headC, r * 0.2, Paint()..color = Colors.white);

    // Cuffia (arco + microfono).
    final headset = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.04
      ..strokeCap = StrokeCap.round
      ..color = AppColors.accent;
    canvas.drawArc(Rect.fromCircle(center: headC, radius: r * 0.27), 3.14159, 3.14159, false, headset);
    canvas.drawCircle(headC.translate(-r * 0.27, r * 0.02), r * 0.05, Paint()..color = AppColors.accent);
    canvas.drawCircle(headC.translate(r * 0.27, r * 0.02), r * 0.05, Paint()..color = AppColors.accent);
    final mic = Path()
      ..moveTo(headC.dx + r * 0.27, headC.dy + r * 0.04)
      ..quadraticBezierTo(headC.dx + r * 0.27, headC.dy + r * 0.24, headC.dx + r * 0.08, headC.dy + r * 0.24);
    canvas.drawPath(mic, headset);

    // Badge "spunta" in alto a destra.
    final badgeC = Offset(c.dx + r * 0.62, c.dy - r * 0.62);
    canvas.drawCircle(badgeC, r * 0.14, Paint()..color = AppColors.accent);
    final check = Path()
      ..moveTo(badgeC.dx - r * 0.06, badgeC.dy)
      ..lineTo(badgeC.dx - r * 0.015, badgeC.dy + r * 0.05)
      ..lineTo(badgeC.dx + r * 0.07, badgeC.dy - r * 0.05);
    canvas.drawPath(
      check,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.035
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white,
    );

    // Puntini decorativi.
    final dot = Paint()..color = Colors.white.withAlpha(70);
    canvas.drawCircle(Offset(c.dx - r * 0.78, c.dy + r * 0.2), 3, dot);
    canvas.drawCircle(Offset(c.dx + r * 0.8, c.dy + r * 0.35), 2.5, dot);
    canvas.drawCircle(Offset(c.dx - r * 0.55, c.dy - r * 0.72), 2, dot);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
