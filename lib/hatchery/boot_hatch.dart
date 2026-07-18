import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../barn/notice_barn.dart';
import '../barn/offline_barn.dart';
import '../barn/portal_barn.dart';
import '../deal/coop_mode.dart';
import '../deal/reply_ticket.dart';
import '../nest/attr_relay.dart';
import '../nest/coop_gate.dart';
import '../nest/net_pulse.dart';
import '../nest/notice_center.dart';
import '../nest/session_bag.dart';
import '../screens/home_screen.dart';

// ============================================================
// BOOT HATCH — routes into gray (WebView) or white (game)
// ============================================================
// Implements the state machine from
// `.cursor/rules/android_gray_guide.md` §"Gray Flow State Machine":
//
//   CoopMode.fresh   → connectivity + attribution + gate ask
//                        → allowed → NoticeBarn or PortalBarn
//                        → denied  → farm mode (HomeScreen)
//   CoopMode.portal  → resume WebView with cached / fresh link
//   CoopMode.farm    → straight to the game (offline-safe)
//
// FIRST-LAUNCH UX INVARIANT (do not weaken):
//   If the device is offline on the FIRST launch (OneLink install with
//   Wi-Fi disabled), this widget short-circuits to OfflineBarn on the
//   FIRST frame — BEFORE AttrRelay.ignite() is awaited. The user sees
//   the No-Wi-Fi artwork immediately; Retry rebuilds BootHatch fresh.
// ============================================================

class BootHatch extends StatefulWidget {
  const BootHatch({
    super.key,
    required this.bag,
    required this.pulse,
    required this.relay,
    required this.gate,
    required this.notice,
  });

  final SessionBag bag;
  final NetPulse pulse;
  final AttrRelay relay;
  final CoopGate gate;
  final NoticeCenter notice;

  @override
  State<BootHatch> createState() => _BootHatchState();
}

class _BootHatchState extends State<BootHatch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _dots;
  double _progress = 0.05;
  bool _routed = false;

  @override
  void initState() {
    super.initState();
    _dots = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    widget.notice.onTokenSpin = _repostToken;
    _run();
  }

  @override
  void dispose() {
    widget.notice.onTokenSpin = null;
    _dots.dispose();
    super.dispose();
  }

  void _lift(double v) {
    if (mounted) setState(() => _progress = v);
  }

  Future<void> _run() async {
    await widget.notice.spinUp();
    _lift(0.20);

    switch (widget.bag.readRoute()) {
      case CoopMode.farm:
        await _goFarm(startLift: 0.55);
        break;
      case CoopMode.portal:
        await _resumePortal();
        break;
      case CoopMode.fresh:
        await _firstLaunch();
        break;
    }
  }

  Future<void> _firstLaunch() async {
    if (!await widget.pulse.checkAlive()) {
      _toOffline();
      return;
    }
    _lift(0.4);

    await widget.relay.ignite();
    await Future.wait<void>(<Future<void>>[
      widget.relay.awaitInstall(),
      widget.relay.awaitDeepLink(),
    ]);
    _lift(0.72);

    final ReplyTicket ticket = await _ask();
    if (ticket.allowed && ticket.hasLink) {
      await widget.bag.writeRoute(CoopMode.portal);
      _lift(1.0);
      await _settle();
      _toPortal(ticket.link!);
    } else {
      await widget.bag.writeRoute(CoopMode.farm);
      await _goFarm(startLift: 0.85);
    }
  }

  Future<void> _resumePortal() async {
    if (!await widget.pulse.checkAlive()) {
      _lift(1.0);
      _toOffline();
      return;
    }
    _lift(0.40);

    // Pending push link wins over everything.
    final String? pending = await widget.bag.takePendingLink();
    if (pending != null) {
      _lift(1.0);
      await _settle();
      _toPortal(pending);
      return;
    }

    final String? cached = await widget.bag.readCachedLink();

    await widget.relay.ignite();
    await Future.wait<void>(<Future<void>>[
      widget.relay.awaitInstall(seconds: 10),
      widget.relay.awaitDeepLink(),
    ]);
    _lift(0.72);

    final ReplyTicket ticket = await _ask();
    _lift(1.0);
    await _settle();

    if (ticket.allowed && ticket.hasLink) {
      _toPortal(ticket.link!);
    } else if (cached != null) {
      _toPortal(cached);
    } else {
      _toOffline();
    }
  }

  Future<ReplyTicket> _ask() async {
    final String locale = Platform.localeName.replaceAll('-', '_');
    final Map<String, dynamic> body = await widget.relay.buildGateBody(
      locale: locale,
      pushToken: widget.notice.token,
    );
    return widget.gate.ask(body);
  }

  void _repostToken(String token) async {
    final String locale = Platform.localeName.replaceAll('-', '_');
    final Map<String, dynamic> body = await widget.relay.buildGateBody(
      locale: locale,
      pushToken: token,
    );
    widget.gate.ask(body);
  }

  Future<void> _settle() =>
      Future<void>.delayed(const Duration(milliseconds: 300));

  Future<void> _goFarm({required double startLift}) async {
    _lift(startLift);
    // Game is portrait-only.
    await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    _lift(1.0);
    await _settle();
    if (_routed || !mounted) return;
    _routed = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, _, _) => const HomeScreen(),
        transitionsBuilder: (_, Animation<double> a, _, Widget child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  void _toPortal(String link) {
    if (_routed || !mounted) return;
    _routed = true;
    if (widget.bag.shouldOfferNotice()) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => NoticeBarn(
            bag: widget.bag,
            notice: widget.notice,
            pulse: widget.pulse,
            contentLink: link,
          ),
        ),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PortalBarn(
            link: link,
            bag: widget.bag,
            notice: widget.notice,
            pulse: widget.pulse,
          ),
        ),
      );
    }
  }

  void _toOffline() {
    if (_routed || !mounted) return;
    _routed = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => OfflineBarn(
          onRetryBuild: (_) => BootHatch(
            bag: widget.bag,
            pulse: widget.pulse,
            relay: widget.relay,
            gate: widget.gate,
            notice: widget.notice,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _LoadingSurface(progress: _progress, dots: _dots);
  }
}

// ─────────────────────────────────────────────────────────────
// Local loading surface — orientation-aware background matching
// the existing Cluck Jump loading art + a horizontal progress bar.
// ─────────────────────────────────────────────────────────────

class _LoadingSurface extends StatelessWidget {
  const _LoadingSurface({required this.progress, required this.dots});

  final double progress;
  final AnimationController dots;

  @override
  Widget build(BuildContext context) {
    final MediaQueryData mq = MediaQuery.of(context);
    final bool landscape = mq.orientation == Orientation.landscape;
    final String bg = landscape
        ? 'assets/Horizontal_Loading_Screen.webp'
        : 'assets/Vertical_Loading_Screen.webp';

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(bg, fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: <Color>[Colors.transparent, Color(0x66000000)],
              ),
            ),
          ),
          Align(
            alignment: landscape
                ? const Alignment(0, 0.6)
                : const Alignment(0, 0.68),
            child: _LoadingContent(
              progress: progress,
              dots: dots,
              landscape: landscape,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingContent extends StatelessWidget {
  const _LoadingContent({
    required this.progress,
    required this.dots,
    required this.landscape,
  });

  final double progress;
  final AnimationController dots;
  final bool landscape;

  @override
  Widget build(BuildContext context) {
    final double barWidth = landscape ? 300 : 280;
    final double barHeight = landscape ? 18 : 22;
    final double labelSize = landscape ? 20 : 24;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AnimatedBuilder(
          animation: dots,
          builder: (BuildContext context, _) {
            final int n = (dots.value * 4).floor() % 4;
            return Text(
              'Loading${'.' * n}',
              style: TextStyle(
                color: Colors.white,
                fontSize: labelSize,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                shadows: const <Shadow>[
                  Shadow(
                    color: Color(0xB3000000),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        Container(
          width: barWidth,
          height: barHeight,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: const Color(0x66000000),
            borderRadius: BorderRadius.circular(barHeight),
            border: Border.all(color: Colors.white, width: 2.5),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(barHeight),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: progress.clamp(0.0, 1.0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: <Color>[Color(0xFFFFE259), Color(0xFFF6A821)],
                    ),
                    borderRadius:
                        const BorderRadius.all(Radius.circular(40)),
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '${(progress.clamp(0.0, 1.0) * 100).round()}%',
          style: TextStyle(
            color: Colors.white,
            fontSize: labelSize - 4,
            fontWeight: FontWeight.w900,
            shadows: const <Shadow>[
              Shadow(
                color: Color(0xB3000000),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
