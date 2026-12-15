import 'dart:ui';

enum GamePhase {
  menu,
  ready,
  aiming,
  airborne,
  panning,
  gameOver,
}

class Pillar {
  Pillar({
    required this.index,
    required this.baseX,
    required this.width,
    required this.baseTopY,
    required this.perfectRadius,
    this.moveAmpX = 0.0,
    this.moveAmpY = 0.0,
    this.moveSpeed = 0.0,
    this.movePhase = 0.0,
  })  : x = baseX,
        topY = baseTopY;

  final int index;
  final double baseX;
  final double width;
  final double baseTopY;
  final double perfectRadius;
  final double moveAmpX;
  final double moveAmpY;
  final double moveSpeed;
  final double movePhase;

  double x;
  double topY;
  double landingGlow = 0.0;

  bool get isMoving => moveAmpX > 0.0 || moveAmpY > 0.0;
  double get centerX => x + width / 2;
  double get right => x + width;
}

class DustParticle {
  DustParticle({
    required this.x,
    required this.y,
    required this.radius,
    required this.speedX,
    required this.speedY,
    required this.opacity,
  });

  double x;
  double y;
  double radius;
  double speedX;
  double speedY;
  double opacity;
}

class BackgroundPillar {
  BackgroundPillar({
    required this.x,
    required this.width,
    required this.topY,
    required this.opacity,
  });

  double x;
  double width;
  double topY;
  double opacity;
}

class RippleEffect {
  RippleEffect({
    required this.x,
    required this.y,
    required this.maxRadius,
    required this.color,
    this.progress = 0.0,
  });

  final double x;
  final double y;
  final double maxRadius;
  final Color color;
  double progress;
}

class FloatingFeedback {
  FloatingFeedback({
    required this.x,
    required this.y,
    required this.text,
    required this.color,
    this.progress = 0.0,
  });

  final double x;
  final double y;
  final String text;
  final Color color;
  double progress;
}

class TrailPoint {
  TrailPoint({
    required this.x,
    required this.y,
    required this.size,
    this.life = 1.0,
  });

  final double x;
  final double y;
  final double size;
  double life;
}

class BurstParticle {
  BurstParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.radius,
    this.life = 1.0,
  });

  double x;
  double y;
  double vx;
  double vy;
  final double radius;
  double life;
}

class LightBeam {
  LightBeam({
    required this.x,
    required this.y,
    required this.width,
    required this.color,
    this.life = 1.0,
  });

  final double x;
  final double y;
  final double width;
  final Color color;
  double life;
}

class ShootingStar {
  ShootingStar({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.length,
    this.life = 1.0,
  });

  double x;
  double y;
  final double vx;
  final double vy;
  final double length;
  double life;
}

class WeatherParticle {
  WeatherParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.opacity,
    required this.phase,
  });

  double x;
  double y;
  double vx;
  double vy;
  final double size;
  final double opacity;
  double phase;
}

class Firefly {
  Firefly({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.radius,
    required this.phase,
  });

  double x;
  double y;
  double vx;
  double vy;
  final double radius;
  double phase;
}

class SkyBird {
  SkyBird({
    required this.x,
    required this.y,
    required this.speed,
    required this.wingSpan,
    required this.phase,
  });

  double x;
  double y;
  final double speed;
  final double wingSpan;
  double phase;
}

class SkyWave {
  SkyWave({
    required this.color,
    this.progress = 0.0,
  });

  final Color color;
  double progress;
}
