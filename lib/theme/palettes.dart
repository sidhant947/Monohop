import 'dart:ui';

class GamePalette {
  const GamePalette({
    required this.skyTop,
    required this.skyBottom,
    required this.pillarTop,
    required this.pillarBodyTop,
    required this.pillarBodyBottom,
    required this.blockColor,
    required this.targetRing,
    required this.particleColor,
    required this.accentColor,
    required this.hudTextColor,
  });

  final Color skyTop;
  final Color skyBottom;
  final Color pillarTop;
  final Color pillarBodyTop;
  final Color pillarBodyBottom;
  final Color blockColor;
  final Color targetRing;
  final Color particleColor;
  final Color accentColor;
  final Color hudTextColor;

  static GamePalette lerp(GamePalette a, GamePalette b, double t) {
    final clamped = t.clamp(0.0, 1.0);
    return GamePalette(
      skyTop: Color.lerp(a.skyTop, b.skyTop, clamped)!,
      skyBottom: Color.lerp(a.skyBottom, b.skyBottom, clamped)!,
      pillarTop: Color.lerp(a.pillarTop, b.pillarTop, clamped)!,
      pillarBodyTop: Color.lerp(a.pillarBodyTop, b.pillarBodyTop, clamped)!,
      pillarBodyBottom: Color.lerp(
        a.pillarBodyBottom,
        b.pillarBodyBottom,
        clamped,
      )!,
      blockColor: Color.lerp(a.blockColor, b.blockColor, clamped)!,
      targetRing: Color.lerp(a.targetRing, b.targetRing, clamped)!,
      particleColor: Color.lerp(a.particleColor, b.particleColor, clamped)!,
      accentColor: Color.lerp(a.accentColor, b.accentColor, clamped)!,
      hudTextColor: Color.lerp(a.hudTextColor, b.hudTextColor, clamped)!,
    );
  }
}

const List<GamePalette> monohopPalettes = [
  GamePalette(
    skyTop: Color(0xFF9AC8C1),
    skyBottom: Color(0xFF79ACA6),
    pillarTop: Color(0xFFF5E3B8),
    pillarBodyTop: Color(0xFFD69A8E),
    pillarBodyBottom: Color(0xFF83B2AC),
    blockColor: Color(0xFF282B30),
    targetRing: Color(0xFFFFFFFF),
    particleColor: Color(0xFFFDF8EB),
    accentColor: Color(0xFFF5E3B8),
    hudTextColor: Color(0xFFFFFFFF),
  ),
  GamePalette(
    skyTop: Color(0xFFC5C7C9),
    skyBottom: Color(0xFFE78F93),
    pillarTop: Color(0xFFF495A6),
    pillarBodyTop: Color(0xFFE3788D),
    pillarBodyBottom: Color(0xFFE79599),
    blockColor: Color(0xFF2D2D32),
    targetRing: Color(0xFFFFF5F7),
    particleColor: Color(0xFFFFE6EA),
    accentColor: Color(0xFFFFF0F3),
    hudTextColor: Color(0xFFFFFFFF),
  ),
  GamePalette(
    skyTop: Color(0xFF95ABBD),
    skyBottom: Color(0xFF5E758A),
    pillarTop: Color(0xFF3E4754),
    pillarBodyTop: Color(0xFF353D49),
    pillarBodyBottom: Color(0xFF667C91),
    blockColor: Color(0xFF202328),
    targetRing: Color(0xFFE1EAF2),
    particleColor: Color(0xFFF0F6FC),
    accentColor: Color(0xFFD6E6F2),
    hudTextColor: Color(0xFFFFFFFF),
  ),
  GamePalette(
    skyTop: Color(0xFF4D4747),
    skyBottom: Color(0xFF9E6B6D),
    pillarTop: Color(0xFF332F30),
    pillarBodyTop: Color(0xFF2B2728),
    pillarBodyBottom: Color(0xFF7B5052),
    blockColor: Color(0xFF1F1D1E),
    targetRing: Color(0xFFD8888B),
    particleColor: Color(0xFFFFA8A8),
    accentColor: Color(0xFFF3B3B5),
    hudTextColor: Color(0xFFF7ECEC),
  ),
  GamePalette(
    skyTop: Color(0xFF231317),
    skyBottom: Color(0xFFD11B37),
    pillarTop: Color(0xFF2E141A),
    pillarBodyTop: Color(0xFF3D1119),
    pillarBodyBottom: Color(0xFFB5162E),
    blockColor: Color(0xFF313136),
    targetRing: Color(0xFFFF4D5E),
    particleColor: Color(0xFFFF9E44),
    accentColor: Color(0xFFFF8C5A),
    hudTextColor: Color(0xFFFFFFFF),
  ),
];
