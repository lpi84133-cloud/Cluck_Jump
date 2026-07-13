import 'package:flutter/material.dart';

import '../game_data.dart';
import '../main.dart';
import '../widgets/stroke_text.dart';
import 'home_screen.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with TickerProviderStateMixin {
  late final AnimationController _progressController;
  late final Animation<double> _progress;
  late final AnimationController _dotsController;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    // The loading screen is the only place both orientations are allowed.
    allowAllOrientations();

    // Total load time is well under 10 seconds and always finishes at 100%.
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    );

    // Staged progression: it advances in bursts with short holds, then
    // guarantees a final jump straight to 1.0 (100%) right before launch.
    _progress = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.20), weight: 12),
      TweenSequenceItem(tween: ConstantTween(0.20), weight: 6),
      TweenSequenceItem(tween: Tween(begin: 0.20, end: 0.45), weight: 16),
      TweenSequenceItem(tween: ConstantTween(0.45), weight: 6),
      TweenSequenceItem(tween: Tween(begin: 0.45, end: 0.68), weight: 16),
      TweenSequenceItem(tween: ConstantTween(0.68), weight: 6),
      TweenSequenceItem(tween: Tween(begin: 0.68, end: 0.86), weight: 14),
      TweenSequenceItem(tween: ConstantTween(0.86), weight: 6),
      TweenSequenceItem(tween: Tween(begin: 0.86, end: 0.97), weight: 10),
      TweenSequenceItem(tween: ConstantTween(0.97), weight: 5),
      TweenSequenceItem(tween: Tween(begin: 0.97, end: 1.0), weight: 8),
    ]).animate(_progressController);

    _dotsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();

    _progressController.addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.completed) {
        _goToHome();
      }
    });

    _progressController.forward();
  }

  Future<void> _goToHome() async {
    if (_navigated) return;
    _navigated = true;
    await lockPortrait();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) => const HomeScreen(),
        transitionsBuilder: (_, Animation<double> a, _, Widget child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _progressController.dispose();
    _dotsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OrientationBuilder(
        builder: (BuildContext context, Orientation orientation) {
          final bool isPortrait = orientation == Orientation.portrait;
          return Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Image.asset(
                isPortrait
                    ? AppAssets.verticalLoading
                    : AppAssets.horizontalLoading,
                fit: BoxFit.cover,
              ),
              // Slight dark gradient at the bottom for text legibility.
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.center,
                    end: Alignment.bottomCenter,
                    colors: <Color>[Colors.transparent, Color(0x33000000)],
                  ),
                ),
              ),
              Align(
                alignment: isPortrait
                    ? const Alignment(0, 0.62)
                    : const Alignment(0, 0.58),
                child: _LoadingContent(
                  progress: _progress,
                  dots: _dotsController,
                  isPortrait: isPortrait,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LoadingContent extends StatelessWidget {
  const _LoadingContent({
    required this.progress,
    required this.dots,
    required this.isPortrait,
  });

  final Animation<double> progress;
  final AnimationController dots;
  final bool isPortrait;

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    // Horizontal layout uses a noticeably smaller bar, centered.
    final double barWidth = isPortrait
        ? (screenWidth * 0.72).clamp(200.0, 380.0)
        : (screenWidth * 0.34).clamp(180.0, 300.0);
    final double barHeight = isPortrait ? 24 : 18;
    final double labelSize = isPortrait ? 26 : 20;
    final double percentSize = isPortrait ? 22 : 17;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // "Loading" label with animated dots sits ABOVE the bar.
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            StrokeText('Loading', fontSize: labelSize, letterSpacing: 1.2),
            // Reserved space so the label does not shift as dots animate.
            SizedBox(
              width: labelSize * 1.4,
              child: AnimatedBuilder(
                animation: dots,
                builder: (BuildContext context, _) {
                  final int count = (dots.value * 4).floor().clamp(0, 3);
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: StrokeText(
                      '.' * count,
                      fontSize: labelSize,
                      letterSpacing: 1.2,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        SizedBox(height: isPortrait ? 16 : 12),
        // Horizontal progress bar filling left -> right.
        AnimatedBuilder(
          animation: progress,
          builder: (BuildContext context, _) {
            final double value = progress.value.clamp(0.0, 1.0);
            return _ProgressBar(
              value: value,
              width: barWidth,
              height: barHeight,
            );
          },
        ),
        SizedBox(height: isPortrait ? 12 : 9),
        // Percentage numbers sit BELOW the bar, in sync with it.
        AnimatedBuilder(
          animation: progress,
          builder: (BuildContext context, _) {
            final int percent = (progress.value.clamp(0.0, 1.0) * 100).round();
            return StrokeText('$percent%', fontSize: percentSize);
          },
        ),
      ],
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({
    required this.value,
    required this.width,
    required this.height,
  });

  final double value;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(height);
    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0x55000000),
        borderRadius: radius,
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: const <BoxShadow>[
          BoxShadow(color: Color(0x66000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: value <= 0 ? 0.001 : value,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[Color(0xFFFFE259), Color(0xFFF6A821)],
                ),
                borderRadius: BorderRadius.all(Radius.circular(40)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
