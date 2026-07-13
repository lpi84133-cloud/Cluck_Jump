import 'dart:math';

import 'package:flutter/material.dart';

import '../game_data.dart';
import '../storage.dart';
import '../widgets/candy_button.dart';
import '../widgets/stroke_text.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  static const int _maxLives = 3;

  final Random _rng = Random();
  late final AnimationController _timer;

  GameStorage? _storage;

  int _score = 0;
  int _coins = 0;
  int _streak = 0;
  int _bestStreakRun = 0;
  int _lives = _maxLives;
  bool _gameOver = false;
  bool _saved = false;

  late EggType _currentEgg;

  // Floating "+N" / "Miss" popup state.
  int _popupId = 0;
  String _popupText = '';
  Color _popupColor = Colors.white;

  @override
  void initState() {
    super.initState();
    _timer = AnimationController(vsync: this)
      ..addStatusListener((AnimationStatus status) {
        if (status == AnimationStatus.completed && !_gameOver) {
          _onMiss();
        }
      });
    _loadStorage();
    _currentEgg = _randomEgg();
    _restartTimer();
  }

  Future<void> _loadStorage() async {
    _storage = await GameStorage.create();
  }

  int get _activeColors => (3 + _score ~/ 6).clamp(3, kEggTypes.length);

  Duration get _timeLimit {
    // Each correctly sorted egg trims 55 ms from the timer; floor is 1 100 ms.
    final int ms = (3000 - _score * 55).clamp(1100, 3000);
    return Duration(milliseconds: ms);
  }

  EggType _randomEgg() => kEggTypes[_rng.nextInt(_activeColors)];

  void _restartTimer() {
    _timer
      ..stop()
      ..duration = _timeLimit
      ..reset()
      ..forward();
  }

  void _nextEgg() {
    setState(() => _currentEgg = _randomEgg());
    _restartTimer();
  }

  void _showPopup(String text, Color color) {
    setState(() {
      _popupId++;
      _popupText = text;
      _popupColor = color;
    });
  }

  void _onDrop(EggType basket) {
    if (_gameOver) return;
    if (basket.id == _currentEgg.id) {
      final int gained = 10 + _streak * 2;
      setState(() {
        _score++;
        _streak++;
        _bestStreakRun = max(_bestStreakRun, _streak);
        _coins += gained;
      });
      _showPopup('+$gained', const Color(0xFFFFD54F));
      _nextEgg();
    } else {
      _showPopup('Wrong!', const Color(0xFFE53935));
      _loseLife();
    }
  }

  void _onMiss() {
    _showPopup('Missed!', const Color(0xFFE53935));
    _loseLife();
  }

  void _loseLife() {
    setState(() {
      _lives--;
      _streak = 0;
    });
    if (_lives <= 0) {
      _endGame();
    } else {
      _nextEgg();
    }
  }

  Future<void> _endGame() async {
    _timer.stop();
    setState(() => _gameOver = true);
    if (_saved) return;
    _saved = true;
    final GameStorage? s = _storage;
    if (s != null) {
      await s.addCoins(_coins);
      await s.addSorted(_score);
      await s.updateBestScore(_score);
      await s.updateBestStreak(_bestStreakRun);
      await s.incrementRounds();
    }
  }

  void _restart() {
    setState(() {
      _score = 0;
      _coins = 0;
      _streak = 0;
      _bestStreakRun = 0;
      _lives = _maxLives;
      _gameOver = false;
      _saved = false;
      _currentEgg = _randomEgg();
    });
    _restartTimer();
  }

  @override
  void dispose() {
    _timer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(AppAssets.bgField, fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Color(0x33000000), Color(0x11000000)],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: <Widget>[
                _buildHud(),
                Expanded(child: _buildPlayfield()),
                _buildBaskets(),
                const SizedBox(height: 8),
              ],
            ),
          ),
          if (_gameOver) _buildGameOver(),
        ],
      ),
    );
  }

  Widget _buildHud() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              _RoundIconButton(
                icon: Icons.arrow_back_rounded,
                onTap: () => Navigator.of(context).maybePop(),
              ),
              const Spacer(),
              _CoinPill(coins: _coins),
              const Spacer(),
              _LivesRow(lives: _lives, maxLives: _maxLives),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: <Widget>[
              _StatChip(label: 'Sorted', value: '$_score'),
              _StatChip(label: 'Streak', value: '$_streak'),
              _StatChip(label: 'Best', value: '$_bestStreakRun'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlayfield() {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final double eggSize = (c.maxWidth * 0.30).clamp(90.0, 150.0);
        return Stack(
          alignment: Alignment.center,
          children: <Widget>[
            // Decorative chicken in the corner.
            Positioned(
              left: 0,
              bottom: 0,
              child: Image.asset(
                AppAssets.chicken,
                width: c.maxWidth * 0.34,
                fit: BoxFit.contain,
              ),
            ),
            // Instruction + timer bar + the draggable egg.
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const StrokeText('Drag the egg to its basket',
                    fontSize: 18, strokeWidth: 3),
                const SizedBox(height: 14),
                _TimerBar(controller: _timer, color: _currentEgg.color),
                const SizedBox(height: 18),
                Draggable<EggType>(
                  data: _currentEgg,
                  feedback: _EggWidget(egg: _currentEgg, size: eggSize * 1.1),
                  childWhenDragging:
                      Opacity(opacity: 0.25, child: _EggWidget(egg: _currentEgg, size: eggSize)),
                  child: _EggWidget(egg: _currentEgg, size: eggSize),
                ),
              ],
            ),
            // Floating score popup.
            if (_popupText.isNotEmpty)
              Positioned(
                top: 20,
                child: _ScorePopup(
                  key: ValueKey<int>(_popupId),
                  text: _popupText,
                  color: _popupColor,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildBaskets() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          for (final EggType type in kEggTypes)
            Expanded(
              child: _BasketTarget(
                type: type,
                onAccept: _onDrop,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGameOver() {
    return Container(
      color: const Color(0xAA000000),
      alignment: Alignment.center,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 28),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Color(0xFF7A4A16), Color(0xFF5A3410)],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFFF6C56B), width: 4),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const StrokeText('Game Over', fontSize: 32),
            const SizedBox(height: 18),
            _resultRow('Eggs sorted', '$_score'),
            _resultRow('Best streak', '$_bestStreakRun'),
            _resultRow('Coins earned', '$_coins'),
            const SizedBox(height: 22),
            CandyButton(
              label: 'Play Again',
              icon: Icons.replay_rounded,
              onTap: _restart,
            ),
            const SizedBox(height: 12),
            CandyButton(
              label: 'Home',
              icon: Icons.home_rounded,
              color: const Color(0xFF6BBE4A),
              height: 52,
              fontSize: 18,
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _resultRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFFFE9C2),
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          StrokeText(value, fontSize: 20),
        ],
      ),
    );
  }
}

class _EggWidget extends StatelessWidget {
  const _EggWidget({required this.egg, required this.size});

  final EggType egg;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      egg.eggAsset,
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }
}

class _BasketTarget extends StatefulWidget {
  const _BasketTarget({required this.type, required this.onAccept});

  final EggType type;
  final void Function(EggType) onAccept;

  @override
  State<_BasketTarget> createState() => _BasketTargetState();
}

class _BasketTargetState extends State<_BasketTarget> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return DragTarget<EggType>(
      onWillAcceptWithDetails: (_) {
        setState(() => _hover = true);
        return true;
      },
      onLeave: (_) => setState(() => _hover = false),
      onAcceptWithDetails: (DragTargetDetails<EggType> details) {
        setState(() => _hover = false);
        widget.onAccept(widget.type);
      },
      builder: (BuildContext context, List<EggType?> candidate, _) {
        return AnimatedScale(
          scale: _hover ? 1.12 : 1.0,
          duration: const Duration(milliseconds: 120),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Image.asset(
              widget.type.basketAsset,
              height: 96,
              fit: BoxFit.contain,
            ),
          ),
        );
      },
    );
  }
}

class _TimerBar extends StatelessWidget {
  const _TimerBar({required this.controller, required this.color});

  final AnimationController controller;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      height: 14,
      child: AnimatedBuilder(
        animation: controller,
        builder: (BuildContext context, _) {
          final double remaining = (1.0 - controller.value).clamp(0.0, 1.0);
          return ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0x66000000),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: remaining <= 0 ? 0.001 : remaining,
                  child: Container(
                    decoration: BoxDecoration(
                      color: remaining < 0.3 ? const Color(0xFFE53935) : color,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ScorePopup extends StatefulWidget {
  const _ScorePopup({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  @override
  State<_ScorePopup> createState() => _ScorePopupState();
}

class _ScorePopupState extends State<_ScorePopup> {
  double _t = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _t = 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: _t),
      duration: const Duration(milliseconds: 700),
      builder: (BuildContext context, double v, Widget? child) {
        return Opacity(
          opacity: (1 - v).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, -40 * v),
            child: child,
          ),
        );
      },
      child: StrokeText(widget.text, fontSize: 30, fillColor: widget.color),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xCC5A3410),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFF6C56B), width: 2.5),
        ),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }
}

class _CoinPill extends StatelessWidget {
  const _CoinPill({required this.coins});

  final int coins;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xCC5A3410),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF6C56B), width: 2.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Image.asset(AppAssets.coin, width: 26, height: 26),
          const SizedBox(width: 6),
          StrokeText('$coins', fontSize: 20),
        ],
      ),
    );
  }
}

class _LivesRow extends StatelessWidget {
  const _LivesRow({required this.lives, required this.maxLives});

  final int lives;
  final int maxLives;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int i = 0; i < maxLives; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1.5),
            child: Icon(
              i < lives ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: i < lives ? const Color(0xFFE53935) : Colors.white70,
              size: 26,
            ),
          ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0x995A3410),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xAAF6C56B), width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            '$label: ',
            style: const TextStyle(
              color: Color(0xFFFFE9C2),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          StrokeText(value, fontSize: 16, strokeWidth: 3),
        ],
      ),
    );
  }
}
