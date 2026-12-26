import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';

import '../game/monohop_engine.dart';
import '../game/monohop_painter.dart';
import '../models/game_models.dart';
import '../services/score_storage.dart';
import '../services/sound_service.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    this.scoreStorage,
    this.soundService,
  });

  final ScoreStorage? scoreStorage;
  final SoundService? soundService;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late final MonohopEngine _engine;
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    _engine = MonohopEngine(
      scoreStorage: widget.scoreStorage ?? SharedPreferencesScoreStorage(),
      soundService: widget.soundService,
    );
    _engine.init();
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    if (_lastElapsed == Duration.zero) {
      _lastElapsed = elapsed;
      return;
    }
    final dt = (elapsed - _lastElapsed).inMicroseconds / 1000000.0;
    _lastElapsed = elapsed;
    _engine.update(dt);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _engine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          _engine.setViewport(constraints.biggest);
          final hudTopPad = (constraints.maxHeight * 0.025).clamp(8.0, 20.0);
          final hudScoreSize = (constraints.maxHeight * 0.095).clamp(32.0, 52.0);
          final hintBottomPad =
              (constraints.maxHeight * 0.04).clamp(12.0, 28.0);
          return Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (details) =>
                    _engine.startAim(details.localPosition),
                onPanUpdate: (details) =>
                    _engine.updateAim(details.localPosition),
                onPanEnd: (_) => _engine.releaseAim(),
                onPanCancel: () => _engine.cancelAim(),
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: MonohopPainter(engine: _engine),
                    size: constraints.biggest,
                  ),
                ),
              ),
              ListenableBuilder(
                listenable: _engine,
                builder: (context, _) {
                  final palette = _engine.activePalette;
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                  if (_engine.phase != GamePhase.menu &&
                      _engine.phase != GamePhase.gameOver)
                    SafeArea(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Opacity(
                          opacity: _engine.hudOpacity,
                          child: Padding(
                            padding: EdgeInsets.only(top: hudTopPad),
                          child: _engine.zenMode
                              ? Text(
                                  'ZEN MODE',
                                  style: TextStyle(
                                    color: palette.hudTextColor.withValues(
                                      alpha: 0.78,
                                    ),
                                    fontSize: 13.0,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 3.0,
                                  ),
                                )
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${_engine.score}',
                                      style: TextStyle(
                                        color: palette.hudTextColor,
                                        fontSize: hudScoreSize,
                                        fontWeight: FontWeight.w200,
                                        letterSpacing: 2.0,
                                        height: 1.0,
                                      ),
                                    ),
                                    const SizedBox(height: 6.0),
                                    Text(
                                      'BEST ${_engine.highScore}',
                                      style: TextStyle(
                                        color: palette.hudTextColor.withValues(
                                          alpha: 0.72,
                                        ),
                                        fontSize: 12.0,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 2.2,
                                      ),
                                    ),
                                    if (_engine.streak > 1) ...[
                                      const SizedBox(height: 10.0),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12.0,
                                          vertical: 4.0,
                                        ),
                                        decoration: BoxDecoration(
                                          color: palette.hudTextColor.withValues(
                                            alpha: 0.18,
                                          ),
                                          borderRadius: BorderRadius.circular(16.0),
                                        ),
                                        child: Text(
                                          'STREAK x${_engine.streak}',
                                          style: TextStyle(
                                            color: palette.hudTextColor,
                                            fontSize: 11.0,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 1.8,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                  if (_engine.phase != GamePhase.menu &&
                      _engine.phase != GamePhase.gameOver)
                    SafeArea(
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Opacity(
                          opacity: _engine.hudOpacity,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 10.0, left: 16.0),
                            child: IconButton(
                              onPressed: _engine.returnToMenu,
                              icon: Icon(
                                Icons.home_rounded,
                                color: palette.hudTextColor.withValues(alpha: 0.8),
                                size: 22.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (_engine.phase == GamePhase.menu)
                    _StartOverlay(
                      highScore: _engine.highScore,
                      textColor: palette.hudTextColor,
                      onStart: () => _engine.startGame(zen: false),
                    ),
                  if (_engine.phase == GamePhase.menu)
                    SafeArea(
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 14.0, left: 16.0),
                          child: OutlinedButton(
                            onPressed: () => _engine.startGame(zen: true),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: palette.hudTextColor,
                              backgroundColor:
                                  Colors.black.withValues(alpha: 0.14),
                              side: BorderSide(
                                color: palette.hudTextColor.withValues(
                                  alpha: 0.55,
                                ),
                                width: 1.2,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16.0,
                                vertical: 8.0,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20.0),
                              ),
                            ),
                            child: const Text(
                              'Zen Mode',
                              style: TextStyle(
                                fontSize: 12.0,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 1.6,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (_engine.phase != GamePhase.gameOver)
                    SafeArea(
                      child: Align(
                        alignment: Alignment.topRight,
                        child: Opacity(
                          opacity: _engine.hudOpacity,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 10.0, right: 16.0),
                            child: IconButton(
                              onPressed: _engine.toggleMute,
                              icon: Icon(
                                _engine.isMuted
                                    ? Icons.volume_off_rounded
                                    : Icons.volume_up_rounded,
                                color: palette.hudTextColor.withValues(alpha: 0.8),
                                size: 22.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (_engine.score == 0 && _engine.phase == GamePhase.ready)
                    SafeArea(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: EdgeInsets.only(bottom: hintBottomPad),
                          child: IgnorePointer(
                            child: Text(
                              'DRAG ANYWHERE TO AIM & HOP',
                              style: TextStyle(
                                color: palette.hudTextColor.withValues(
                                  alpha: 0.65,
                                ),
                                fontSize: 12.0,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 2.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (_engine.phase == GamePhase.gameOver)
                    _GameOverOverlay(
                      score: _engine.score,
                      highScore: _engine.highScore,
                      isNewBest: _engine.isNewHighScore,
                      onRestart: _engine.restart,
                      onMainMenu: _engine.returnToMenu,
                    ),
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StartOverlay extends StatelessWidget {
  const _StartOverlay({
    required this.highScore,
    required this.textColor,
    required this.onStart,
  });

  final int highScore;
  final Color textColor;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onStart,
      child: Container(
        color: Colors.black.withValues(alpha: 0.12),
        alignment: Alignment.center,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return FittedBox(
                fit: BoxFit.scaleDown,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32.0,
                      vertical: 16.0,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'MONOHOP',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 44.0,
                            fontWeight: FontWeight.w200,
                            letterSpacing: 10.0,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(height: 10.0),
                        Text(
                          'PRECISION SLINGSHOT',
                          style: TextStyle(
                            color: textColor.withValues(alpha: 0.78),
                            fontSize: 12.0,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 3.6,
                          ),
                        ),
                        if (highScore > 0) ...[
                          const SizedBox(height: 14.0),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14.0,
                              vertical: 5.0,
                            ),
                            decoration: BoxDecoration(
                              color: textColor.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(16.0),
                            ),
                            child: Text(
                              'BEST $highScore',
                              style: TextStyle(
                                color: textColor,
                                fontSize: 12.0,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 2.2,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 26.0),
                        OutlinedButton(
                          onPressed: onStart,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: textColor,
                            side: BorderSide(
                              color: textColor.withValues(alpha: 0.82),
                              width: 1.4,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 34.0,
                              vertical: 14.0,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30.0),
                            ),
                          ),
                          child: const Text(
                            'Tap to Play',
                            style: TextStyle(
                              fontSize: 15.0,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 1.8,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _GameOverOverlay extends StatelessWidget {
  const _GameOverOverlay({
    required this.score,
    required this.highScore,
    required this.isNewBest,
    required this.onRestart,
    required this.onMainMenu,
  });

  final int score;
  final int highScore;
  final bool isNewBest;
  final VoidCallback onRestart;
  final VoidCallback onMainMenu;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.45),
      alignment: Alignment.center,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return FittedBox(
              fit: BoxFit.scaleDown,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32.0,
                    vertical: 16.0,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'GAME OVER',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 26.0,
                          fontWeight: FontWeight.w300,
                          letterSpacing: 6.0,
                        ),
                      ),
                      const SizedBox(height: 16.0),
                      Text(
                        '$score',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 54.0,
                          fontWeight: FontWeight.w200,
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(height: 6.0),
                      Text(
                        'BEST $highScore',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 13.0,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2.4,
                        ),
                      ),
                      if (isNewBest) ...[
                        const SizedBox(height: 8.0),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12.0,
                            vertical: 4.0,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(14.0),
                          ),
                          child: const Text(
                            'NEW BEST',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11.0,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2.0,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24.0),
                      OutlinedButton(
                        onPressed: onRestart,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.8),
                            width: 1.4,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32.0,
                            vertical: 14.0,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30.0),
                          ),
                        ),
                        child: const Text(
                          'Play Again',
                          style: TextStyle(
                            fontSize: 15.0,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 1.6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10.0),
                      TextButton(
                        onPressed: onMainMenu,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white.withValues(alpha: 0.78),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24.0,
                            vertical: 10.0,
                          ),
                        ),
                        child: const Text(
                          'Main Menu',
                          style: TextStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 1.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
