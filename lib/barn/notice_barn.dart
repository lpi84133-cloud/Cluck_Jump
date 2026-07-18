import 'package:flutter/material.dart';

import '../game_data.dart';
import '../nest/net_pulse.dart';
import '../nest/notice_center.dart';
import '../nest/session_bag.dart';
import '../roost/coop_facade.dart';
import 'farm_button.dart';
import 'portal_barn.dart';

/// Push opt-in promo. Shown once before the WebView on the first entry
/// into the gray path. Uses the project's notification artwork
/// (orientation-aware). Accept triggers the OS permission dialog; Skip
/// arms a 3-day cooldown. Either way we then continue to the content.
///
/// Design rules:
///   • No SafeArea — horizontal centre stays honest across landscape
///     cutout differences (user requirement + pitfalls §14 / §18).
///   • Accept + Skip are BOTH real gradient buttons, matching design
///     rule from `gray_part_pitfalls.md` §12 — no barely-visible link.
///   • Buttons are horizontally centered as a stacked column so they
///     never slide off the artwork's illustration.
class NoticeBarn extends StatelessWidget {
  const NoticeBarn({
    super.key,
    required this.bag,
    required this.notice,
    required this.pulse,
    required this.contentLink,
  });

  final SessionBag bag;
  final NoticeCenter notice;
  final NetPulse pulse;
  final String contentLink;

  Future<void> _accept(BuildContext context) async {
    final bool ok = await notice.askPermission();
    if (!ok) {
      await bag.writeNoticeCooldown(_cooldownStamp());
    }
    if (context.mounted) _forward(context);
  }

  Future<void> _skip(BuildContext context) async {
    await bag.writeNoticeCooldown(_cooldownStamp());
    if (context.mounted) _forward(context);
  }

  int _cooldownStamp() =>
      DateTime.now().millisecondsSinceEpoch ~/ 1000 +
      CoopFacade.noticeCooldown;

  void _forward(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => PortalBarn(
          link: contentLink,
          bag: bag,
          notice: notice,
          pulse: pulse,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final bool landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final String bg = landscape
        ? AppAssets.horizontalNotifications
        : AppAssets.verticalNotifications;

    final double buttonWidth = landscape
        ? (size.width * 0.32).clamp(220.0, 360.0)
        : (size.width * 0.72).clamp(240.0, 420.0);

    final Widget actions = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          width: buttonWidth,
          child: FarmPillButton(
            label: 'Accept',
            color: const Color(0xFFF6A821),
            onTap: () => _accept(context),
          ),
        ),
        SizedBox(height: landscape ? 10 : 14),
        SizedBox(
          width: buttonWidth,
          child: FarmPillButton(
            label: 'Skip',
            // Muted brown pill — still a real gradient button per
            // pitfalls §12, just visually secondary.
            color: const Color(0xFF7A5230),
            height: landscape ? 50 : 54,
            fontSize: landscape ? 17 : 18,
            onTap: () => _skip(context),
          ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: const Color(0xFF0E2238),
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(
            bg,
            fit: BoxFit.cover,
            width: size.width,
            height: size.height,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: <Color>[Colors.transparent, Color(0x88000000)],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: size.height * (landscape ? 0.07 : 0.08),
            child: Center(child: actions),
          ),
        ],
      ),
    );
  }
}
