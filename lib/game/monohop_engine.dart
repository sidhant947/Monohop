import 'dart:collection';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/game_models.dart';
import '../services/score_storage.dart';
import '../services/sound_service.dart';
import '../theme/palettes.dart';

class MonohopEngine extends ChangeNotifier {
  MonohopEngine({
    required this._scoreStorage,
    SoundService? soundService,
    Random? random,
    this.enableHaptics = true,
  })  : _soundService = soundService ?? ProceduralSoundService(),
        _random = random ?? Random();

  static const double launchPowerScale = 6.2;

  final ScoreStorage _scoreStorage;
  final SoundService _soundService;
  final Random _random;
  final bool enableHaptics;

  Size _viewport = Size.zero;
  GamePhase _phase = GamePhase.menu;
  bool _zenMode = false;
  int _score = 0;
  int _highScore = 0;
  bool _isNewHighScore = false;
  int _streak = 0;

  double _cameraX = 0.0;
  double _targetCameraX = 0.0;
  double _cameraCushionY = 0.0;
  double _cameraYVel = 0.0;
  double _cameraFollowY = 0.0;
  double _focusZoom = 1.0;

  double _blockX = 0.0;
  double _blockY = 0.0;
  double _vx = 0.0;
  double _vy = 0.0;
  double _blockScaleX = 1.0;
  double _blockScaleY = 1.0;

  double _idleTime = 0.0;
  double _worldPhaseTime = 0.0;
  double _timeScale = 1.0;
  double _hudOpacity = 1.0;
  double _trailTimer = 0.0;
  double _trauma = 0.0;
  Offset _shakeOffset = Offset.zero;

  Offset? _dragStart;
  Offset? _dragCurrent;

  int _currentPillarIndex = 0;
  final List<Pillar> _pillars = [];
  final List<DustParticle> _particles = [];
  final List<BackgroundPillar> _bgPillars = [];
  final List<RippleEffect> _ripples = [];
  final List<FloatingFeedback> _feedbacks = [];
  final List<TrailPoint> _trail = [];
  final List<BurstParticle> _bursts = [];
  final List<LightBeam> _lightBeams = [];
  final List<ShootingStar> _shootingStars = [];
  final List<WeatherParticle> _weather = [];
  final List<Firefly> _fireflies = [];
  final List<SkyBird> _birds = [];
  final List<SkyWave> _skyWaves = [];

  int _currentPaletteIndex = 0;
  int _previousPaletteIndex = 0;
  double _paletteTransition = 1.0;

  double get unitScale =>
      _viewport == Size.zero ? 1.0 : (_viewport.height / 540.0).clamp(0.62, 1.45);
  double get blockSize => 26.0 * unitScale;
  double get gravity => 1280.0 * unitScale;
  double get maxPullDistance => 125.0 * unitScale;
  double get minPullDistance => 12.0 * unitScale;

  double get difficulty => (_score / 50.0).clamp(0.0, 1.0);
  double get targetPulse => 0.5 + 0.5 * sin(_idleTime * 3.6);

  double get blinkAmount {
    final cycle = _idleTime % 3.8;
    if (cycle < 0.14) {
      return sin((cycle / 0.14) * pi);
    }
    return 0.0;
  }

  Offset get eyeLookOffset {
    if (_phase == GamePhase.aiming && hasValidAim) {
      final v = launchVelocity;
      final len = v.distance;
      if (len > 0) {
        return (v / len) * (2.2 * unitScale);
      }
    } else if (_phase == GamePhase.airborne) {
      final v = Offset(_vx, _vy);
      final len = v.distance;
      if (len > 0) {
        return (v / len) * (2.2 * unitScale);
      }
    }
    return Offset(0.8 * unitScale, 0.0);
  }

  Size get viewport => _viewport;
  GamePhase get phase => _phase;
  bool get zenMode => _zenMode;
  bool get isMuted => _soundService.isMuted;
  int get score => _score;
  int get highScore => _highScore;
  bool get isNewHighScore => _isNewHighScore;
  int get streak => _streak;
  double get cameraX => _cameraX;
  double get cameraY => _cameraCushionY + _cameraFollowY;
  double get focusZoom => _focusZoom;
  double get hudOpacity => _hudOpacity;
  double get idleTime => _idleTime;
  int get currentPaletteIndex => _currentPaletteIndex;
  double get blockX => _blockX;
  double get blockY => _blockY;
  double get blockScaleX => _blockScaleX;
  double get blockScaleY => _blockScaleY;
  Offset get shakeOffset => _shakeOffset;
  int get currentPillarIndex => _currentPillarIndex;

  Pillar? get currentPillar {
    for (final p in _pillars) {
      if (p.index == _currentPillarIndex) {
        return p;
      }
    }
    return null;
  }

  late final List<Pillar> _pillarsView = UnmodifiableListView(_pillars);
  late final List<DustParticle> _particlesView =
      UnmodifiableListView(_particles);
  late final List<BackgroundPillar> _bgPillarsView =
      UnmodifiableListView(_bgPillars);
  late final List<RippleEffect> _ripplesView = UnmodifiableListView(_ripples);
  late final List<FloatingFeedback> _feedbacksView =
      UnmodifiableListView(_feedbacks);
  late final List<TrailPoint> _trailView = UnmodifiableListView(_trail);
  late final List<BurstParticle> _burstsView = UnmodifiableListView(_bursts);
  late final List<LightBeam> _lightBeamsView =
      UnmodifiableListView(_lightBeams);
  late final List<ShootingStar> _shootingStarsView =
      UnmodifiableListView(_shootingStars);
  late final List<WeatherParticle> _weatherView =
      UnmodifiableListView(_weather);
  late final List<Firefly> _firefliesView = UnmodifiableListView(_fireflies);
  late final List<SkyBird> _birdsView = UnmodifiableListView(_birds);
  late final List<SkyWave> _skyWavesView = UnmodifiableListView(_skyWaves);

  List<Pillar> get pillars => _pillarsView;
  List<DustParticle> get particles => _particlesView;
  List<BackgroundPillar> get bgPillars => _bgPillarsView;
  List<RippleEffect> get ripples => _ripplesView;
  List<FloatingFeedback> get feedbacks => _feedbacksView;
  List<TrailPoint> get trail => _trailView;
  List<BurstParticle> get bursts => _burstsView;
  List<LightBeam> get lightBeams => _lightBeamsView;
  List<ShootingStar> get shootingStars => _shootingStarsView;
  List<WeatherParticle> get weather => _weatherView;
  List<Firefly> get fireflies => _firefliesView;
  List<SkyBird> get birds => _birdsView;
  List<SkyWave> get skyWaves => _skyWavesView;

  GamePalette get activePalette => GamePalette.lerp(
        monohopPalettes[_previousPaletteIndex],
        monohopPalettes[_currentPaletteIndex],
        _paletteTransition,
      );

  double get pullRatio {
    if (_phase != GamePhase.aiming || _dragStart == null || _dragCurrent == null) {
      return 0.0;
    }
    return (_dragStart! - _dragCurrent!).distance.clamp(0.0, maxPullDistance) /
        maxPullDistance;
  }

  bool get hasValidAim {
    if (_phase != GamePhase.aiming || _dragStart == null || _dragCurrent == null) {
      return false;
    }
    final pull = _dragStart! - _dragCurrent!;
    return pull.distance >= minPullDistance && pull.dx > 10.0 && pull.dy < -10.0;
  }

  Offset get launchVelocity {
    if (!hasValidAim) {
      return Offset.zero;
    }
    final rawPull = _dragStart! - _dragCurrent!;
    final dist = rawPull.distance;
    final clampedDist = dist.clamp(0.0, maxPullDistance);
    final dir = rawPull / dist;
    return dir * (clampedDist * launchPowerScale);
  }

  Future<void> init() async {
    _highScore = await _scoreStorage.loadHighScore();
    notifyListeners();
  }

  void setZenMode(bool enabled) {
    _zenMode = enabled;
    notifyListeners();
  }

  void toggleMute() {
    _soundService.setMuted(!_soundService.isMuted);
    notifyListeners();
  }

  void setViewport(Size size) {
    if (size.width <= 0 || size.height <= 0) {
      return;
    }
    final sizeChanged = (_viewport.width - size.width).abs() > 1.0 ||
        (_viewport.height - size.height).abs() > 1.0;
    _viewport = size;
    if (_pillars.isEmpty ||
        (sizeChanged &&
            _score == 0 &&
            (_phase == GamePhase.menu || _phase == GamePhase.ready))) {
      _resetWorld(
        initialPhase: _phase == GamePhase.menu ? GamePhase.menu : GamePhase.ready,
      );
      notifyListeners();
    }
  }

  void startGame({bool zen = false}) {
    if (_phase != GamePhase.menu) {
      return;
    }
    _zenMode = zen;
    _phase = GamePhase.ready;
    _blockScaleX = 1.14;
    _blockScaleY = 0.86;
    _soundService.startAmbient();
    if (enableHaptics) {
      HapticFeedback.selectionClick();
    }
    notifyListeners();
  }

  void restart() {
    _resetWorld(initialPhase: GamePhase.ready);
    _soundService.startAmbient();
    notifyListeners();
  }

  void returnToMenu() {
    _resetWorld(initialPhase: GamePhase.menu);
    notifyListeners();
  }

  void _resetWorld({GamePhase initialPhase = GamePhase.menu}) {
    _phase = initialPhase;
    _score = 0;
    _isNewHighScore = false;
    _streak = 0;
    _vx = 0.0;
    _vy = 0.0;
    _blockScaleX = 1.0;
    _blockScaleY = 1.0;
    _cameraCushionY = 0.0;
    _cameraYVel = 0.0;
    _cameraFollowY = 0.0;
    _focusZoom = 1.0;
    _timeScale = 1.0;
    _trauma = 0.0;
    _shakeOffset = Offset.zero;
    _trailTimer = 0.0;
    _dragStart = null;
    _dragCurrent = null;
    _currentPillarIndex = 0;
    _currentPaletteIndex = 0;
    _previousPaletteIndex = 0;
    _paletteTransition = 1.0;
    _hudOpacity = 1.0;
    _soundService.setPaletteMood(0);

    _pillars.clear();
    _ripples.clear();
    _feedbacks.clear();
    _trail.clear();
    _bursts.clear();
    _lightBeams.clear();
    _shootingStars.clear();
    _skyWaves.clear();

    final firstWidth = 74.0 * unitScale;
    final firstX = _viewport.width * 0.16 - firstWidth / 2;
    final firstTopY = _viewport.height * 0.58;

    _pillars.add(
      Pillar(
        index: 0,
        baseX: firstX,
        width: firstWidth,
        baseTopY: firstTopY,
        perfectRadius: 11.0 * unitScale,
      ),
    );

    _cameraX = 0.0;
    _targetCameraX = 0.0;
    _blockX = _pillars.first.centerX;
    _blockY = _pillars.first.topY;

    _ensureUpcomingPillars();
    _initAtmosphere();
  }

  void _initAtmosphere() {
    _particles.clear();
    for (int i = 0; i < 28; i++) {
      _particles.add(
        DustParticle(
          x: _random.nextDouble() * _viewport.width,
          y: _random.nextDouble() * _viewport.height,
          radius: 1.0 + _random.nextDouble() * 2.2,
          speedX: -6.0 - _random.nextDouble() * 14.0,
          speedY: -4.0 + _random.nextDouble() * 8.0,
          opacity: 0.12 + _random.nextDouble() * 0.28,
        ),
      );
    }

    _bgPillars.clear();
    double cursorX = -60.0;
    final bgLimit = max(_viewport.width * 1.5, 1200.0);
    while (cursorX < bgLimit) {
      final width = (26.0 + _random.nextDouble() * 44.0) * unitScale;
      _bgPillars.add(
        BackgroundPillar(
          x: cursorX,
          width: width,
          topY: _viewport.height * (0.34 + _random.nextDouble() * 0.42),
          opacity: 0.06 + _random.nextDouble() * 0.09,
        ),
      );
      cursorX += width + (36.0 + _random.nextDouble() * 80.0) * unitScale;
    }

    _weather.clear();
    for (int i = 0; i < 22; i++) {
      _weather.add(
        WeatherParticle(
          x: _random.nextDouble() * _viewport.width,
          y: _random.nextDouble() * _viewport.height,
          vx: -18.0 - _random.nextDouble() * 20.0,
          vy: 16.0 + _random.nextDouble() * 24.0,
          size: (2.2 + _random.nextDouble() * 2.4) * unitScale,
          opacity: 0.14 + _random.nextDouble() * 0.22,
          phase: _random.nextDouble() * pi * 2,
        ),
      );
    }

    _fireflies.clear();
    for (int i = 0; i < 10; i++) {
      _fireflies.add(
        Firefly(
          x: _random.nextDouble() * _viewport.width,
          y: _viewport.height * (0.35 + _random.nextDouble() * 0.45),
          vx: -6.0 + _random.nextDouble() * 12.0,
          vy: -4.0 + _random.nextDouble() * 8.0,
          radius: (1.8 + _random.nextDouble() * 1.4) * unitScale,
          phase: _random.nextDouble() * pi * 2,
        ),
      );
    }

    _birds.clear();
    for (int i = 0; i < 3; i++) {
      _birds.add(
        SkyBird(
          x: _viewport.width * (0.3 + i * 0.28),
          y: _viewport.height * (0.14 + _random.nextDouble() * 0.16),
          speed: -22.0 - _random.nextDouble() * 12.0,
          wingSpan: (7.0 + _random.nextDouble() * 4.0) * unitScale,
          phase: _random.nextDouble() * pi * 2,
        ),
      );
    }
  }

  void _ensureUpcomingPillars() {
    final currentListIdx =
        _pillars.indexWhere((p) => p.index == _currentPillarIndex);
    final aheadLimit = _targetCameraX + _viewport.width + 320.0 * unitScale;

    while (_pillars.length - currentListIdx < 6 || _pillars.last.right < aheadLimit) {
      final last = _pillars.last;
      final diff = difficulty;

      final minGap = (95.0 + 25.0 * diff) * unitScale;
      final maxGap = (205.0 + 45.0 * diff) * unitScale;
      final gap = minGap + _random.nextDouble() * (maxGap - minGap);

      final minWidth = (56.0 - 22.0 * diff) * unitScale;
      final maxWidth = (86.0 - 32.0 * diff) * unitScale;
      final width = minWidth + _random.nextDouble() * (maxWidth - minWidth);

      final minTopY = _viewport.height * 0.34;
      final maxTopY = _viewport.height * 0.66;
      final maxDeltaY = (55.0 + 35.0 * diff) * unitScale;
      final deltaY = (_random.nextDouble() * 2.0 - 1.0) * maxDeltaY;
      final nextTopY = (last.baseTopY + deltaY).clamp(minTopY, maxTopY);

      double moveAmpX = 0.0;
      double moveAmpY = 0.0;
      double moveSpeed = 0.0;
      double movePhase = 0.0;

      if (_score >= 15 && last.index >= 2) {
        final moveChance = ((_score - 15) / 30.0).clamp(0.0, 1.0) * 0.45;
        if (_random.nextDouble() < moveChance) {
          moveSpeed = 1.6 + _random.nextDouble() * 1.1;
          movePhase = _random.nextDouble() * pi * 2;
          if (_random.nextBool()) {
            moveAmpY = (14.0 + _random.nextDouble() * 12.0) * unitScale;
          } else {
            moveAmpX = (12.0 + _random.nextDouble() * 10.0) * unitScale;
          }
        }
      }

      _pillars.add(
        Pillar(
          index: last.index + 1,
          baseX: last.baseX + last.width + gap,
          width: width,
          baseTopY: nextTopY,
          perfectRadius: (width * 0.16).clamp(7.5 * unitScale, 13.0 * unitScale),
          moveAmpX: moveAmpX,
          moveAmpY: moveAmpY,
          moveSpeed: moveSpeed,
          movePhase: movePhase,
        ),
      );
    }
  }

  void startAim(Offset position) {
    if (_phase != GamePhase.ready) {
      return;
    }
    _phase = GamePhase.aiming;
    _dragStart = position;
    _dragCurrent = position;
    notifyListeners();
  }

  void updateAim(Offset position) {
    if (_phase != GamePhase.aiming) {
      return;
    }
    _dragCurrent = position;
    notifyListeners();
  }

  void releaseAim() {
    if (_phase != GamePhase.aiming) {
      return;
    }
    if (hasValidAim) {
      final vel = launchVelocity;
      final ratio = pullRatio;
      _vx = vel.dx;
      _vy = vel.dy;
      _phase = GamePhase.airborne;
      _blockScaleX = 0.84;
      _blockScaleY = 1.18;
      _trailTimer = 0.0;
      _soundService.playLaunch(ratio);
      if (enableHaptics) {
        HapticFeedback.lightImpact();
      }
    } else {
      _phase = GamePhase.ready;
    }
    _dragStart = null;
    _dragCurrent = null;
    notifyListeners();
  }

  void cancelAim() {
    if (_phase != GamePhase.aiming) {
      return;
    }
    _dragStart = null;
    _dragCurrent = null;
    _phase = GamePhase.ready;
    notifyListeners();
  }

  List<Offset> predictTrajectory({int steps = 22, double stepDt = 0.04}) {
    if (!hasValidAim) {
      return const [];
    }
    final vel = launchVelocity;
    final points = <Offset>[];
    final startX = _blockX;
    final startY = _blockY;
    for (int i = 1; i <= steps; i++) {
      final t = i * stepDt;
      final px = startX + vel.dx * t;
      final py = startY + vel.dy * t + 0.5 * gravity * t * t;
      if (py > _viewport.height + 40) {
        break;
      }
      points.add(Offset(px, py));
    }
    return points;
  }

  void update(double rawDt) {
    if (_viewport == Size.zero) {
      return;
    }
    final dt = rawDt.clamp(0.0, 0.033);
    _idleTime += dt;

    final aimingFocus = _phase == GamePhase.aiming && hasValidAim;
    final targetTimeScale = aimingFocus ? 0.55 : 1.0;
    final targetZoom = aimingFocus ? 1.022 : 1.0;
    final focusLerp = 1.0 - exp(-8.0 * dt);
    _timeScale += (targetTimeScale - _timeScale) * focusLerp;
    _focusZoom += (targetZoom - _focusZoom) * focusLerp;

    final targetHudOpacity =
        (_phase == GamePhase.aiming || _phase == GamePhase.airborne)
            ? 0.42
            : 1.0;
    _hudOpacity += (targetHudOpacity - _hudOpacity) * focusLerp;

    final scaledDt = dt * _timeScale;
    _worldPhaseTime += scaledDt;

    _updateMovingPillars();
    _updateAtmosphere(scaledDt);
    _updateEffects(dt);
    _updateCameraCushion(dt);
    _updateShake(dt);
    _updatePaletteTransition(dt);
    _updateSquashAndStretch(dt);

    if (_phase == GamePhase.airborne) {
      _stepAirborne(dt);
    } else if (_phase == GamePhase.panning) {
      _stepPanning(dt);
    }

    notifyListeners();
  }

  void _updateMovingPillars() {
    final activePillar = currentPillar;
    final prevActiveX = activePillar?.x ?? 0.0;
    final prevActiveY = activePillar?.topY ?? 0.0;

    for (final p in _pillars) {
      if (!p.isMoving) {
        continue;
      }
      final wave = sin(_worldPhaseTime * p.moveSpeed + p.movePhase);
      p.x = p.baseX + p.moveAmpX * wave;
      p.topY = p.baseTopY + p.moveAmpY * wave;
    }

    if (activePillar != null &&
        activePillar.isMoving &&
        (_phase == GamePhase.ready ||
            _phase == GamePhase.aiming ||
            _phase == GamePhase.panning)) {
      _blockX += activePillar.x - prevActiveX;
      _blockY += activePillar.topY - prevActiveY;
      if (_phase == GamePhase.panning) {
        _targetCameraX = activePillar.centerX - _viewport.width * 0.18;
      }
    }
  }

  void _updateAtmosphere(double dt) {
    for (final p in _particles) {
      p.x += p.speedX * dt;
      p.y += p.speedY * dt;
      if (p.x < -10) {
        p.x = _viewport.width + 10;
        p.y = _random.nextDouble() * _viewport.height;
      }
      if (p.y < -10) {
        p.y = _viewport.height + 10;
      } else if (p.y > _viewport.height + 10) {
        p.y = -10;
      }
    }

    final isRain = _currentPaletteIndex == 2;
    final isEmber = _currentPaletteIndex >= 3;
    for (final w in _weather) {
      w.phase += dt * 2.2;
      if (isRain) {
        w.x += w.vx * 1.4 * dt;
        w.y += w.vy * 5.2 * dt;
      } else if (isEmber) {
        w.x += (w.vx * 0.4 + sin(w.phase) * 10.0) * dt;
        w.y -= w.vy * 1.1 * dt;
      } else {
        w.x += (w.vx * 0.65 + sin(w.phase) * 8.0) * dt;
        w.y += w.vy * 0.85 * dt;
      }
      if (w.x < -20) {
        w.x = _viewport.width + 20;
      } else if (w.x > _viewport.width + 20) {
        w.x = -20;
      }
      if (w.y > _viewport.height + 20) {
        w.y = -20;
        w.x = _random.nextDouble() * _viewport.width;
      } else if (w.y < -20) {
        w.y = _viewport.height + 20;
        w.x = _random.nextDouble() * _viewport.width;
      }
    }

    for (final f in _fireflies) {
      f.phase += dt * 3.0;
      f.x += (f.vx + sin(f.phase * 0.7) * 6.0) * dt;
      f.y += (f.vy + cos(f.phase) * 5.0) * dt;
      if (f.x < -20) {
        f.x = _viewport.width + 20;
      } else if (f.x > _viewport.width + 20) {
        f.x = -20;
      }
      if (f.y < _viewport.height * 0.2) {
        f.y = _viewport.height * 0.75;
      } else if (f.y > _viewport.height * 0.85) {
        f.y = _viewport.height * 0.25;
      }
    }

    for (final b in _birds) {
      b.phase += dt * 4.5;
      b.x += b.speed * dt;
      if (b.x < -40) {
        b.x = _viewport.width + 80 + _random.nextDouble() * 140;
        b.y = _viewport.height * (0.12 + _random.nextDouble() * 0.18);
      }
    }
  }

  void _updateEffects(double dt) {
    for (int i = _ripples.length - 1; i >= 0; i--) {
      _ripples[i].progress += dt * 1.8;
      if (_ripples[i].progress >= 1.0) {
        _ripples.removeAt(i);
      }
    }
    for (int i = _feedbacks.length - 1; i >= 0; i--) {
      _feedbacks[i].progress += dt * 1.1;
      if (_feedbacks[i].progress >= 1.0) {
        _feedbacks.removeAt(i);
      }
    }
    for (int i = _trail.length - 1; i >= 0; i--) {
      _trail[i].life -= dt * 3.6;
      if (_trail[i].life <= 0.0) {
        _trail.removeAt(i);
      }
    }
    for (int i = _bursts.length - 1; i >= 0; i--) {
      final b = _bursts[i];
      b.vy += gravity * 0.35 * dt;
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      b.life -= dt * 2.4;
      if (b.life <= 0.0) {
        _bursts.removeAt(i);
      }
    }
    for (int i = _lightBeams.length - 1; i >= 0; i--) {
      _lightBeams[i].life -= dt * 1.15;
      if (_lightBeams[i].life <= 0.0) {
        _lightBeams.removeAt(i);
      }
    }
    for (int i = _shootingStars.length - 1; i >= 0; i--) {
      final s = _shootingStars[i];
      s.x += s.vx * dt;
      s.y += s.vy * dt;
      s.life -= dt * 0.85;
      if (s.life <= 0.0) {
        _shootingStars.removeAt(i);
      }
    }
    for (int i = _skyWaves.length - 1; i >= 0; i--) {
      _skyWaves[i].progress += dt * 0.75;
      if (_skyWaves[i].progress >= 1.0) {
        _skyWaves.removeAt(i);
      }
    }
    for (final p in _pillars) {
      if (p.landingGlow > 0.0) {
        p.landingGlow = (p.landingGlow - dt * 1.6).clamp(0.0, 1.0);
      }
    }
  }

  void _updateCameraCushion(double dt) {
    final springForce = -_cameraCushionY * 85.0;
    _cameraYVel += springForce * dt;
    _cameraYVel *= exp(-11.0 * dt);
    _cameraCushionY += _cameraYVel * dt;
    if (_cameraCushionY.abs() < 0.05 && _cameraYVel.abs() < 0.1) {
      _cameraCushionY = 0.0;
      _cameraYVel = 0.0;
    }

    double targetFollowY = 0.0;
    if (_phase == GamePhase.airborne && _blockY < _viewport.height * 0.42) {
      targetFollowY = (_viewport.height * 0.42 - _blockY) * 0.55;
    }
    final followLerp = 1.0 - exp(-6.0 * dt);
    _cameraFollowY += (targetFollowY - _cameraFollowY) * followLerp;
  }

  void _updateShake(double dt) {
    if (_trauma <= 0.001) {
      _trauma = 0.0;
      _shakeOffset = Offset.zero;
      return;
    }
    final intensity = _trauma * _trauma * 5.0 * unitScale;
    _shakeOffset = Offset(
      sin(_idleTime * 68.0) * intensity,
      cos(_idleTime * 54.0) * intensity,
    );
    _trauma = (_trauma - dt * 3.0).clamp(0.0, 1.0);
  }

  void _updatePaletteTransition(double dt) {
    if (_paletteTransition < 1.0) {
      _paletteTransition = (_paletteTransition + dt * 0.85).clamp(0.0, 1.0);
    }
  }

  void _updateSquashAndStretch(double dt) {
    double targetScaleX = 1.0;
    double targetScaleY = 1.0;
    if (_phase == GamePhase.aiming && hasValidAim) {
      final ratio = pullRatio;
      targetScaleX = 1.0 + 0.22 * ratio;
      targetScaleY = 1.0 - 0.22 * ratio;
    } else if (_phase == GamePhase.menu || _phase == GamePhase.ready) {
      final breath = sin(_idleTime * 2.8) * 0.035;
      targetScaleX = 1.0 + breath;
      targetScaleY = 1.0 - breath;
    }
    final lerpFactor = 1.0 - exp(-14.0 * dt);
    _blockScaleX += (targetScaleX - _blockScaleX) * lerpFactor;
    _blockScaleY += (targetScaleY - _blockScaleY) * lerpFactor;
  }

  void _stepAirborne(double dt) {
    _trailTimer += dt;
    if (_trailTimer >= 0.018) {
      _trailTimer = 0.0;
      _trail.add(
        TrailPoint(
          x: _blockX,
          y: _blockY - blockSize / 2,
          size: blockSize * 0.72,
        ),
      );
    }

    final prevX = _blockX;
    final prevY = _blockY;

    _blockX += _vx * dt;
    _blockY += _vy * dt + 0.5 * gravity * dt * dt;
    _vy += gravity * dt;

    if (_vy > 0) {
      for (final pillar in _pillars) {
        if (pillar.index < _currentPillarIndex) {
          continue;
        }
        if (prevY <= pillar.topY + 4.0 && _blockY >= pillar.topY) {
          final dy = _blockY - prevY;
          final tHit = dy.abs() < 0.0001
              ? 1.0
              : ((pillar.topY - prevY) / dy).clamp(0.0, 1.0);
          final hitX = prevX + (_blockX - prevX) * tHit;
          final tolerance = blockSize * 0.28;
          if (hitX >= pillar.x - tolerance && hitX <= pillar.right + tolerance) {
            _handleLanding(pillar, hitX);
            return;
          }
        }
      }
    }

    if (_blockY - blockSize > _viewport.height + 60.0) {
      if (_zenMode) {
        _respawnOnCurrentPillar();
      } else {
        _phase = GamePhase.gameOver;
        _trauma = 0.45;
        _soundService.playGameOver();
        if (enableHaptics) {
          HapticFeedback.heavyImpact();
        }
      }
    }
  }

  void _respawnOnCurrentPillar() {
    final pillar = currentPillar ?? _pillars.first;
    _blockX = pillar.centerX;
    _blockY = pillar.topY;
    _vx = 0.0;
    _vy = 0.0;
    _streak = 0;
    _blockScaleX = 1.2;
    _blockScaleY = 0.8;
    _trail.clear();
    _phase = GamePhase.ready;
    _spawnLandingBurst(_blockX, _blockY, count: 6);
    if (enableHaptics) {
      HapticFeedback.lightImpact();
    }
  }

  void _spawnLandingBurst(double x, double y, {int count = 10}) {
    for (int i = 0; i < count; i++) {
      final angle = -pi * (0.1 + 0.8 * _random.nextDouble());
      final speed = (45.0 + _random.nextDouble() * 95.0) * unitScale;
      _bursts.add(
        BurstParticle(
          x: x + (_random.nextDouble() - 0.5) * blockSize * 0.6,
          y: y - 2.0,
          vx: cos(angle) * speed,
          vy: sin(angle) * speed,
          radius: (1.5 + _random.nextDouble() * 2.0) * unitScale,
        ),
      );
    }
  }

  void _spawnShootingStar() {
    _shootingStars.add(
      ShootingStar(
        x: _viewport.width * (0.65 + _random.nextDouble() * 0.3),
        y: _viewport.height * (0.08 + _random.nextDouble() * 0.16),
        vx: -260.0 * unitScale,
        vy: 95.0 * unitScale,
        length: 64.0 * unitScale,
      ),
    );
  }

  void _handleLanding(Pillar pillar, double hitX) {
    _blockX = hitX.clamp(pillar.x + 2.0, pillar.right - 2.0);
    _blockY = pillar.topY;
    _vx = 0.0;
    _vy = 0.0;
    _blockScaleX = 1.28;
    _blockScaleY = 0.72;
    _cameraYVel = 42.0 * unitScale;
    pillar.landingGlow = 1.0;
    _spawnLandingBurst(_blockX, _blockY);

    if (pillar.index == _currentPillarIndex) {
      _phase = GamePhase.ready;
      if (enableHaptics) {
        HapticFeedback.selectionClick();
      }
      return;
    }

    final skippedCount = pillar.index - _currentPillarIndex - 1;
    final isPerfect = (_blockX - pillar.centerX).abs() <= pillar.perfectRadius;

    int earned = 0;
    final palette = activePalette;

    if (isPerfect) {
      _streak += 1;
      final perfectPoints = 2 * _streak;
      earned += perfectPoints;
      _trauma = (_trauma + 0.25).clamp(0.0, 1.0);
      _cameraYVel = 62.0 * unitScale;
      _ripples.add(
        RippleEffect(
          x: pillar.centerX,
          y: pillar.topY,
          maxRadius: pillar.width * 0.95,
          color: palette.targetRing,
        ),
      );
      _lightBeams.add(
        LightBeam(
          x: pillar.centerX,
          y: pillar.topY,
          width: pillar.width * 0.72,
          color: palette.targetRing,
        ),
      );
      final label = _zenMode
          ? 'PERFECT'
          : (_streak > 1
              ? 'PERFECT x$_streak  +$perfectPoints'
              : 'PERFECT +2');
      _feedbacks.add(
        FloatingFeedback(
          x: pillar.centerX,
          y: pillar.topY - 46.0 * unitScale,
          text: label,
          color: palette.hudTextColor,
        ),
      );
    } else {
      _streak = 0;
      earned += 1;
    }

    if (skippedCount >= 1) {
      earned += 5;
      _trauma = (_trauma + 0.32).clamp(0.0, 1.0);
      _feedbacks.add(
        FloatingFeedback(
          x: pillar.centerX,
          y: pillar.topY - (isPerfect ? 72.0 : 46.0) * unitScale,
          text: _zenMode ? 'LEAP OF FAITH' : 'LEAP OF FAITH +5',
          color: palette.accentColor,
        ),
      );
    }

    _soundService.playLanding(isPerfect: isPerfect, streak: _streak);

    if (enableHaptics) {
      if (isPerfect || skippedCount >= 1) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.lightImpact();
      }
    }

    _score += earned;
    if (!_zenMode && _score > _highScore) {
      _highScore = _score;
      _isNewHighScore = true;
      _scoreStorage.saveHighScore(_highScore);
    }

    final targetPaletteIndex = (_score ~/ 10) % monohopPalettes.length;
    if (targetPaletteIndex != _currentPaletteIndex) {
      _previousPaletteIndex = _currentPaletteIndex;
      _currentPaletteIndex = targetPaletteIndex;
      _paletteTransition = 0.0;
      _spawnShootingStar();
      _skyWaves.add(
        SkyWave(color: monohopPalettes[targetPaletteIndex].accentColor),
      );
      _soundService.setPaletteMood(targetPaletteIndex);
      _soundService.playMilestone();
    }

    _currentPillarIndex = pillar.index;
    _targetCameraX = pillar.centerX - _viewport.width * 0.18;
    _ensureUpcomingPillars();
    _phase = GamePhase.panning;
  }

  void _stepPanning(double dt) {
    final prevCameraX = _cameraX;
    final lerpFactor = 1.0 - exp(-7.5 * dt);
    _cameraX += (_targetCameraX - _cameraX) * lerpFactor;
    final deltaCam = _cameraX - prevCameraX;

    for (final bg in _bgPillars) {
      bg.x -= deltaCam * 0.3;
      if (bg.x + bg.width < -80) {
        final maxRight = _bgPillars.fold<double>(
          _viewport.width,
          (prev, el) => max(prev, el.x + el.width),
        );
        bg.x = maxRight + (40.0 + _random.nextDouble() * 80.0) * unitScale;
        bg.topY = _viewport.height * (0.34 + _random.nextDouble() * 0.42);
      }
    }

    if ((_targetCameraX - _cameraX).abs() < 0.8) {
      _cameraX = _targetCameraX;
      _pillars.removeWhere((p) => p.right < _cameraX - 240.0);
      _phase = GamePhase.ready;
    }
  }

  @override
  void dispose() {
    _soundService.dispose();
    super.dispose();
  }
}
