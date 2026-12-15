import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';
import 'monohop_engine.dart';

class MonohopPainter extends CustomPainter {
  MonohopPainter({required this.engine}) : super(repaint: engine);

  final MonohopEngine engine;

  @override
  void paint(Canvas canvas, Size size) {
    final palette = engine.activePalette;

    _paintSky(canvas, size, palette.skyTop, palette.skyBottom);
    _paintSunHalo(canvas, size, palette.accentColor);
    _paintMountains(canvas, size, palette.pillarBodyTop, palette.skyBottom);
    _paintBirds(canvas, palette.hudTextColor);
    _paintShootingStars(canvas, palette.hudTextColor);
    _paintSkyWaves(canvas, size);

    canvas.save();
    final zoom = engine.focusZoom;
    if ((zoom - 1.0).abs() > 0.0005) {
      final pivotX = size.width * 0.25;
      final pivotY = size.height * 0.6;
      canvas.translate(pivotX, pivotY);
      canvas.scale(zoom, zoom);
      canvas.translate(-pivotX, -pivotY);
    }
    canvas.translate(
      engine.shakeOffset.dx,
      engine.shakeOffset.dy + engine.cameraY,
    );

    _paintBackgroundPillars(
      canvas,
      size,
      palette.pillarBodyTop,
      palette.skyBottom,
    );
    _paintParticles(canvas, palette.particleColor);
    _paintWeather(canvas, palette.particleColor, palette.accentColor);
    _paintFireflies(canvas, palette.accentColor);
    _paintLightBeams(canvas);
    _paintPillars(canvas, size);
    _paintRipples(canvas);
    _paintTrajectory(canvas, palette.hudTextColor);
    _paintTethers(canvas, palette.targetRing);
    _paintAimFocusRing(canvas, palette.targetRing);
    _paintStreakAura(canvas, palette.accentColor);
    _paintTrail(canvas, palette.blockColor);
    _paintBurstParticles(canvas, palette.particleColor);
    _paintBlock(canvas, palette.blockColor, palette.hudTextColor);
    _paintFeedbacks(canvas);

    canvas.restore();

    _paintVignette(canvas, size);
  }

  void _paintSky(Canvas canvas, Size size, Color top, Color bottom) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [top, bottom],
      ).createShader(rect);
    canvas.drawRect(rect, paint);
  }

  void _paintSunHalo(Canvas canvas, Size size, Color accentColor) {
    final center = Offset(
      size.width * 0.78,
      size.height * 0.24,
    );
    final radius = size.height * 0.24;
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accentColor.withValues(alpha: 0.28),
          accentColor.withValues(alpha: 0.08),
          accentColor.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, haloPaint);

    final corePaint = Paint()..color = accentColor.withValues(alpha: 0.22);
    canvas.drawCircle(center, size.height * 0.055, corePaint);
  }

  void _paintMountains(
    Canvas canvas,
    Size size,
    Color ridgeColor,
    Color fadeColor,
  ) {
    final camShift = engine.cameraX * 0.08;
    for (int layer = 0; layer < 2; layer++) {
      final path = Path()..moveTo(0, size.height);
      final baseY = size.height * (layer == 0 ? 0.62 : 0.72);
      final amp = size.height * (layer == 0 ? 0.11 : 0.08);
      final freq = layer == 0 ? 0.0045 : 0.007;
      final shift = camShift * (layer == 0 ? 0.6 : 1.0) + layer * 140.0;

      for (double x = 0; x <= size.width + 24; x += 24) {
        final y = baseY -
            sin((x + shift) * freq) * amp -
            cos((x + shift) * freq * 1.9) * (amp * 0.45);
        path.lineTo(x, y);
      }
      path.lineTo(size.width, size.height);
      path.close();

      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            ridgeColor.withValues(alpha: layer == 0 ? 0.09 : 0.13),
            fadeColor.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size);
      canvas.drawPath(path, paint);
    }
  }

  void _paintBirds(Canvas canvas, Color color) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;

    for (final b in engine.birds) {
      final flap = sin(b.phase) * b.wingSpan * 0.38;
      final path = Path()
        ..moveTo(b.x - b.wingSpan, b.y + flap)
        ..quadraticBezierTo(b.x - b.wingSpan * 0.4, b.y - flap * 0.4, b.x, b.y)
        ..quadraticBezierTo(
          b.x + b.wingSpan * 0.4,
          b.y - flap * 0.4,
          b.x + b.wingSpan,
          b.y + flap,
        );
      canvas.drawPath(path, paint);
    }
  }

  void _paintSkyWaves(Canvas canvas, Size size) {
    for (final w in engine.skyWaves) {
      final x = size.width * (1.2 - w.progress * 1.4);
      final bandWidth = size.width * 0.38;
      final alpha = sin(w.progress * pi) * 0.16;
      final rect = Rect.fromLTWH(x - bandWidth / 2, 0, bandWidth, size.height);
      final paint = Paint()
        ..shader = LinearGradient(
          colors: [
            w.color.withValues(alpha: 0.0),
            w.color.withValues(alpha: alpha),
            w.color.withValues(alpha: 0.0),
          ],
        ).createShader(rect);
      canvas.drawRect(rect, paint);
    }
  }

  void _paintVignette(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.95,
        colors: [
          Colors.transparent,
          Colors.black.withValues(alpha: 0.16),
        ],
        stops: const [0.55, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, paint);
  }

  void _paintShootingStars(Canvas canvas, Color color) {
    for (final s in engine.shootingStars) {
      final len = sqrt(s.vx * s.vx + s.vy * s.vy);
      if (len <= 0) {
        continue;
      }
      final dx = (s.vx / len) * s.length;
      final dy = (s.vy / len) * s.length;
      final start = Offset(s.x, s.y);
      final end = Offset(s.x - dx, s.y - dy);
      final alpha = s.life.clamp(0.0, 1.0) * 0.75;
      final paint = Paint()
        ..shader = LinearGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromPoints(start, end))
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(start, end, paint);
    }
  }

  void _paintBackgroundPillars(
    Canvas canvas,
    Size size,
    Color bodyColor,
    Color fadeColor,
  ) {
    for (final bg in engine.bgPillars) {
      final rect = Rect.fromLTWH(
        bg.x,
        bg.topY,
        bg.width,
        size.height - bg.topY,
      );
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            bodyColor.withValues(alpha: bg.opacity),
            fadeColor.withValues(alpha: 0.0),
          ],
        ).createShader(rect);
      canvas.drawRect(rect, paint);
    }
  }

  void _paintParticles(Canvas canvas, Color color) {
    final paint = Paint();
    for (final p in engine.particles) {
      paint.color = color.withValues(alpha: p.opacity);
      canvas.drawCircle(Offset(p.x, p.y), p.radius, paint);
    }
  }

  void _paintWeather(Canvas canvas, Color particleColor, Color accentColor) {
    final paletteIndex = engine.currentPaletteIndex;
    final isRain = paletteIndex == 2;
    final isEmber = paletteIndex >= 3;
    final paint = Paint();

    for (final w in engine.weather) {
      if (isRain) {
        paint
          ..color = particleColor.withValues(alpha: w.opacity * 0.75)
          ..strokeWidth = 1.0
          ..style = PaintingStyle.stroke;
        canvas.drawLine(
          Offset(w.x, w.y),
          Offset(w.x - 3.5 * engine.unitScale, w.y + 11.0 * engine.unitScale),
          paint,
        );
      } else if (isEmber) {
        paint
          ..color = accentColor.withValues(
            alpha: (w.opacity * (0.6 + 0.4 * sin(w.phase))).clamp(0.0, 1.0),
          )
          ..style = PaintingStyle.fill;
        canvas.drawCircle(Offset(w.x, w.y), w.size * 0.65, paint);
      } else {
        paint
          ..color = particleColor.withValues(alpha: w.opacity * 0.85)
          ..style = PaintingStyle.fill;
        canvas.save();
        canvas.translate(w.x, w.y);
        canvas.rotate(sin(w.phase) * 0.6);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: w.size * 1.4,
            height: w.size * 0.75,
          ),
          paint,
        );
        canvas.restore();
      }
    }
  }

  void _paintFireflies(Canvas canvas, Color color) {
    final paint = Paint();
    for (final f in engine.fireflies) {
      final pulse = 0.25 + 0.75 * (0.5 + 0.5 * sin(f.phase));
      paint.color = color.withValues(alpha: pulse * 0.45);
      canvas.drawCircle(Offset(f.x, f.y), f.radius * 2.2, paint);
      paint.color = color.withValues(alpha: pulse * 0.85);
      canvas.drawCircle(Offset(f.x, f.y), f.radius * 0.7, paint);
    }
  }

  void _paintLightBeams(Canvas canvas) {
    final camX = engine.cameraX;
    for (final beam in engine.lightBeams) {
      final screenX = beam.x - camX;
      final height = 220.0 * engine.unitScale;
      final rect = Rect.fromLTWH(
        screenX - beam.width / 2,
        beam.y - height,
        beam.width,
        height,
      );
      final alpha = beam.life.clamp(0.0, 1.0) * 0.28;
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            beam.color.withValues(alpha: alpha),
            beam.color.withValues(alpha: 0.0),
          ],
        ).createShader(rect);
      canvas.drawRect(rect, paint);
    }
  }

  void _paintPillars(Canvas canvas, Size size) {
    final palette = engine.activePalette;
    final camX = engine.cameraX;
    final pulse = engine.targetPulse;

    for (final pillar in engine.pillars) {
      final screenX = pillar.x - camX;
      if (screenX + pillar.width < -60 || screenX > size.width + 60) {
        continue;
      }

      if (pillar.isMoving) {
        final trackPaint = Paint()
          ..color = palette.targetRing.withValues(alpha: 0.22)
          ..strokeWidth = 1.4
          ..style = PaintingStyle.stroke;
        if (pillar.moveAmpY > 0) {
          final cx = screenX + pillar.width / 2;
          canvas.drawLine(
            Offset(cx, pillar.baseTopY - pillar.moveAmpY),
            Offset(cx, pillar.baseTopY + pillar.moveAmpY),
            trackPaint,
          );
        } else if (pillar.moveAmpX > 0) {
          final baseScreenCenter = pillar.baseX + pillar.width / 2 - camX;
          canvas.drawLine(
            Offset(baseScreenCenter - pillar.moveAmpX, pillar.topY - 6.0),
            Offset(baseScreenCenter + pillar.moveAmpX, pillar.topY - 6.0),
            trackPaint,
          );
        }
      }

      final bodyRect = Rect.fromLTWH(
        screenX,
        pillar.topY,
        pillar.width,
        size.height - pillar.topY + 60,
      );

      final bodyPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.72, 1.0],
          colors: [
            palette.pillarBodyTop,
            palette.pillarBodyBottom,
            palette.skyBottom.withValues(alpha: 0.25),
          ],
        ).createShader(bodyRect);
      canvas.drawRect(bodyRect, bodyPaint);

      final capRect = Rect.fromLTWH(screenX, pillar.topY, pillar.width, 8.0);
      final capPaint = Paint()..color = palette.pillarTop;
      canvas.drawRect(capRect, capPaint);

      if (pillar.landingGlow > 0.0) {
        final glowPaint = Paint()
          ..color = palette.targetRing.withValues(alpha: pillar.landingGlow * 0.48)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);
        canvas.drawRect(
          Rect.fromLTWH(screenX - 2.0, pillar.topY - 2.0, pillar.width + 4.0, 10.0),
          glowPaint,
        );
      }

      final centerX = screenX + pillar.width / 2;
      final ringCenter = Offset(centerX, pillar.topY + 4.0);
      final isNext = pillar.index == engine.currentPillarIndex + 1;
      final pulseScale = isNext ? (1.0 + 0.14 * pulse) : 1.0;

      final outerRingPaint = Paint()
        ..color = palette.targetRing.withValues(
          alpha: isNext ? 0.7 + 0.25 * pulse : 0.75,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawOval(
        Rect.fromCenter(
          center: ringCenter,
          width: pillar.perfectRadius * 2 * pulseScale,
          height: 5.5 * pulseScale,
        ),
        outerRingPaint,
      );

      final innerDotPaint = Paint()
        ..color = palette.targetRing.withValues(alpha: 0.9);
      canvas.drawOval(
        Rect.fromCenter(center: ringCenter, width: 5.0, height: 2.2),
        innerDotPaint,
      );
    }
  }

  void _paintRipples(Canvas canvas) {
    final camX = engine.cameraX;
    for (final ripple in engine.ripples) {
      final radius = 8.0 + (ripple.maxRadius - 8.0) * ripple.progress;
      final alpha = (1.0 - ripple.progress).clamp(0.0, 1.0) * 0.75;
      final paint = Paint()
        ..color = ripple.color.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4 * (1.0 - ripple.progress * 0.5);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(ripple.x - camX, ripple.y + 3.0),
          width: radius * 2.0,
          height: radius * 0.45,
        ),
        paint,
      );
    }
  }

  void _paintTrajectory(Canvas canvas, Color dotColor) {
    final points = engine.predictTrajectory();
    if (points.isEmpty) {
      return;
    }
    final camX = engine.cameraX;
    final paint = Paint();
    for (int i = 0; i < points.length; i++) {
      final t = i / points.length;
      final alpha = (1.0 - t * 0.75) * 0.85;
      final radius = (3.2 - t * 1.4) * engine.unitScale;
      paint.color = dotColor.withValues(alpha: alpha);
      canvas.drawCircle(
        Offset(points[i].dx - camX, points[i].dy),
        radius,
        paint,
      );
    }
  }

  void _paintTethers(Canvas canvas, Color color) {
    if (engine.phase != GamePhase.aiming || !engine.hasValidAim) {
      return;
    }
    final pillar = engine.currentPillar;
    if (pillar == null) {
      return;
    }
    final camX = engine.cameraX;
    final ratio = engine.pullRatio;
    final screenBlockX = engine.blockX - camX;
    final blockTopY = engine.blockY - engine.blockSize * engine.blockScaleY;
    final blockHalfW = (engine.blockSize * engine.blockScaleX) * 0.4;

    final leftAnchor = Offset(pillar.x - camX + 6.0, pillar.topY + 2.0);
    final rightAnchor = Offset(pillar.right - camX - 6.0, pillar.topY + 2.0);
    final leftBlock = Offset(screenBlockX - blockHalfW, blockTopY + 4.0);
    final rightBlock = Offset(screenBlockX + blockHalfW, blockTopY + 4.0);

    final paint = Paint()
      ..color = color.withValues(alpha: 0.25 + 0.55 * ratio)
      ..strokeWidth = 1.4 + 0.8 * ratio
      ..style = PaintingStyle.stroke;

    canvas.drawLine(leftAnchor, leftBlock, paint);
    canvas.drawLine(rightAnchor, rightBlock, paint);
  }

  void _paintAimFocusRing(Canvas canvas, Color color) {
    if (engine.phase != GamePhase.aiming || !engine.hasValidAim) {
      return;
    }
    final screenX = engine.blockX - engine.cameraX;
    final screenY = engine.blockY - engine.blockSize * 0.5;
    final ratio = engine.pullRatio;
    final radius = engine.blockSize * (1.55 - 0.55 * ratio);
    final paint = Paint()
      ..color = color.withValues(alpha: 0.22 + 0.35 * ratio)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawCircle(Offset(screenX, screenY), radius, paint);
  }

  void _paintStreakAura(Canvas canvas, Color color) {
    if (engine.streak < 3 || engine.phase == GamePhase.gameOver) {
      return;
    }
    final screenX = engine.blockX - engine.cameraX;
    final screenY = engine.blockY - engine.blockSize * 0.5;
    final pulse = 0.5 + 0.5 * sin(engine.idleTime * 4.2);
    final radius = engine.blockSize * (0.95 + 0.22 * pulse);
    final paint = Paint()
      ..color = color.withValues(alpha: 0.16 + 0.14 * pulse)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(Offset(screenX, screenY), radius, paint);
  }

  void _paintTrail(Canvas canvas, Color blockColor) {
    if (engine.trail.isEmpty) {
      return;
    }
    final camX = engine.cameraX;
    final paint = Paint();
    for (final point in engine.trail) {
      final s = point.size * point.life;
      paint.color = blockColor.withValues(alpha: point.life * 0.28);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(point.x - camX, point.y),
            width: s,
            height: s,
          ),
          const Radius.circular(3.0),
        ),
        paint,
      );
    }
  }

  void _paintBurstParticles(Canvas canvas, Color color) {
    if (engine.bursts.isEmpty) {
      return;
    }
    final camX = engine.cameraX;
    final paint = Paint();
    for (final b in engine.bursts) {
      paint.color = color.withValues(alpha: b.life.clamp(0.0, 1.0) * 0.75);
      canvas.drawCircle(
        Offset(b.x - camX, b.y),
        b.radius * (0.4 + 0.6 * b.life),
        paint,
      );
    }
  }

  void _paintBlock(Canvas canvas, Color blockColor, Color eyeColor) {
    final screenX = engine.blockX - engine.cameraX;
    final screenY = engine.blockY;
    final size = engine.blockSize;

    final scaledW = size * engine.blockScaleX;
    final scaledH = size * engine.blockScaleY;

    if (engine.phase == GamePhase.menu ||
        engine.phase == GamePhase.ready ||
        engine.phase == GamePhase.aiming) {
      final shadowPaint = Paint()
        ..color = Colors.black.withValues(alpha: 0.16);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(screenX, screenY + 2.0),
          width: scaledW * 0.9,
          height: 4.5,
        ),
        shadowPaint,
      );
    }

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        screenX - scaledW / 2,
        screenY - scaledH,
        scaledW,
        scaledH,
      ),
      const Radius.circular(3.5),
    );
    final paint = Paint()..color = blockColor;
    canvas.drawRRect(rect, paint);

    final look = engine.eyeLookOffset;
    final blink = engine.blinkAmount;
    final eyeHeight = (2.8 * engine.unitScale) * (1.0 - blink * 0.85);
    final eyeWidth = 2.4 * engine.unitScale;
    final eyeY = screenY - scaledH * 0.45 + look.dy;
    final eyeSpacing = scaledW * 0.19;
    final eyePaint = Paint()..color = eyeColor.withValues(alpha: 0.9);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(screenX - eyeSpacing + look.dx, eyeY),
        width: eyeWidth,
        height: eyeHeight.clamp(0.5, 4.0),
      ),
      eyePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(screenX + eyeSpacing + look.dx, eyeY),
        width: eyeWidth,
        height: eyeHeight.clamp(0.5, 4.0),
      ),
      eyePaint,
    );
  }

  void _paintFeedbacks(Canvas canvas) {
    final camX = engine.cameraX;
    for (final fb in engine.feedbacks) {
      final alpha = (1.0 - fb.progress).clamp(0.0, 1.0);
      final yOffset = fb.progress * 32.0;
      final painter = TextPainter(
        text: TextSpan(
          text: fb.text,
          style: TextStyle(
            color: fb.color.withValues(alpha: alpha),
            fontSize: 13.0 * engine.unitScale,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(fb.x - camX - painter.width / 2, fb.y - yOffset),
      );
    }
  }

  @override
  bool shouldRepaint(covariant MonohopPainter oldDelegate) => true;
}
