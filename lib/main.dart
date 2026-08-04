import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const FlappyBirdApp());
}

class FlappyBirdApp extends StatelessWidget {
  const FlappyBirdApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flappy Bird',
      debugShowCheckedModeBanner: false,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const GameScreen(),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

enum GameState { idle, playing, dead }

class _Bird {
  double y;
  double velocity;
  static const double width = 34;
  static const double height = 24;
  static const double x = 80;

  _Bird({required this.y, this.velocity = 0});

  void update(double gravity) {
    velocity += gravity;
    y += velocity;
  }

  void jump(double impulse) {
    velocity = impulse;
  }

  Rect get rect => Rect.fromLTWH(x, y, width, height);

  void reset(double screenHeight) {
    y = screenHeight / 2 - height / 2;
    velocity = 0;
  }
}

class _Pipe {
  double x;
  double gapY;
  bool scored;
  static const double width = 52;
  static const double gapSize = 120;
  static const double speed = 3;

  _Pipe({required this.x, required this.gapY, this.scored = false});

  void update() {
    x -= speed;
  }

  Rect get topPipe => Rect.fromLTWH(x, 0, width, gapY - gapSize / 2);
  Rect get bottomPipe => Rect.fromLTWH(x, gapY + gapSize / 2, width, 2000);

  bool isOffScreen() => x < -width;

  bool collidesWith(_Bird bird) {
    return topPipe.overlaps(bird.rect) || bottomPipe.overlaps(bird.rect);
  }
}

class GroundPainter extends CustomPainter {
  final double scrollOffset;
  final double screenWidth;

  GroundPainter({required this.scrollOffset, required this.screenWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final paintGreen = Paint()..color = const Color(0xFF4CAF50);
    final paintBrown = Paint()..color = const Color(0xFF795548);
    final paintYellow = Paint()..color = const Color(0xFFFFEB3B);

    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 20), paintBrown);
    canvas.drawRect(Rect.fromLTWH(0, 20, size.width, size.height - 20), paintGreen);

    final dashOffset = scrollOffset % 40;
    for (double x = -dashOffset; x < size.width; x += 40) {
      canvas.drawRect(Rect.fromLTWH(x, 10, 20, 5), paintYellow);
    }
  }

  @override
  bool shouldRepaint(covariant GroundPainter oldDelegate) =>
      oldDelegate.scrollOffset != scrollOffset;
}

class GamePainter extends CustomPainter {
  final _Bird bird;
  final List<_Pipe> pipes;
  final GameState state;
  final int score;
  final double screenHeight;
  final double screenWidth;
  final double groundOffset;

  GamePainter({
    required this.bird,
    required this.pipes,
    required this.state,
    required this.score,
    required this.screenHeight,
    required this.screenWidth,
    required this.groundOffset,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final skyPaint = Paint()..color = const Color(0xFF87CEEB);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), skyPaint);

    final pipePaint = Paint()..color = const Color(0xFF2E7D32);
    final pipeLipPaint = Paint()..color = const Color(0xFF1B5E20);
    final pipeHighlightPaint = Paint()..color = const Color(0xFF43A047);

    for (final pipe in pipes) {
      canvas.drawRect(pipe.topPipe, pipePaint);
      canvas.drawRect(pipe.bottomPipe, pipePaint);

      final topLip = Rect.fromLTWH(
          pipe.x - 4, pipe.gapY - _Pipe.gapSize / 2 - 20, _Pipe.width + 8, 20);
      final bottomLip = Rect.fromLTWH(
          pipe.x - 4, pipe.gapY + _Pipe.gapSize / 2, _Pipe.width + 8, 20);
      canvas.drawRect(topLip, pipeLipPaint);
      canvas.drawRect(bottomLip, pipeLipPaint);

      canvas.drawRect(
          Rect.fromLTWH(pipe.x + 4, 0, 6, pipe.gapY - _Pipe.gapSize / 2),
          pipeHighlightPaint);
    }

    final birdBodyPaint = Paint()..color = Colors.amber;
    final birdWingPaint = Paint()..color = Colors.orange;
    final birdEyePaint = Paint()..color = Colors.white;
    final birdPupilPaint = Paint()..color = Colors.black;

    canvas.drawOval(
        Rect.fromLTWH(_Bird.x, bird.y + 2, _Bird.width, _Bird.height - 4),
        birdBodyPaint);

    final wingFlap = sin(bird.velocity * 2) * 8;
    canvas.drawOval(
        Rect.fromLTWH(_Bird.x + _Bird.width * 0.5,
            bird.y + _Bird.height * 0.3 + wingFlap, 14, 8),
        birdWingPaint);

    canvas.drawCircle(Offset(_Bird.x + _Bird.width - 8, bird.y + 8), 5, birdEyePaint);
    canvas.drawCircle(Offset(_Bird.x + _Bird.width - 6, bird.y + 8), 2.5, birdPupilPaint);

    canvas.drawOval(
        Rect.fromLTWH(_Bird.x + _Bird.width - 6, bird.y + 12, 8, 6),
        Paint()..color = Colors.deepOrange);

    final groundPainter = GroundPainter(
        scrollOffset: groundOffset, screenWidth: screenWidth);
    groundPainter.paint(
        canvas,
        Size(screenWidth, screenHeight * 0.08));
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  late Ticker _ticker;
  _Bird _bird = _Bird(y: 0);
  List<_Pipe> _pipes = [];
  GameState _state = GameState.idle;
  int _score = 0;
  int _highScore = 0;
  double _screenHeight = 600;
  double _screenWidth = 400;
  double _groundOffset = 0;
  int _frameCount = 0;

  static const double _gravity = 0.45;
  static const double _jumpImpulse = -6.5;
  static const double _groundHeight = 0.08;
  static const int _pipeInterval = 80;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    if (_state == GameState.dead) return;

    setState(() {
      if (_state == GameState.playing) {
        _bird.update(_gravity);
        _groundOffset += _Pipe.speed;

        for (final pipe in _pipes) {
          pipe.update();
        }

        _pipes.removeWhere((pipe) => pipe.isOffScreen());

        if (_frameCount % _pipeInterval == 0) {
          final rng = Random();
          final gapY =
              _Pipe.gapSize / 2 + rng.nextDouble() * (_screenHeight - _Pipe.gapSize - _screenHeight * _groundHeight);
          _pipes.add(_Pipe(x: _screenWidth, gapY: gapY));
        }

        for (final pipe in _pipes) {
          if (!pipe.scored && pipe.x + _Pipe.width < _Bird.x) {
            pipe.scored = true;
            _score++;
          }
        }

        for (final pipe in _pipes) {
          if (pipe.collidesWith(_bird)) {
            _die();
            return;
          }
        }

        final groundLevel =
            _screenHeight - _screenHeight * _groundHeight - _Bird.height;
        if (_bird.y > groundLevel) {
          _bird.y = groundLevel;
          _die();
        }

        if (_bird.y < 0) {
          _bird.y = 0;
          _bird.velocity = 0;
        }

        _frameCount++;
      }
    });
  }

  void _jump() {
    if (_state == GameState.idle) {
      setState(() {
        _state = GameState.playing;
        _bird.jump(_jumpImpulse);
      });
    } else if (_state == GameState.playing) {
      setState(() {
        _bird.jump(_jumpImpulse);
      });
    } else if (_state == GameState.dead) {
      _restart();
    }
  }

  void _die() {
    _state = GameState.dead;
    if (_score > _highScore) {
      _highScore = _score;
    }
  }

  void _restart() {
    setState(() {
      _state = GameState.idle;
      _bird.reset(_screenHeight);
      _pipes.clear();
      _score = 0;
      _frameCount = 0;
      _groundOffset = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _screenHeight = constraints.maxHeight;
        _screenWidth = constraints.maxWidth;

        if (_bird.y == 0 && _state == GameState.idle) {
          _bird.y = _screenHeight / 2 - _Bird.height / 2;
        }

        return Scaffold(
          backgroundColor: const Color(0xFF87CEEB),
          body: GestureDetector(
            onTap: _jump,
            onTapDown: (_) => _jump(),
            child: Stack(
              children: [
                CustomPaint(
                  size: Size(_screenWidth, _screenHeight),
                  painter: GamePainter(
                    bird: _bird,
                    pipes: _pipes,
                    state: _state,
                    score: _score,
                    screenHeight: _screenHeight,
                    screenWidth: _screenWidth,
                    groundOffset: _groundOffset,
                  ),
                ),
                Positioned(
                  top: 40,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Text(
                      '$_score',
                      style: const TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            offset: Offset(2, 2),
                            blurRadius: 4,
                            color: Colors.black38,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_state == GameState.idle)
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          '🐦 Flappy Bird',
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            shadows: [
                              Shadow(
                                offset: Offset(2, 2),
                                blurRadius: 6,
                                color: Colors.black45,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Tap to Start',
                          style: TextStyle(
                            fontSize: 20,
                            color: Colors.white70,
                          ),
                        ),
                        if (_highScore > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Best: $_highScore',
                              style: const TextStyle(
                                fontSize: 18,
                                color: Colors.white60,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                if (_state == GameState.dead)
                  Center(
                    child: Card(
                      color: Colors.white.withAlpha(230),
                      elevation: 8,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              '💀 Game Over',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Score: $_score',
                              style: const TextStyle(
                                fontSize: 22,
                                color: Colors.black54,
                              ),
                            ),
                            Text(
                              'Best: $_highScore',
                              style: const TextStyle(
                                fontSize: 18,
                                color: Colors.black45,
                              ),
                            ),
                            const SizedBox(height: 20),
                            ElevatedButton.icon(
                              onPressed: _restart,
                              icon: const Icon(Icons.replay),
                              label: const Text('Play Again'),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 24, vertical: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
