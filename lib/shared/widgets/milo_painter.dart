import 'dart:math' as math;
import 'package:flutter/material.dart';

enum MiloMood { happy, worried, excited }

class MiloWidget extends StatefulWidget {
  final double size;
  final MiloMood mood;
  final int skinId;
  final bool animate;

  const MiloWidget({
    super.key,
    this.size = 120,
    this.mood = MiloMood.happy,
    this.skinId = 0,
    this.animate = true,
  });

  @override
  State<MiloWidget> createState() => _MiloWidgetState();
}

class _MiloWidgetState extends State<MiloWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _floatAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );
    _floatAnimation = Tween<double>(begin: 0, end: -6).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    if (widget.animate) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.animate) {
      return CustomPaint(
        size: Size(widget.size, widget.size),
        painter: MiloPainter(mood: widget.mood, skinId: widget.skinId),
      );
    }
    return AnimatedBuilder(
      animation: _floatAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _floatAnimation.value),
          child: CustomPaint(
            size: Size(widget.size, widget.size),
            painter: MiloPainter(mood: widget.mood, skinId: widget.skinId),
          ),
        );
      },
    );
  }
}

class MiloPainter extends CustomPainter {
  final MiloMood mood;
  final int skinId;

  const MiloPainter({this.mood = MiloMood.happy, this.skinId = 0});

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width;
    final Offset center = Offset(s / 2, s / 2);

    _drawBody(canvas, size, center, s);
    _drawEars(canvas, size, center, s);
    _drawFace(canvas, size, center, s);

    // Skin-specific overlays
    switch (skinId) {
      case 1:
        _drawSpaceHelmet(canvas, size, center, s);
        break;
      case 2:
        _drawChefHat(canvas, size, center, s);
        break;
      case 3:
        _drawNinjaMask(canvas, size, center, s);
        break;
    }

    // Mood-specific expressions
    switch (mood) {
      case MiloMood.happy:
        _drawHappyMood(canvas, size, center, s);
        break;
      case MiloMood.worried:
        _drawWorriedMood(canvas, size, center, s);
        break;
      case MiloMood.excited:
        _drawExcitedMood(canvas, size, center, s);
        break;
    }

    // Dollar sign on belly
    _drawDollarSign(canvas, center, s);
  }

  void _drawBody(Canvas canvas, Size size, Offset center, double s) {
    // White body circle
    final bodyPaint = Paint()..color = Colors.white;
    canvas.drawCircle(center, s * 0.42, bodyPaint);

    // Soft shadow/shading
    final shadePaint = Paint()
      ..color = Colors.grey.withAlpha(30)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(Offset(center.dx, center.dy + s * 0.05), s * 0.4, shadePaint);
  }

  void _drawEars(Canvas canvas, Size size, Offset center, double s) {
    final blackPaint = Paint()..color = const Color(0xFF1A1A1A);
    final darkGrayPaint = Paint()..color = const Color(0xFF3A3A3A);

    // Left ear
    final leftEarCenter = Offset(center.dx - s * 0.28, center.dy - s * 0.36);
    canvas.drawCircle(leftEarCenter, s * 0.13, blackPaint);
    canvas.drawCircle(leftEarCenter, s * 0.07, darkGrayPaint);

    // Right ear
    final rightEarCenter = Offset(center.dx + s * 0.28, center.dy - s * 0.36);
    canvas.drawCircle(rightEarCenter, s * 0.13, blackPaint);
    canvas.drawCircle(rightEarCenter, s * 0.07, darkGrayPaint);
  }

  void _drawFace(Canvas canvas, Size size, Offset center, double s) {
    final blackPaint = Paint()..color = const Color(0xFF1A1A1A);
    final whitePaint = Paint()..color = Colors.white;
    final pinkPaint = Paint()..color = const Color(0xFFFFB3C6).withAlpha(180);
    final glossPaint = Paint()..color = Colors.white.withAlpha(220);

    // Eye patches (black ellipses)
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx - s * 0.14, center.dy - s * 0.08),
        width: s * 0.22,
        height: s * 0.2,
      ),
      blackPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx + s * 0.14, center.dy - s * 0.08),
        width: s * 0.22,
        height: s * 0.2,
      ),
      blackPaint,
    );

    // White inner eyes
    canvas.drawCircle(
        Offset(center.dx - s * 0.14, center.dy - s * 0.08), s * 0.07, whitePaint);
    canvas.drawCircle(
        Offset(center.dx + s * 0.14, center.dy - s * 0.08), s * 0.07, whitePaint);

    // Pupils
    canvas.drawCircle(
        Offset(center.dx - s * 0.13, center.dy - s * 0.08), s * 0.045, blackPaint);
    canvas.drawCircle(
        Offset(center.dx + s * 0.15, center.dy - s * 0.08), s * 0.045, blackPaint);

    // Glossy shine dots
    canvas.drawCircle(
        Offset(center.dx - s * 0.11, center.dy - s * 0.11), s * 0.018, glossPaint);
    canvas.drawCircle(
        Offset(center.dx + s * 0.17, center.dy - s * 0.11), s * 0.018, glossPaint);

    // Pink blush cheeks
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx - s * 0.22, center.dy + s * 0.04),
        width: s * 0.18,
        height: s * 0.1,
      ),
      pinkPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx + s * 0.22, center.dy + s * 0.04),
        width: s * 0.18,
        height: s * 0.1,
      ),
      pinkPaint,
    );

    // Nose
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + s * 0.05),
        width: s * 0.07,
        height: s * 0.045,
      ),
      blackPaint,
    );
  }

  void _drawHappyMood(Canvas canvas, Size size, Offset center, double s) {
    // Wide curved smile
    final smilePaint = Paint()
      ..color = const Color(0xFF1A1A1A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.025
      ..strokeCap = StrokeCap.round;

    final smilePath = Path();
    smilePath.moveTo(center.dx - s * 0.1, center.dy + s * 0.1);
    smilePath.quadraticBezierTo(
      center.dx, center.dy + s * 0.2,
      center.dx + s * 0.1, center.dy + s * 0.1,
    );
    canvas.drawPath(smilePath, smilePaint);

    // Sparkle dots near eyes
    final sparklePaint = Paint()..color = const Color(0xFFFBBF24);
    canvas.drawCircle(Offset(center.dx - s * 0.29, center.dy - s * 0.18), s * 0.02, sparklePaint);
    canvas.drawCircle(Offset(center.dx - s * 0.24, center.dy - s * 0.24), s * 0.015, sparklePaint);
    canvas.drawCircle(Offset(center.dx + s * 0.29, center.dy - s * 0.18), s * 0.02, sparklePaint);
    canvas.drawCircle(Offset(center.dx + s * 0.24, center.dy - s * 0.24), s * 0.015, sparklePaint);
  }

  void _drawWorriedMood(Canvas canvas, Size size, Offset center, double s) {
    // Flat/downturned mouth
    final mouthPaint = Paint()
      ..color = const Color(0xFF1A1A1A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.025
      ..strokeCap = StrokeCap.round;

    final mouthPath = Path();
    mouthPath.moveTo(center.dx - s * 0.08, center.dy + s * 0.14);
    mouthPath.quadraticBezierTo(
      center.dx, center.dy + s * 0.1,
      center.dx + s * 0.08, center.dy + s * 0.14,
    );
    canvas.drawPath(mouthPath, mouthPaint);

    // Sweat drop above head
    final sweatPaint = Paint()..color = const Color(0xFF60A5FA).withAlpha(200);
    final sweatPath = Path();
    final dropX = center.dx + s * 0.18;
    final dropY = center.dy - s * 0.42;
    sweatPath.moveTo(dropX, dropY - s * 0.06);
    sweatPath.quadraticBezierTo(
      dropX + s * 0.03, dropY,
      dropX, dropY + s * 0.04,
    );
    sweatPath.quadraticBezierTo(
      dropX - s * 0.03, dropY,
      dropX, dropY - s * 0.06,
    );
    canvas.drawPath(sweatPath, sweatPaint);

    // Worried eyebrows
    final browPaint = Paint()
      ..color = const Color(0xFF1A1A1A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.025
      ..strokeCap = StrokeCap.round;

    final leftBrowPath = Path();
    leftBrowPath.moveTo(center.dx - s * 0.2, center.dy - s * 0.19);
    leftBrowPath.lineTo(center.dx - s * 0.08, center.dy - s * 0.22);
    canvas.drawPath(leftBrowPath, browPaint);

    final rightBrowPath = Path();
    rightBrowPath.moveTo(center.dx + s * 0.08, center.dy - s * 0.22);
    rightBrowPath.lineTo(center.dx + s * 0.2, center.dy - s * 0.19);
    canvas.drawPath(rightBrowPath, browPaint);
  }

  void _drawExcitedMood(Canvas canvas, Size size, Offset center, double s) {
    // Open mouth showing teeth
    final mouthPaint = Paint()..color = const Color(0xFF1A1A1A);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + s * 0.13),
        width: s * 0.2,
        height: s * 0.12,
      ),
      mouthPaint,
    );
    // Teeth
    final teethPaint = Paint()..color = Colors.white;
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + s * 0.12),
        width: s * 0.16,
        height: s * 0.04,
      ),
      teethPaint,
    );

    // Arms raised (small oval blobs)
    final armPaint = Paint()..color = Colors.white;
    final armOutline = Paint()
      ..color = const Color(0xFFDDDDDD)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Left arm raised
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx - s * 0.42, center.dy - s * 0.15),
        width: s * 0.15,
        height: s * 0.1,
      ),
      armPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx - s * 0.42, center.dy - s * 0.15),
        width: s * 0.15,
        height: s * 0.1,
      ),
      armOutline,
    );

    // Right arm raised
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx + s * 0.42, center.dy - s * 0.15),
        width: s * 0.15,
        height: s * 0.1,
      ),
      armPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx + s * 0.42, center.dy - s * 0.15),
        width: s * 0.15,
        height: s * 0.1,
      ),
      armOutline,
    );
  }

  void _drawDollarSign(Canvas canvas, Offset center, double s) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: '\$',
        style: TextStyle(
          color: const Color(0xFF7C3AED).withAlpha(180),
          fontSize: s * 0.13,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(center.dx - textPainter.width / 2, center.dy + s * 0.18),
    );
  }

  // ─── SKINS ────────────────────────────────────────────────────────────────

  void _drawSpaceHelmet(Canvas canvas, Size size, Offset center, double s) {
    // Outer helmet glass (semi-transparent circle)
    final helmetPaint = Paint()
      ..color = const Color(0xFF60A5FA).withAlpha(80)
      ..style = PaintingStyle.fill;
    final helmetBorderPaint = Paint()
      ..color = const Color(0xFF60A5FA)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.025;
    canvas.drawCircle(center.translate(0, -s * 0.04), s * 0.35, helmetPaint);
    canvas.drawCircle(center.translate(0, -s * 0.04), s * 0.35, helmetBorderPaint);

    // Helmet shine
    final shinePaint = Paint()
      ..color = Colors.white.withAlpha(100);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx - s * 0.08, center.dy - s * 0.25),
        width: s * 0.1,
        height: s * 0.06,
      ),
      shinePaint,
    );
  }

  void _drawChefHat(Canvas canvas, Size size, Offset center, double s) {
    final hatPaint = Paint()..color = Colors.white;
    final hatBorderPaint = Paint()
      ..color = Colors.grey[300]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Hat brim
    canvas.drawRect(
      Rect.fromLTWH(
        center.dx - s * 0.2, center.dy - s * 0.42,
        s * 0.4, s * 0.07,
      ),
      hatPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        center.dx - s * 0.2, center.dy - s * 0.42,
        s * 0.4, s * 0.07,
      ),
      hatBorderPaint,
    );

    // Hat top puff
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy - s * 0.54),
        width: s * 0.32,
        height: s * 0.26,
      ),
      hatPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy - s * 0.54),
        width: s * 0.32,
        height: s * 0.26,
      ),
      hatBorderPaint,
    );
  }

  void _drawNinjaMask(Canvas canvas, Size size, Offset center, double s) {
    final maskPaint = Paint()..color = const Color(0xFF1A1A1A);

    // Black mask covering lower face
    final maskRect = Rect.fromLTWH(
      center.dx - s * 0.32,
      center.dy + s * 0.01,
      s * 0.64,
      s * 0.22,
    );
    final rrect = RRect.fromRectAndRadius(maskRect, Radius.circular(s * 0.06));
    canvas.drawRRect(rrect, maskPaint);

    // Mask fabric lines
    final linePaint = Paint()
      ..color = const Color(0xFF333333)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(center.dx - s * 0.28, center.dy + s * 0.07),
      Offset(center.dx + s * 0.28, center.dy + s * 0.07),
      linePaint,
    );
    canvas.drawLine(
      Offset(center.dx - s * 0.28, center.dy + s * 0.14),
      Offset(center.dx + s * 0.28, center.dy + s * 0.14),
      linePaint,
    );
  }

  @override
  bool shouldRepaint(MiloPainter oldDelegate) {
    return oldDelegate.mood != mood || oldDelegate.skinId != skinId;
  }
}

// Speech bubble widget
class MiloSpeechBubble extends StatelessWidget {
  final String message;
  final Alignment alignment;

  const MiloSpeechBubble({
    super.key,
    required this.message,
    this.alignment = Alignment.topLeft,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF110225),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF7C3AED).withAlpha(100), width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withAlpha(30),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

// Sparkle painter for celebrations
class SparklePainter extends CustomPainter {
  final double progress;
  final Color color;

  SparklePainter({required this.progress, this.color = const Color(0xFFFBBF24)});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withAlpha((255 * (1 - progress)).toInt());
    final center = Offset(size.width / 2, size.height / 2);
    const numSparkles = 8;
    for (var i = 0; i < numSparkles; i++) {
      final angle = (i / numSparkles) * 2 * math.pi;
      final distance = size.width * 0.4 * progress;
      final x = center.dx + distance * math.cos(angle);
      final y = center.dy + distance * math.sin(angle);
      canvas.drawCircle(Offset(x, y), 3 * (1 - progress), paint);
    }
  }

  @override
  bool shouldRepaint(SparklePainter oldDelegate) => oldDelegate.progress != progress;
}
